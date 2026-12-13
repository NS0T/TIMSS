package httpapi

import (
	"encoding/json"
	"net/http"
	"strconv"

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

const fullExamQuery = `
SELECT json_build_object(
  'id', 'grade-8-full',
  'title', 'Grade 8 Full Exam',
  'duration_seconds', 300,
  'questions', COALESCE((
    SELECT json_agg(row_to_json(question_data) ORDER BY question_data.topic_name, question_data.position)
    FROM (
      SELECT ` + examQuestionFields + `, t.name AS topic_name
      FROM questions q
      JOIN exams e ON e.id = q.exam_id
      JOIN topics t ON t.id = e.topic_id
      WHERE e.grade = 8 AND e.published
      ORDER BY random() LIMIT 40
    ) question_data
  ), '[]'::json)
)`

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
		var input submitExamInput
		if err := json.NewDecoder(r.Body).Decode(&input); err != nil {
			writeJSON(w, http.StatusBadRequest, map[string]string{"error": "invalid JSON body"})
			return
		}
		user, _ := auth.UserFromContext(r.Context())
		var studentID int64
		if err := pool.QueryRow(r.Context(), `SELECT id FROM students WHERE user_id = $1`, user.ID).Scan(&studentID); err != nil {
			writeJSON(w, http.StatusNotFound, map[string]string{"error": "student profile was not found"})
			return
		}
		if r.PathValue("examKey") == "grade-8-full" {
			writeJSON(w, http.StatusBadRequest, map[string]string{"error": "submit topic exams individually"})
			return
		}
		if len(input.Answers) == 0 {
			writeJSON(w, http.StatusBadRequest, map[string]string{"error": "answer every question before submitting"})
			return
		}
		firstQuestionID, err := strconv.ParseInt(input.Answers[0].QuestionID, 10, 64)
		if err != nil {
			writeJSON(w, http.StatusBadRequest, map[string]string{"error": "invalid question id"})
			return
		}
		tx, err := pool.Begin(r.Context())
		if err != nil {
			writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "could not submit exam"})
			return
		}
		defer func() { _ = tx.Rollback(r.Context()) }()
		var examID, attemptID int64
		if err := tx.QueryRow(r.Context(), `SELECT exam_id FROM questions WHERE id = $1`, firstQuestionID).Scan(&examID); err != nil {
			writeJSON(w, http.StatusBadRequest, map[string]string{"error": "invalid question id"})
			return
		}
		if err := tx.QueryRow(r.Context(), `INSERT INTO attempts (exam_id, student_id, submitted_at) VALUES ($1, $2, now()) RETURNING id`, examID, studentID).Scan(&attemptID); err != nil {
			writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "could not submit exam"})
			return
		}
		for _, answer := range input.Answers {
			questionID, err := strconv.ParseInt(answer.QuestionID, 10, 64)
			if err != nil || len(answer.Value) == 0 {
				writeJSON(w, http.StatusBadRequest, map[string]string{"error": "invalid answer"})
				return
			}
			command, err := tx.Exec(r.Context(), `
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
        WHERE q.id = $2 AND q.exam_id = $4`, attemptID, questionID, answer.Value, examID)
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
      SELECT COALESCE(SUM(score), 0), COALESCE(SUM((is_correct)::int), 0)
      FROM answers WHERE attempt_id = $1`, attemptID).Scan(&score, &correctCount); err != nil {
			writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "could not calculate score"})
			return
		}
		total = float64(len(input.Answers))
		if _, err := tx.Exec(r.Context(), `UPDATE attempts SET score = $1 WHERE id = $2`, score, attemptID); err != nil {
			writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "could not save score"})
			return
		}
		if err := tx.Commit(r.Context()); err != nil {
			writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "could not submit exam"})
			return
		}
		writeJSON(w, http.StatusCreated, map[string]any{
			"attempt_id":     attemptID,
			"score":          score,
			"total":          total,
			"correct_count":  correctCount,
			"question_count": len(input.Answers),
			"percentage":     score / total * 100,
		})
	}))

	// Marks an attempt as timed out. The client calls this when the countdown
	// reaches zero before the exam is complete; the attempt is stored with a
	// zero score so it still appears in the dashboard and history.
	mux.Handle("POST /api/student/exams/{examKey}/timeout", protect(func(w http.ResponseWriter, r *http.Request) {
		key := r.PathValue("examKey")
		topic := topicExamKeys[key]
		if topic == "" {
			writeJSON(w, http.StatusNotFound, map[string]string{"error": "exam was not found"})
			return
		}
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
		var examID int64
		err := pool.QueryRow(r.Context(), `
      SELECT e.id FROM exams e
      JOIN topics t ON t.id = e.topic_id
      WHERE e.grade = 8 AND e.published AND t.name = $1
      LIMIT 1`, topic).Scan(&examID)
		if err == pgx.ErrNoRows {
			writeJSON(w, http.StatusNotFound, map[string]string{"error": "exam was not found"})
			return
		}
		if err != nil {
			writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "could not load exam"})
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
      WHERE q.exam_id = $2 AND q.id = ANY($3)`, attemptID, examID, questionIDs); err != nil {
			writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "could not save answers"})
			return
		}
		var total, score float64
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
			"score":          score,
			"total":          total,
			"correct_count":  0,
			"question_count": questionCount,
			"percentage":     0,
			"timed_out":      true,
		})
	}))
}
