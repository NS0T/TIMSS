package httpapi

import (
	"encoding/json"
	"errors"
	"net/http"

	"timss/internal/auth"
)

type authHandler struct {
	service *auth.Service
}

func newAuthHandler(service *auth.Service) *authHandler {
	return &authHandler{service: service}
}

func (h *authHandler) login(w http.ResponseWriter, r *http.Request) {
	if r.Header.Get("Content-Type") == "" {
		// JSON decoding below still works, but clients should send application/json.
	}

	var input auth.LoginInput
	decoder := json.NewDecoder(r.Body)
	decoder.DisallowUnknownFields()
	if err := decoder.Decode(&input); err != nil {
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "invalid JSON body"})
		return
	}

	response, err := h.service.Login(r.Context(), input)
	if err != nil {
		if errors.Is(err, auth.ErrInvalidCredentials) {
			writeJSON(w, http.StatusUnauthorized, map[string]string{"error": "invalid email or password"})
			return
		}
		writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "internal server error"})
		return
	}

	writeJSON(w, http.StatusOK, response)
}
