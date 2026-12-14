package httpapi

import (
	"context"
	"encoding/json"
	"errors"
	"net/http"
	"strconv"
	"strings"

	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgxpool"
)

// Guest exam routes serve the same exam content to visitors who do not have an
// account. Every query here is read-only: the guest result is calculated in SQL
// and returned, but no attempt, answer, or score is ever written to the
// database. Guest results live only on the device.

const guestScoreQuery = `
SELECT
  COALESCE(SUM(CASE WHEN o.option_key = q.metadata->>'correct_option_key' THEN q.points ELSE 0 END), 0),
  COALESCE(SUM(q.points), 0),
  COUNT(*) FILTER (WHERE o.option_key = q.metadata->>'correct_option_key')
FROM unnest($1::bigint[], $2::bigint[]) AS submitted(question_id, option_id)
JOIN questions q ON q.id = submitted.question_id
LEFT JOIN question_options o
  ON o.id = submitted.option_id AND o.question_id = q.id`

const guestTopicBreakdownQuery = `
SELECT sub.name, t.name,
       COUNT(*) FILTER (WHERE o.option_key = q.metadata->>'correct_option_key') AS correct,
       COUNT(*) AS total
FROM unnest($1::bigint[], $2::bigint[]) AS submitted(question_id, option_id)
JOIN questions q ON q.id = submitted.question_id
JOIN exams e ON e.id = q.exam_id
JOIN topics t ON t.id = e.topic_id
JOIN subjects sub ON sub.id = t.subject_id
LEFT JOIN question_options o
  ON o.id = submitted.option_id AND o.question_id = q.id
GROUP BY sub.name, t.name
ORDER BY sub.name, t.name`

type guestTopicScore struct {
	Subject string `json:"subject"`
	Topic   string `json:"topic"`
	Correct int    `json:"correct"`
	Total   int    `json:"total"`
}

// guestReviewPayload builds the same answer-review shape as the authenticated
// review endpoint. It is returned with guest submissions because there is no
// stored attempt the client could fetch it from later.
func guestReviewPayload(
	ctx context.Context,
	pool *pgxpool.Pool,
	examID int64,
	questionIDs []int64,
	optionIDs []*int64,
	score float64,
	total float64,
	timedOut bool,
) (map[string]any, error) {
	title, err := examTitle(ctx, pool, examID)
	if err != nil {
		return nil, err
	}
	questions, err := reviewQuestionsJSON(ctx, pool, questionIDs, optionIDs)
	if err != nil {
		return nil, err
	}
	return map[string]any{
		"attempt_id":    nil,
		"exam_title":    title,
		"score":         score,
		"maximum_score": total,
		"timed_out":     timedOut,
		"questions":     json.RawMessage(questions),
	}, nil
}

func registerGuestExamRoutes(mux *http.ServeMux, pool *pgxpool.Pool) {
	mux.HandleFunc("GET /api/guest/exams/{examKey}", guestGetExam(pool))
	mux.HandleFunc("POST /api/guest/exams/{examKey}/submit", guestSubmitExam(pool))
	mux.HandleFunc("POST /api/guest/exams/{examKey}/timeout", guestTimeoutExam(pool))
}

func guestGetExam(pool *pgxpool.Pool) http.HandlerFunc {
	return func(w http.ResponseWriter, r *http.Request) {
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
		if errors.Is(err, pgx.ErrNoRows) {
			writeJSON(w, http.StatusNotFound, map[string]string{"error": "exam was not found"})
			return
		}
		if err != nil {
			writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "could not load exam"})
			return
		}
		writeJSON(w, http.StatusOK, json.RawMessage(data))
	}
}

// parseOptionID extracts a question_options.id from an answer value. The
// current client sends it as a JSON number, older clients sent it as a JSON
// string; both must be accepted so a validly answered exam is scored (right
// or wrong) instead of being rejected as an "invalid answer". Correctness
// is decided by the scoring queries, never by this parsing step.
func parseOptionID(raw json.RawMessage) (int64, error) {
	// json.Unmarshal treats null as a no-op for every target type, so it
	// must be rejected explicitly rather than counted as option 0.
	if trimmed := strings.TrimSpace(string(raw)); trimmed == "" || trimmed == "null" {
		return 0, errors.New("option id is missing")
	}
	var number int64
	if err := json.Unmarshal(raw, &number); err == nil {
		return number, nil
	}
	var text string
	if err := json.Unmarshal(raw, &text); err == nil {
		return strconv.ParseInt(strings.TrimSpace(text), 10, 64)
	}
	var floating float64
	if err := json.Unmarshal(raw, &floating); err == nil {
		return int64(floating), nil
	}
	return 0, errors.New("option id is neither a number nor a numeric string")
}

// guestSubmitExam scores the answers with a single read-only query. It mirrors
// the authenticated submit contract (numeric question_options.id values) but
// returns no attempt id because nothing is persisted.
func guestSubmitExam(pool *pgxpool.Pool) http.HandlerFunc {
	return func(w http.ResponseWriter, r *http.Request) {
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

		questionIDs := make([]int64, 0, len(input.Answers))
		optionIDs := make([]int64, 0, len(input.Answers))
		for _, answer := range input.Answers {
			questionID, err := strconv.ParseInt(answer.QuestionID, 10, 64)
			if err != nil || len(answer.Value) == 0 {
				writeJSON(w, http.StatusBadRequest, map[string]string{"error": "invalid answer"})
				return
			}
			optionID, err := parseOptionID(answer.Value)
			if err != nil {
				writeJSON(w, http.StatusBadRequest, map[string]string{"error": "invalid answer"})
				return
			}
			questionIDs = append(questionIDs, questionID)
			optionIDs = append(optionIDs, optionID)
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

		var score, total float64
		var correctCount int
		if err := pool.QueryRow(r.Context(), guestScoreQuery, questionIDs, optionIDs).Scan(&score, &total, &correctCount); err != nil {
			writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "could not calculate score"})
			return
		}

		topics := make([]guestTopicScore, 0)
		if full {
			rows, err := pool.Query(r.Context(), guestTopicBreakdownQuery, questionIDs, optionIDs)
			if err != nil {
				writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "could not calculate score"})
				return
			}
			defer rows.Close()
			for rows.Next() {
				var item guestTopicScore
				if err := rows.Scan(&item.Subject, &item.Topic, &item.Correct, &item.Total); err != nil {
					writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "could not calculate score"})
					return
				}
				topics = append(topics, item)
			}
			if err := rows.Err(); err != nil {
				writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "could not calculate score"})
				return
			}
		}

		percentage := 0.0
		if total > 0 {
			percentage = score / total * 100
		}
		review, err := guestReviewPayload(
			r.Context(),
			pool,
			examID,
			questionIDs,
			optionalOptionIDs(optionIDs),
			score,
			total,
			false,
		)
		if err != nil {
			writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "could not load review"})
			return
		}
		writeJSON(w, http.StatusOK, map[string]any{
			"attempt_id":     nil,
			"score":          score,
			"total":          total,
			"correct_count":  correctCount,
			"question_count": len(questionIDs),
			"percentage":     percentage,
			"topics":         topics,
			"review":         review,
			"guest":          true,
		})
	}
}

// guestTimeoutExam returns a zero-score result for an unfinished guest attempt
// without creating the attempt row the authenticated endpoint stores.
func guestTimeoutExam(pool *pgxpool.Pool) http.HandlerFunc {
	return func(w http.ResponseWriter, r *http.Request) {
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

		var total float64
		var questionCount int
		if err := pool.QueryRow(r.Context(), `
      SELECT COUNT(*), COALESCE(SUM(q.points), 0)
      FROM questions q
      WHERE q.id = ANY($1)`, questionIDs).Scan(&questionCount, &total); err != nil {
			writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "could not calculate score"})
			return
		}
		review, err := guestReviewPayload(
			r.Context(),
			pool,
			examID,
			questionIDs,
			make([]*int64, len(questionIDs)),
			0,
			total,
			true,
		)
		if err != nil {
			writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "could not load review"})
			return
		}
		writeJSON(w, http.StatusOK, map[string]any{
			"attempt_id":     nil,
			"score":          0,
			"total":          total,
			"correct_count":  0,
			"question_count": questionCount,
			"percentage":     0,
			"timed_out":      true,
			"topics":         []guestTopicScore{},
			"review":         review,
			"guest":          true,
		})
	}
}
