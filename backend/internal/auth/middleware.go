package auth

import "net/http"

func RequireAuth(secret, issuer string) func(http.Handler) http.Handler {
	return func(next http.Handler) http.Handler {
		return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
			rawToken, err := BearerToken(r)
			if err != nil {
				writeUnauthorized(w)
				return
			}

			user, err := ParseToken(rawToken, secret, issuer)
			if err != nil {
				writeUnauthorized(w)
				return
			}

			ctx := withUser(r.Context(), user)
			requestWithUser := r.WithContext(ctx)

			next.ServeHTTP(w, requestWithUser)
		})
	}
}

func RequireRoles(roles ...string) func(http.Handler) http.Handler {
	allowedRoles := make(map[string]struct{}, len(roles))

	for _, role := range roles {
		allowedRoles[role] = struct{}{}
	}

	return func(next http.Handler) http.Handler {
		return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
			user, ok := UserFromContext(r.Context())
			if !ok {
				writeUnauthorized(w)
				return
			}

			if _, allowed := allowedRoles[user.Role]; !allowed {
				writeForbidden(w)
				return
			}

			next.ServeHTTP(w, r)
		})
	}
}

func writeUnauthorized(w http.ResponseWriter) {
	w.Header().Set("WWW-Authenticate", "Bearer")

	writeJSON(
		w,
		http.StatusUnauthorized,
		map[string]string{
			"error": "unauthorized",
		},
	)
}

func writeForbidden(w http.ResponseWriter) {
	writeJSON(
		w,
		http.StatusForbidden,
		map[string]string{
			"error": "forbidden",
		},
	)
}