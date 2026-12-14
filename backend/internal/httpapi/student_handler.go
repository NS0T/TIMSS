package httpapi

import (
	"encoding/base64"
	"encoding/json"
	"fmt"
	"net/http"
	"os"
	"path/filepath"
	"strings"
	"time"

	"github.com/jackc/pgx/v5/pgxpool"

	"timss/internal/auth"
	"timss/internal/config"
)

const studentProfileQuery = `SELECT json_build_object('full_name', s.full_name, 'school', s.school, 'section', s.section, 'grade', s.grade, 'photo_url', s.photo_url) FROM students s WHERE s.user_id = $1`

const studentDashboardQuery = `
WITH me AS (SELECT * FROM students WHERE user_id = $1), attempt_totals AS (SELECT a.id AS attempt_id, COALESCE(SUM(q.points), 0) AS total FROM attempts a JOIN answers ans ON ans.attempt_id = a.id JOIN questions q ON q.id = ans.question_id GROUP BY a.id), full_attempt AS (SELECT a.id, a.score, a.submitted_at, at.total FROM attempts a JOIN exams e ON e.id = a.exam_id JOIN attempt_totals at ON at.attempt_id = a.id JOIN me ON me.id = a.student_id WHERE a.submitted_at IS NOT NULL AND a.score IS NOT NULL AND e.grade = 8 AND e.topic_id IS NULL AND e.title = 'Grade 8 Full Exam' ORDER BY a.submitted_at DESC LIMIT 1)
SELECT json_build_object(
  'profile', (SELECT json_build_object('name', full_name, 'grade_label', 'Grade ' || grade, 'section', section, 'total_average', (SELECT AVG(a.score / NULLIF(at.total, 0) * 100) FROM attempts a JOIN attempt_totals at ON at.attempt_id = a.id WHERE a.student_id = me.id AND a.submitted_at IS NOT NULL AND a.score IS NOT NULL)) FROM me),
  'latest_topic_scores', COALESCE((SELECT json_agg(x) FROM (SELECT DISTINCT ON (e.topic_id) (s.code || '-' || lower(replace(replace(t.name, ' & ', '-'), ' ', '-'))) AS topic_id, a.score, at.total AS maximum_score, a.submitted_at AS completed_at FROM attempts a JOIN exams e ON e.id=a.exam_id JOIN subjects s ON s.id=e.subject_id JOIN topics t ON t.id=e.topic_id JOIN attempt_totals at ON at.attempt_id=a.id JOIN me ON me.id=a.student_id WHERE a.submitted_at IS NOT NULL AND a.score IS NOT NULL AND e.topic_id IS NOT NULL ORDER BY e.topic_id, a.submitted_at DESC) x), '[]'::json),
  'latest_full_exam', (SELECT json_build_object('attempt_id', fa.id, 'title', 'Grade 8 Full Exam', 'score', fa.score, 'maximum_score', fa.total, 'completed_at', fa.submitted_at, 'topics', COALESCE((SELECT json_agg(json_build_object('subject', s.name, 'topic', t.name, 'correct', x.correct, 'total', x.total) ORDER BY s.name, t.name) FROM (SELECT q.exam_id, COUNT(*) AS total, COUNT(*) FILTER (WHERE ans.is_correct) AS correct FROM answers ans JOIN questions q ON q.id = ans.question_id WHERE ans.attempt_id = fa.id GROUP BY q.exam_id) x JOIN exams qe ON qe.id = x.exam_id JOIN topics t ON t.id = qe.topic_id JOIN subjects s ON s.id = t.subject_id), '[]'::json)) FROM full_attempt fa)
)`

const studentHistoryQuery = `
WITH me AS (SELECT id FROM students WHERE user_id = $1), attempt_totals AS (SELECT a.id AS attempt_id, COALESCE(SUM(q.points), 0) AS total FROM attempts a JOIN answers ans ON ans.attempt_id = a.id JOIN questions q ON q.id = ans.question_id GROUP BY a.id), completed AS (SELECT a.id, a.exam_id, e.title, e.grade, a.submitted_at, a.score, at.total FROM attempts a JOIN exams e ON e.id=a.exam_id JOIN attempt_totals at ON at.attempt_id=a.id JOIN me ON me.id=a.student_id WHERE a.submitted_at IS NOT NULL AND a.score IS NOT NULL), latest AS (SELECT DISTINCT ON (exam_id) * FROM completed ORDER BY exam_id, submitted_at DESC)
SELECT json_build_object('total_exams_taken', (SELECT COUNT(*) FROM completed), 'average_score', (SELECT AVG(score / NULLIF(total, 0) * 100) FROM latest), 'attempts', COALESCE((SELECT json_agg(json_build_object('attempt_id', id, 'exam_title', title, 'grade_label', 'Grade ' || grade, 'completed_at', submitted_at, 'score', score, 'maximum_score', total) ORDER BY submitted_at DESC) FROM completed), '[]'::json))`

type updateStudentProfileInput struct {
	FullName string `json:"full_name"`
	School   string `json:"school"`
	Section  string `json:"section"`
	Grade    int16  `json:"grade"`
}

func registerStudentRoutes(mux *http.ServeMux, pool *pgxpool.Pool, cfg config.Config) {
	protect := func(h http.HandlerFunc) http.Handler {
		return auth.RequireAuth(cfg.JWTSecret, cfg.JWTIssuer)(auth.RequireRoles("student")(h))
	}
	mux.Handle("GET /api/students/me", protect(func(w http.ResponseWriter, r *http.Request) {
		user, _ := auth.UserFromContext(r.Context())
		sendQuery(w, r, pool, studentProfileQuery, user.ID)
	}))
	mux.Handle("PUT /api/students/me", protect(func(w http.ResponseWriter, r *http.Request) {
		var input updateStudentProfileInput
		if err := json.NewDecoder(r.Body).Decode(&input); err != nil {
			writeJSON(w, http.StatusBadRequest, map[string]string{"error": "invalid JSON body"})
			return
		}
		input.FullName = strings.Join(strings.Fields(input.FullName), " ")
		input.School = strings.TrimSpace(input.School)
		input.Section = strings.TrimSpace(input.Section)
		if input.FullName == "" || input.School == "" || input.Section == "" || (input.Grade != 4 && input.Grade != 8) {
			writeJSON(w, http.StatusBadRequest, map[string]string{"error": "name, school, section, and grade are required"})
			return
		}
		user, _ := auth.UserFromContext(r.Context())
		if _, err := pool.Exec(r.Context(), `UPDATE students SET full_name=$1, school=$2, section=$3, grade=$4 WHERE user_id=$5`, input.FullName, input.School, input.Section, input.Grade, user.ID); err != nil {
			writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "could not update profile"})
			return
		}
		sendQuery(w, r, pool, studentProfileQuery, user.ID)
	}))
	mux.Handle("GET /api/students/me/dashboard", protect(func(w http.ResponseWriter, r *http.Request) {
		user, _ := auth.UserFromContext(r.Context())
		sendQuery(w, r, pool, studentDashboardQuery, user.ID)
	}))
	mux.Handle("GET /api/students/me/history", protect(func(w http.ResponseWriter, r *http.Request) {
		user, _ := auth.UserFromContext(r.Context())
		sendQuery(w, r, pool, studentHistoryQuery, user.ID)
	}))
	mux.Handle("POST /api/students/me/photo", protect(func(w http.ResponseWriter, r *http.Request) {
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
		extension := map[string]string{"image/jpeg": ".jpg", "image/png": ".png", "image/gif": ".gif"}[http.DetectContentType(data)]
		if extension == "" {
			writeJSON(w, http.StatusBadRequest, map[string]string{"error": "only JPG, PNG, or GIF images are allowed"})
			return
		}
		user, _ := auth.UserFromContext(r.Context())
		if err := os.MkdirAll("uploads", 0755); err != nil {
			writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "could not save image"})
			return
		}
		fileName := fmt.Sprintf("student-%d-%d%s", user.ID, time.Now().UnixNano(), extension)
		if err := os.WriteFile(filepath.Join("uploads", fileName), data, 0644); err != nil {
			writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "could not save image"})
			return
		}
		photoURL := "/uploads/" + fileName
		if _, err := pool.Exec(r.Context(), `UPDATE students SET photo_url = $1 WHERE user_id = $2`, photoURL, user.ID); err != nil {
			writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "could not save image"})
			return
		}
		writeJSON(w, http.StatusOK, map[string]string{"photo_url": photoURL})
	}))
}
