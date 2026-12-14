package httpapi

import (
	"context"
	"encoding/json"
	"net/http"

	"github.com/jackc/pgx/v5/pgxpool"

	"timss/internal/auth"
	"timss/internal/config"
	"timss/internal/users"
)

func New(
	pool *pgxpool.Pool,
	cfg config.Config,
) http.Handler {
	mux := http.NewServeMux()

	mux.HandleFunc(
		"GET /health",
		health(pool),
	)
	mux.Handle(
		"GET /uploads/",
		http.StripPrefix("/uploads/", http.FileServer(http.Dir("uploads"))),
	)

	userRepository := users.NewRepository(pool)

	authService := auth.NewService(
		userRepository,
		cfg.JWTSecret,
		cfg.JWTIssuer,
		cfg.JWTAccessTTL,
	)

	authHandler := newAuthHandler(authService)

	mux.HandleFunc(
		"POST /api/auth/login",
		authHandler.login,
	)
	mux.HandleFunc(
		"POST /api/auth/students/register",
		authHandler.registerStudent,
	)
	mux.HandleFunc(
		"POST /api/auth/students/login",
		authHandler.loginStudent,
	)

	registerTeacherRoutes(mux, pool, cfg)
	registerStudentRoutes(mux, pool, cfg)
	registerStudentExamRoutes(mux, pool, cfg)
	registerGuestExamRoutes(mux, pool)
	return mux
}

func health(pool *pgxpool.Pool) http.HandlerFunc {
	return func(w http.ResponseWriter, r *http.Request) {
		err := pool.Ping(
			context.WithoutCancel(r.Context()),
		)
		if err != nil {
			writeJSON(
				w,
				http.StatusServiceUnavailable,
				map[string]string{
					"status": "unhealthy",
				},
			)
			return
		}

		writeJSON(
			w,
			http.StatusOK,
			map[string]string{
				"status": "ok",
			},
		)
	}
}

func writeJSON(
	w http.ResponseWriter,
	status int,
	value any,
) {
	w.Header().Set(
		"Content-Type",
		"application/json",
	)

	w.WriteHeader(status)

	_ = json.NewEncoder(w).Encode(value)
}
