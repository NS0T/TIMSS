package httpapi

import (
	"context"
	"encoding/json"
	"errors"
	"net/http"
	"strconv"
	"time"

	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgxpool"

	"timss/internal/auth"
	"timss/internal/config"
)

const examQuestionFields = `
  q.id,
  q.question_type::text AS question_type,
  q.prompt,
  q.description,
  q.image_url,
  q.points,
  q.is_required AS required,
  q.position,
  COALESCE((
    SELECT json_agg(json_build_object(
      'id', o.id, 'text', o.option_text, 'image_url', o.image_url
    ) ORDER BY o.position)
    FROM question_options o WHERE o.question_id = q.id
  ), '[]'::json) AS options`

const topicExamQuery = `
SELECT json_build_object(
  'id', e.id,
  'title', e.title,
  'duration_seconds', e.duration_seconds,
  'questions', COALESCE((
    SELECT json_agg(row_to_json(question_data) ORDER BY question_data.position)
    FROM (
      SELECT ` + examQuestionFields + `
      FROM questions q WHERE q.exam_id = e.id
      ORDER BY random() LIMIT 5
    ) question_data
  ), '[]'::json)
)
FROM exams e
JOIN topics t ON t.id = e.topic_id
WHERE e.grade = 8 AND e.published AND t.name = $1
LIMIT 1`

// fullExamQuery builds the comprehensive exam from five random questions per
// topic. The questions are aggregated in random order, so topics are mixed
// instead of appearing in blocks.
const fullExamQuery = `
SELECT json_build_object(
  'id', 'grade-8-full',
  'title', e.title,
  'duration_seconds', e.duration_seconds,
  'questions', COALESCE((
    SELECT json_agg(row_to_json(question_data) ORDER BY random())
    FROM (
      SELECT ` + examQuestionFields + `
      FROM (
        SELECT q.id,
               ROW_NUMBER() OVER (PARTITION BY t.id ORDER BY random()) AS topic_rank
        FROM questions q
        JOIN exams qe ON qe.id = q.exam_id
        JOIN topics t ON t.id = qe.topic_id
        WHERE qe.grade = 8 AND qe.published AND qe.topic_id IS NOT NULL
      ) picked
      JOIN questions q ON q.id = picked.id
      WHERE picked.topic_rank <= 5
    ) question_data
  ), '[]'::json)
)
FROM exams e
WHERE e.grade = 8 AND e.title = 'Grade 8 Full Exam' AND e.published
LIMIT 1`

const submitAnswerQuery = `
INSERT INTO answers (attempt_id, question_id, value, is_correct, score)
SELECT
  $1,
  q.id,
  $3::jsonb,
  q.metadata->>'correct_option_key' = (
    SELECT o.option_key
    FROM question_options o
    WHERE o.question_id = q.id
      AND o.id = ($3::jsonb #>> '{}')::BIGINT
  ),
  CASE WHEN q.metadata->>'correct_option_key' = (
    SELECT o.option_key
    FROM question_options o
    WHERE o.question_id = q.id
      AND o.id = ($3::jsonb #>> '{}')::BIGINT
  ) THEN q.points ELSE 0 END
FROM questions q
WHERE q.id = $2`

type submitExamInput struct {
	Answers []struct {
		QuestionID string          `json:"question_id"`
		Value      json.RawMessage `json:"value"`
	} `json:"answers"`
}

type timeoutExamInput struct {
	QuestionIDs []string `json:"question_ids"`
}

// topicExamKeys maps the exam keys used by the mobile app to seeded topics.
var topicExamKeys = map[string]string{
	"science-biology-exam":                  "Biology",
	"science-physics-exam":                  "Physics",
	"science-earth-science-exam":            "Earth Science",
	"science-chemistry-exam":                "Chemistry",
	"mathematics-numbers-exam":              "Numbers",
	"mathematics-algebra-exam":              "Algebra",
	"mathematics-geometry-measurement-exam": "Geometry & Measurement",
	"mathematics-data-probability-exam":     "Data & Probability",
}

var errExamNotFound = errors.New("exam was not found")

// findStudentExamID resolves an app exam key to the exam row used to store
// attempts. The full exam is a real (question-less) exam row so its attempts,
// scores, and per-topic breakdowns can live alongside topic exams.
func findStudentExamID(ctx context.Context, pool *pgxpool.Pool, key string) (int64, string, error) {
	if key == "grade-8-full" {
		var examID int64
		err := pool.QueryRow(ctx, `
      SELECT id FROM exams
      WHERE grade = 8 AND title = 'Grade 8 Full Exam' AND published
      LIMIT 1`).Scan(&examID)
		return examID, "", err
	}
	topic := topicExamKeys[key]
	if topic == "" {
		return 0, "", errExamNotFound
	}
	var examID int64
	err := pool.QueryRow(ctx, `
    SELECT e.id FROM exams e
    JOIN topics t ON t.id = e.topic_id
    WHERE e.grade = 8 AND e.published AND t.name = $1
    LIMIT 1`, topic).Scan(&examID)
	return examID, topic, err
}

// questionsBelongToExam verifies that every submitted question can be scored
// as part of this exam. Full-exam answers come from different topic exams, so
// only the grade and publication state are checked for them.
func questionsBelongToExam(ctx context.Context, pool *pgxpool.Pool, examID int64, full bool, questionIDs []int64) (bool, error) {
	var count int
	var err error
	if full {
		err = pool.QueryRow(ctx, `
      SELECT COUNT(*) FROM questions q
      JOIN exams e ON e.id = q.exam_id
      WHERE q.id = ANY($1) AND e.grade = 8 AND e.published AND e.topic_id IS NOT NULL`,
			questionIDs).Scan(&count)
	} else {
		err = pool.QueryRow(ctx, `
      SELECT COUNT(*) FROM questions
      WHERE id = ANY($1) AND exam_id = $2`,
			questionIDs, examID).Scan(&count)
	}
	return count == len(questionIDs), err
}

func registerStudentExamRoutes(mux *http.ServeMux, pool *pgxpool.Pool, cfg config.Config) {
	protect := func(h http.HandlerFunc) http.Handler {
		return auth.RequireAuth(cfg.JWTSecret, cfg.JWTIssuer)(auth.RequireRoles("student")(h))
	}

	mux.Handle("GET /api/student/exams/{examKey}", protect(func(w http.ResponseWriter, r *http.Request) {
		key := r.PathValue("examKey")
		var query, topic string
		if key == "grade-8-full" {
			query = fullExamQuery
		} else {
			topic = topicExamKeys[key]
			if topic == "" {
				writeJSON(w, http.StatusNotFound, map[string]string{"error": "exam was not found"})
				return
			}
			query = topicExamQuery
		}

		var data []byte
		var err error
		if topic == "" {
			err = pool.QueryRow(r.Context(), query).Scan(&data)
		} else {
			err = pool.QueryRow(r.Context(), query, topic).Scan(&data)
		}
		if err == pgx.ErrNoRows {
			writeJSON(w, http.StatusNotFound, map[string]string{"error": "exam was not found"})
			return
		}
		if err != nil {
			writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "could not load exam"})
			return
		}
		writeJSON(w, http.StatusOK, json.RawMessage(data))
	}))

	mux.Handle("POST /api/student/exams/{examKey}/submit", protect(func(w http.ResponseWriter, r *http.Request) {
		key := r.PathValue("examKey")
		full := key == "grade-8-full"
		var input submitExamInput
		if err := json.NewDecoder(r.Body).Decode(&input); err != nil {
			writeJSON(w, http.StatusBadRequest, map[string]string{"error": "invalid JSON body"})
			return
		}
		if len(input.Answers) == 0 {
			writeJSON(w, http.StatusBadRequest, map[string]string{"error": "answer every question before submitting"})
			return
		}
		user, _ := auth.UserFromContext(r.Context())
		var studentID int64
		if err := pool.QueryRow(r.Context(), `SELECT id FROM students WHERE user_id = $1`, user.ID).Scan(&studentID); err != nil {
			writeJSON(w, http.StatusNotFound, map[string]string{"error": "student profile was not found"})
			return
		}
		examID, _, err := findStudentExamID(r.Context(), pool, key)
		if errors.Is(err, errExamNotFound) || errors.Is(err, pgx.ErrNoRows) {
			writeJSON(w, http.StatusNotFound, map[string]string{"error": "exam was not found"})
			return
		}
		if err != nil {
			writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "could not load exam"})
			return
		}
		questionIDs := make([]int64, 0, len(input.Answers))
		for _, answer := range input.Answers {
			questionID, err := strconv.ParseInt(answer.QuestionID, 10, 64)
			if err != nil || len(answer.Value) == 0 {
				writeJSON(w, http.StatusBadRequest, map[string]string{"error": "invalid answer"})
				return
			}
			questionIDs = append(questionIDs, questionID)
		}
		ok, err := questionsBelongToExam(r.Context(), pool, examID, full, questionIDs)
		if err != nil {
			writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "could not validate answers"})
			return
		}
		if !ok {
			writeJSON(w, http.StatusBadRequest, map[string]string{"error": "question does not belong to this exam"})
			return
		}
		tx, err := pool.Begin(r.Context())
		if err != nil {
			writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "could not submit exam"})
			return
		}
		defer func() { _ = tx.Rollback(r.Context()) }()
		var attemptID int64
		if err := tx.QueryRow(r.Context(), `INSERT INTO attempts (exam_id, student_id, submitted_at) VALUES ($1, $2, now()) RETURNING id`, examID, studentID).Scan(&attemptID); err != nil {
			writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "could not submit exam"})
			return
		}
		for index, answer := range input.Answers {
			command, err := tx.Exec(r.Context(), submitAnswerQuery, attemptID, questionIDs[index], answer.Value)
			if err != nil {
				writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "could not save answers"})
				return
			}
			if command.RowsAffected() != 1 {
				writeJSON(w, http.StatusBadRequest, map[string]string{"error": "question does not belong to this exam"})
				return
			}
		}
		var score, total float64
		var correctCount int
		if err := tx.QueryRow(r.Context(), `
      SELECT COALESCE(SUM(ans.score), 0),
             COALESCE(SUM(q.points), 0),
             COALESCE(SUM((ans.is_correct)::int), 0)
      FROM answers ans
      JOIN questions q ON q.id = ans.question_id
      WHERE ans.attempt_id = $1`, attemptID).Scan(&score, &total, &correctCount); err != nil {
			writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "could not calculate score"})
			return
		}
		if _, err := tx.Exec(r.Context(), `UPDATE attempts SET score = $1 WHERE id = $2`, score, attemptID); err != nil {
			writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "could not save score"})
			return
		}
		if err := tx.Commit(r.Context()); err != nil {
			writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "could not submit exam"})
			return
		}
		percentage := 0.0
		if total > 0 {
			percentage = score / total * 100
		}
		writeJSON(w, http.StatusCreated, map[string]any{
			"attempt_id":     attemptID,
			"score":          score,
			"total":          total,
			"correct_count":  correctCount,
			"question_count": len(input.Answers),
			"percentage":     percentage,
		})
	}))

	// Returns every question of a submitted attempt together with the student's
	// selection, the correct selection, and the scoring result. The attempt is
	// resolved through the authenticated student so one student can never read
	// another student's review.
	mux.Handle("GET /api/student/attempts/{attemptID}/review", protect(func(w http.ResponseWriter, r *http.Request) {
		attemptID, err := strconv.ParseInt(r.PathValue("attemptID"), 10, 64)
		if err != nil {
			writeJSON(w, http.StatusBadRequest, map[string]string{"error": "invalid attempt id"})
			return
		}
		user, _ := auth.UserFromContext(r.Context())
		var title string
		var grade int16
		var completedAt time.Time
		var score, total float64
		var timedOut bool
		var questionIDs []int64
		var optionIDs []*int64
		err = pool.QueryRow(r.Context(), `
SELECT e.title, e.grade, a.submitted_at, a.score,
       COALESCE((SELECT SUM(q.points) FROM answers ans JOIN questions q ON q.id = ans.question_id WHERE ans.attempt_id = a.id), 0),
       NOT EXISTS (SELECT 1 FROM answers ans WHERE ans.attempt_id = a.id AND ans.value <> 'null'::jsonb),
       COALESCE((SELECT array_agg(ans.question_id ORDER BY q.position, q.id) FROM answers ans JOIN questions q ON q.id = ans.question_id WHERE ans.attempt_id = a.id), '{}'::bigint[]),
       COALESCE((SELECT array_agg((ans.value #>> '{}')::bigint ORDER BY q.position, q.id) FROM answers ans JOIN questions q ON q.id = ans.question_id WHERE ans.attempt_id = a.id), '{}'::bigint[])
FROM attempts a
JOIN exams e ON e.id = a.exam_id
JOIN students s ON s.id = a.student_id
WHERE a.id = $1 AND s.user_id = $2 AND a.submitted_at IS NOT NULL AND a.score IS NOT NULL`,
			attemptID, user.ID).Scan(
			&title, &grade, &completedAt, &score, &total, &timedOut,
			&questionIDs, &optionIDs,
		)
		if errors.Is(err, pgx.ErrNoRows) {
			writeJSON(w, http.StatusNotFound, map[string]string{"error": "attempt was not found"})
			return
		}
		if err != nil {
			writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "could not load review"})
			return
		}
		questions, err := reviewQuestionsJSON(r.Context(), pool, questionIDs, optionIDs)
		if err != nil {
			writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "could not load review"})
			return
		}
		writeJSON(w, http.StatusOK, map[string]any{
			"attempt_id":    attemptID,
			"exam_title":    title,
			"grade":         grade,
			"completed_at":  completedAt,
			"score":         score,
			"maximum_score": total,
			"timed_out":     timedOut,
			"questions":     json.RawMessage(questions),
		})
	}))

	// Marks an attempt as timed out. The client calls this when the countdown
	// reaches zero before the exam is complete; the attempt is stored with a
	// zero score so it still appears in the dashboard and history.
	mux.Handle("POST /api/student/exams/{examKey}/timeout", protect(func(w http.ResponseWriter, r *http.Request) {
		key := r.PathValue("examKey")
		full := key == "grade-8-full"
		var input timeoutExamInput
		if err := json.NewDecoder(r.Body).Decode(&input); err != nil || len(input.QuestionIDs) == 0 {
			writeJSON(w, http.StatusBadRequest, map[string]string{"error": "question ids are required"})
			return
		}
		questionIDs := make([]int64, 0, len(input.QuestionIDs))
		for _, raw := range input.QuestionIDs {
			id, err := strconv.ParseInt(raw, 10, 64)
			if err != nil {
				writeJSON(w, http.StatusBadRequest, map[string]string{"error": "invalid question id"})
				return
			}
			questionIDs = append(questionIDs, id)
		}
		user, _ := auth.UserFromContext(r.Context())
		var studentID int64
		if err := pool.QueryRow(r.Context(), `SELECT id FROM students WHERE user_id = $1`, user.ID).Scan(&studentID); err != nil {
			writeJSON(w, http.StatusNotFound, map[string]string{"error": "student profile was not found"})
			return
		}
		examID, _, err := findStudentExamID(r.Context(), pool, key)
		if errors.Is(err, errExamNotFound) || errors.Is(err, pgx.ErrNoRows) {
			writeJSON(w, http.StatusNotFound, map[string]string{"error": "exam was not found"})
			return
		}
		if err != nil {
			writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "could not load exam"})
			return
		}
		ok, err := questionsBelongToExam(r.Context(), pool, examID, full, questionIDs)
		if err != nil {
			writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "could not validate answers"})
			return
		}
		if !ok {
			writeJSON(w, http.StatusBadRequest, map[string]string{"error": "question does not belong to this exam"})
			return
		}
		tx, err := pool.Begin(r.Context())
		if err != nil {
			writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "could not submit exam"})
			return
		}
		defer func() { _ = tx.Rollback(r.Context()) }()
		var attemptID int64
		if err := tx.QueryRow(r.Context(), `
      INSERT INTO attempts (exam_id, student_id, submitted_at)
      VALUES ($1, $2, now())
      RETURNING id`, examID, studentID).Scan(&attemptID); err != nil {
			writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "could not submit exam"})
			return
		}
		if _, err := tx.Exec(r.Context(), `
      INSERT INTO answers (attempt_id, question_id, value, is_correct, score)
      SELECT $1, q.id, 'null'::jsonb, false, 0
      FROM questions q
      WHERE q.id = ANY($2)`, attemptID, questionIDs); err != nil {
			writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "could not save answers"})
			return
		}
		var total float64
		var questionCount int
		if err := tx.QueryRow(r.Context(), `
      SELECT COUNT(*), COALESCE(SUM(q.points), 0)
      FROM answers ans
      JOIN questions q ON q.id = ans.question_id
      WHERE ans.attempt_id = $1`, attemptID).Scan(&questionCount, &total); err != nil {
			writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "could not calculate score"})
			return
		}
		if questionCount == 0 {
			writeJSON(w, http.StatusBadRequest, map[string]string{"error": "question does not belong to this exam"})
			return
		}
		if _, err := tx.Exec(r.Context(), `UPDATE attempts SET score = 0 WHERE id = $1`, attemptID); err != nil {
			writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "could not save score"})
			return
		}
		if err := tx.Commit(r.Context()); err != nil {
			writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "could not submit exam"})
			return
		}
		writeJSON(w, http.StatusCreated, map[string]any{
			"attempt_id":     attemptID,
			"score":          0,
			"total":          total,
			"correct_count":  0,
			"question_count": questionCount,
			"percentage":     0,
			"timed_out":      true,
		})
	}))
}
