package httpapi

import (
	"encoding/json"
	"errors"
	"log/slog"
	"net/http"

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
SELECT json_build_object('name', full_name, 'photo_url', photo_url)
FROM teachers
WHERE user_id = $1`

func registerTeacherRoutes(mux *http.ServeMux, pool *pgxpool.Pool, cfg config.Config) {
	protect := func(h http.HandlerFunc) http.Handler {
		return auth.RequireAuth(cfg.JWTSecret, cfg.JWTIssuer)(auth.RequireRoles("teacher")(h))
	}

	mux.Handle("GET /api/teacher/me", protect(func(w http.ResponseWriter, r *http.Request) {
		user, _ := auth.UserFromContext(r.Context())
		sendQuery(w, r, pool, profileQuery, user.ID)
	}))

	mux.Handle("GET /api/teacher/students", protect(func(w http.ResponseWriter, r *http.Request) {
		sendQuery(w, r, pool, studentsQuery)
	}))

	mux.Handle("GET /api/teacher/dashboard", protect(func(w http.ResponseWriter, r *http.Request) {
		sendQuery(w, r, pool, dashboardQuery)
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
