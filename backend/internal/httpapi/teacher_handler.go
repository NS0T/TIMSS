package httpapi

import (
	"encoding/base64"
	"encoding/json"
	"errors"
	"fmt"
	"log/slog"
	"net/http"
	"os"
	"path/filepath"
	"strconv"
	"strings"
	"time"

	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgxpool"

	"timss/internal/auth"
	"timss/internal/config"
)

const scoresCTE = `
WITH pct AS (
  SELECT a.student_id, e.subject_id, a.score / NULLIF(q.total, 0) * 100 AS pct
  FROM attempts a
  JOIN exams e ON e.id = a.exam_id
  JOIN (SELECT exam_id, SUM(points) AS total FROM questions GROUP BY exam_id) q
    ON q.exam_id = a.exam_id
  WHERE a.submitted_at IS NOT NULL AND a.score IS NOT NULL
),
st AS (
  SELECT s.id, s.full_name AS name, s.grade, s.section, s.photo_url, AVG(p.pct) AS score
  FROM students s
  LEFT JOIN pct p ON p.student_id = s.id
  GROUP BY s.id
)`

const studentsQuery = scoresCTE + `
SELECT COALESCE(json_agg(st ORDER BY score DESC NULLS LAST, name), '[]')
FROM st`

// teacherStudentDetailQuery returns one student's profile together with
// every submitted attempt (newest first). The average matches the
// students list: mean percentage over all submitted attempts.
const teacherStudentDetailQuery = `
WITH attempt_totals AS (
  SELECT a.id AS attempt_id, COALESCE(SUM(q.points), 0) AS total
  FROM attempts a
  JOIN answers ans ON ans.attempt_id = a.id
  JOIN questions q ON q.id = ans.question_id
  GROUP BY a.id
), completed AS (
  SELECT a.id, e.title, e.grade, a.submitted_at, a.score, at.total
  FROM attempts a
  JOIN exams e ON e.id = a.exam_id
  JOIN attempt_totals at ON at.attempt_id = a.id
  WHERE a.student_id = $1 AND a.submitted_at IS NOT NULL AND a.score IS NOT NULL
)
SELECT json_build_object(
  'id', s.id,
  'name', s.full_name,
  'grade', s.grade,
  'section', s.section,
  'school', s.school,
  'photo_url', s.photo_url,
  'score', (SELECT AVG(score / NULLIF(total, 0) * 100) FROM completed),
  'total_exams_taken', (SELECT COUNT(*) FROM completed),
  'attempts', COALESCE((SELECT json_agg(json_build_object(
      'attempt_id', id,
      'exam_title', title,
      'grade_label', 'Grade ' || grade,
      'completed_at', submitted_at,
      'score', score,
      'maximum_score', total
    ) ORDER BY submitted_at DESC) FROM completed), '[]')
) FROM students s WHERE s.id = $1`

const dashboardQuery = scoresCTE + `,
subj AS (
  SELECT s.name, AVG(p.pct) AS average
  FROM pct p
  JOIN subjects s ON s.id = p.subject_id
  GROUP BY s.id
)
SELECT json_build_object(
  'total_students', (SELECT COUNT(*) FROM st),
  'grade4_count', (SELECT COUNT(*) FROM st WHERE grade = 4),
  'grade8_count', (SELECT COUNT(*) FROM st WHERE grade = 8),
  'average_score', (SELECT AVG(score) FROM st),
  'top_students', (SELECT COALESCE(json_agg(t), '[]') FROM (
    SELECT * FROM st WHERE score IS NOT NULL ORDER BY score DESC LIMIT 3
  ) t),
  'strongest_subject', (SELECT row_to_json(x) FROM subj x ORDER BY average DESC LIMIT 1),
  'weakest_subject', (SELECT row_to_json(x) FROM subj x ORDER BY average ASC LIMIT 1)
)`

const profileQuery = `
SELECT json_build_object(
  'name', t.full_name,
  'email', u.email,
  'phone', t.phone,
  'photo_url', t.photo_url
)
FROM teachers t
JOIN users u ON u.id = t.user_id
WHERE t.user_id = $1`

type updateTeacherProfileInput struct {
	Email           string `json:"email"`
	Phone           string `json:"phone"`
	CurrentPassword string `json:"current_password"`
	NewPassword     string `json:"new_password"`
	ConfirmPassword string `json:"confirm_password"`
}

type uploadTeacherPhotoInput struct {
	Data string `json:"data"`
}

type createQuestionInput struct {
	QuestionType string  `json:"question_type"`
	Prompt       string  `json:"prompt"`
	Description  *string `json:"description"`
	Options      []struct {
		ID   string `json:"id"`
		Text string `json:"text"`
	} `json:"options"`
	// CorrectOptionKey is the option_key ('A', 'B', ...) of the correct
	// answer for single-answer types. Scoring compares the student's
	// selected option_key against questions.metadata.correct_option_key,
	// so a teacher-added question is only scoreable when this is set.
	CorrectOptionKey string   `json:"correct_option_key"`
	Items            []string `json:"items"`
	Required         bool     `json:"required"`
}

var teacherQuestionTypes = map[string]bool{
	"single_choice": true, "multiple_choice": true, "true_false": true,
	"short_text": true, "long_text": true, "numeric": true,
	"fill_blank": true, "matching": true, "ordering": true, "image_choice": true,
}

// prepareTeacherQuestion validates a new-question payload and returns the
// cleaned option texts plus the correct option key to store ('A'.. based
// on the cleaned option order). Choice questions need at least two
// options and, for single-answer types, a key pointing at a real option.
func prepareTeacherQuestion(input createQuestionInput) (string, []string, error) {
	prompt := strings.TrimSpace(input.Prompt)
	if prompt == "" || !teacherQuestionTypes[input.QuestionType] {
		return "", nil, errors.New("a question type and question text are required")
	}
	options := make([]string, 0, len(input.Options))
	for _, option := range input.Options {
		if text := strings.TrimSpace(option.Text); text != "" {
			options = append(options, text)
		}
	}
	needsOptions := map[string]bool{
		"single_choice": true, "multiple_choice": true,
		"true_false": true, "image_choice": true,
	}[input.QuestionType]
	correctKey := strings.ToUpper(strings.TrimSpace(input.CorrectOptionKey))
	if needsOptions {
		if len(options) < 2 {
			return "", nil, errors.New("choice questions need at least two options")
		}
		// Scoring is single-key based, so multi-select questions cannot
		// honestly carry one correct key; they are stored without one.
		if input.QuestionType == "multiple_choice" {
			correctKey = ""
		} else if len(correctKey) != 1 || correctKey[0] < 'A' ||
			int(correctKey[0]-'A') >= len(options) {
			return "", nil, errors.New("correct_option_key must point to one of the options")
		}
	} else {
		correctKey = ""
	}
	return correctKey, options, nil
}

func registerTeacherRoutes(mux *http.ServeMux, pool *pgxpool.Pool, cfg config.Config) {
	protect := func(h http.HandlerFunc) http.Handler {
		return auth.RequireAuth(cfg.JWTSecret, cfg.JWTIssuer)(auth.RequireRoles("teacher")(h))
	}

	mux.Handle("GET /api/teacher/me", protect(func(w http.ResponseWriter, r *http.Request) {
		user, _ := auth.UserFromContext(r.Context())
		sendQuery(w, r, pool, profileQuery, user.ID)
	}))

	mux.Handle("PUT /api/teacher/me", protect(func(w http.ResponseWriter, r *http.Request) {
		var input updateTeacherProfileInput
		decoder := json.NewDecoder(r.Body)
		decoder.DisallowUnknownFields()
		if err := decoder.Decode(&input); err != nil {
			writeJSON(w, http.StatusBadRequest, map[string]string{"error": "invalid JSON body"})
			return
		}

		input.Email = strings.TrimSpace(strings.ToLower(input.Email))
		input.Phone = strings.TrimSpace(input.Phone)
		if input.Email == "" || input.Phone == "" {
			writeJSON(w, http.StatusBadRequest, map[string]string{"error": "email and phone are required"})
			return
		}
		if (input.CurrentPassword == "") != (input.NewPassword == "") ||
			(input.NewPassword == "") != (input.ConfirmPassword == "") {
			writeJSON(w, http.StatusBadRequest, map[string]string{"error": "complete all password fields to change the password"})
			return
		}
		if input.NewPassword != "" && (input.NewPassword != input.ConfirmPassword || len(input.NewPassword) < 8) {
			writeJSON(w, http.StatusBadRequest, map[string]string{"error": "new passwords must match and contain at least 8 characters"})
			return
		}

		user, _ := auth.UserFromContext(r.Context())
		tx, err := pool.Begin(r.Context())
		if err != nil {
			writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "could not update account"})
			return
		}
		defer func() { _ = tx.Rollback(r.Context()) }()

		if input.NewPassword != "" {
			var storedHash string
			if err := tx.QueryRow(r.Context(), `SELECT password_hash FROM users WHERE id = $1`, user.ID).Scan(&storedHash); err != nil || !auth.CheckPassword(input.CurrentPassword, storedHash) {
				writeJSON(w, http.StatusBadRequest, map[string]string{"error": "current password is incorrect"})
				return
			}
			hash, err := auth.HashPassword(input.NewPassword)
			if err != nil {
				writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "could not update password"})
				return
			}
			if _, err := tx.Exec(r.Context(), `UPDATE users SET password_hash = $1 WHERE id = $2`, hash, user.ID); err != nil {
				writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "could not update password"})
				return
			}
		}
		if _, err := tx.Exec(r.Context(), `UPDATE users SET email = $1 WHERE id = $2`, input.Email, user.ID); err != nil {
			writeJSON(w, http.StatusConflict, map[string]string{"error": "email is already in use"})
			return
		}
		if _, err := tx.Exec(r.Context(), `UPDATE teachers SET phone = $1 WHERE user_id = $2`, input.Phone, user.ID); err != nil {
			writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "could not update account"})
			return
		}
		if err := tx.Commit(r.Context()); err != nil {
			writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "could not update account"})
			return
		}
		sendQuery(w, r, pool, profileQuery, user.ID)
	}))

	mux.Handle("POST /api/teacher/me/photo", protect(func(w http.ResponseWriter, r *http.Request) {
		var input uploadTeacherPhotoInput
		if err := json.NewDecoder(r.Body).Decode(&input); err != nil {
			writeJSON(w, http.StatusBadRequest, map[string]string{"error": "invalid JSON body"})
			return
		}
		data, err := base64.StdEncoding.DecodeString(input.Data)
		if err != nil || len(data) == 0 || len(data) > 5*1024*1024 {
			writeJSON(w, http.StatusBadRequest, map[string]string{"error": "choose an image smaller than 5 MB"})
			return
		}
		contentType := http.DetectContentType(data)
		extension := map[string]string{"image/jpeg": ".jpg", "image/png": ".png", "image/gif": ".gif"}[contentType]
		if extension == "" {
			writeJSON(w, http.StatusBadRequest, map[string]string{"error": "only JPG, PNG, or GIF images are allowed"})
			return
		}
		user, _ := auth.UserFromContext(r.Context())
		if err := os.MkdirAll("uploads", 0755); err != nil {
			writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "could not save image"})
			return
		}
		fileName := fmt.Sprintf("teacher-%d-%d%s", user.ID, time.Now().UnixNano(), extension)
		if err := os.WriteFile(filepath.Join("uploads", fileName), data, 0644); err != nil {
			writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "could not save image"})
			return
		}
		photoURL := "/uploads/" + fileName
		if _, err := pool.Exec(r.Context(), `UPDATE teachers SET photo_url = $1 WHERE user_id = $2`, photoURL, user.ID); err != nil {
			writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "could not save image"})
			return
		}
		writeJSON(w, http.StatusOK, map[string]string{"photo_url": photoURL})
	}))

	mux.Handle("GET /api/teacher/students", protect(func(w http.ResponseWriter, r *http.Request) {
		sendQuery(w, r, pool, studentsQuery)
	}))

	mux.Handle("GET /api/teacher/students/{studentID}", protect(func(w http.ResponseWriter, r *http.Request) {
		studentID, err := strconv.ParseInt(r.PathValue("studentID"), 10, 64)
		if err != nil || studentID < 1 {
			writeJSON(w, http.StatusBadRequest, map[string]string{"error": "invalid student id"})
			return
		}
		sendQuery(w, r, pool, teacherStudentDetailQuery, studentID)
	}))

	mux.Handle("GET /api/teacher/dashboard", protect(func(w http.ResponseWriter, r *http.Request) {
		sendQuery(w, r, pool, dashboardQuery)
	}))

	mux.Handle("GET /api/teacher/exams", protect(func(w http.ResponseWriter, r *http.Request) {
		rows, err := pool.Query(r.Context(), `SELECT id, title, grade FROM exams ORDER BY grade, title`)
		if err != nil {
			slog.Error("list teacher exams", "error", err)
			writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "could not load exams"})
			return
		}
		defer rows.Close()
		exams := make([]map[string]any, 0)
		for rows.Next() {
			var id int64
			var title string
			var grade int16
			if err := rows.Scan(&id, &title, &grade); err != nil {
				writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "could not load exams"})
				return
			}
			exams = append(exams, map[string]any{"id": id, "title": title, "grade": grade})
		}
		if err := rows.Err(); err != nil {
			writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "could not load exams"})
			return
		}
		writeJSON(w, http.StatusOK, exams)
	}))

	mux.Handle("POST /api/teacher/exams/{examID}/questions", protect(func(w http.ResponseWriter, r *http.Request) {
		var input createQuestionInput
		decoder := json.NewDecoder(r.Body)
		decoder.DisallowUnknownFields()
		if err := decoder.Decode(&input); err != nil {
			writeJSON(w, http.StatusBadRequest, map[string]string{"error": "invalid JSON body"})
			return
		}
		input.Prompt = strings.TrimSpace(input.Prompt)
		correctKey, options, err := prepareTeacherQuestion(input)
		if err != nil {
			writeJSON(w, http.StatusBadRequest, map[string]string{"error": err.Error()})
			return
		}
		var examID int64
		if _, err := fmt.Sscan(r.PathValue("examID"), &examID); err != nil || examID < 1 {
			writeJSON(w, http.StatusBadRequest, map[string]string{"error": "invalid exam id"})
			return
		}
		tx, err := pool.Begin(r.Context())
		if err != nil {
			writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "could not create question"})
			return
		}
		defer func() { _ = tx.Rollback(r.Context()) }()
		var position int
		if err := tx.QueryRow(r.Context(), `SELECT COALESCE(MAX(position), -1) + 1 FROM questions WHERE exam_id = $1`, examID).Scan(&position); err != nil {
			writeJSON(w, http.StatusNotFound, map[string]string{"error": "exam was not found"})
			return
		}
		var questionID int64
		if err := tx.QueryRow(r.Context(), `
			INSERT INTO questions (exam_id, question_type, prompt, description, is_required, position, metadata)
			SELECT id, $2::question_type, $3, $4, $5, $6,
				CASE WHEN $7 = '' THEN '{}'::jsonb
				     ELSE jsonb_build_object('correct_option_key', $7) END
			FROM exams WHERE id = $1
			RETURNING id`, examID, input.QuestionType, input.Prompt, input.Description, input.Required, position, correctKey).Scan(&questionID); err != nil {
			if errors.Is(err, pgx.ErrNoRows) {
				writeJSON(w, http.StatusNotFound, map[string]string{"error": "exam was not found"})
			} else {
				writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "could not create question"})
			}
			return
		}
		for index, text := range options {
			key := string(rune('A' + index))
			if _, err := tx.Exec(r.Context(), `INSERT INTO question_options (question_id, option_key, option_text, position) VALUES ($1, $2, $3, $4)`, questionID, key, text, index); err != nil {
				writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "could not save question options"})
				return
			}
		}
		if err := tx.Commit(r.Context()); err != nil {
			writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "could not create question"})
			return
		}
		writeJSON(w, http.StatusCreated, map[string]any{"id": questionID})
	}))
}

func sendQuery(w http.ResponseWriter, r *http.Request, pool *pgxpool.Pool, query string, args ...any) {
	var data []byte
	err := pool.QueryRow(r.Context(), query, args...).Scan(&data)
	if errors.Is(err, pgx.ErrNoRows) {
		writeJSON(w, http.StatusNotFound, map[string]string{"error": "not found"})
		return
	}
	if err != nil {
		slog.Error("teacher query", "error", err)
		writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "internal server error"})
		return
	}
	writeJSON(w, http.StatusOK, json.RawMessage(data))
}
