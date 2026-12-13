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
		Text string `json:"text"`
	} `json:"options"`
	Items    []string `json:"items"`
	Required bool     `json:"required"`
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
		validTypes := map[string]bool{
			"single_choice": true, "multiple_choice": true, "true_false": true,
			"short_text": true, "long_text": true, "numeric": true,
			"fill_blank": true, "matching": true, "ordering": true, "image_choice": true,
		}
		if input.Prompt == "" || !validTypes[input.QuestionType] {
			writeJSON(w, http.StatusBadRequest, map[string]string{"error": "a question type and question text are required"})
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
			INSERT INTO questions (exam_id, question_type, prompt, description, is_required, position)
			SELECT id, $2::question_type, $3, $4, $5, $6 FROM exams WHERE id = $1
			RETURNING id`, examID, input.QuestionType, input.Prompt, input.Description, input.Required, position).Scan(&questionID); err != nil {
			if errors.Is(err, pgx.ErrNoRows) {
				writeJSON(w, http.StatusNotFound, map[string]string{"error": "exam was not found"})
			} else {
				writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "could not create question"})
			}
			return
		}
		for index, option := range input.Options {
			text := strings.TrimSpace(option.Text)
			if text == "" {
				continue
			}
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
