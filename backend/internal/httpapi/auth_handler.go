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

func (h *authHandler) registerStudent(w http.ResponseWriter, r *http.Request) {
	var input auth.RegisterStudentInput
	decoder := json.NewDecoder(r.Body)
	decoder.DisallowUnknownFields()
	if err := decoder.Decode(&input); err != nil {
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "invalid JSON body"})
		return
	}

	response, err := h.service.RegisterStudent(r.Context(), input)
	if err != nil {
		if errors.Is(err, auth.ErrInvalidRegistration) {
			writeJSON(w, http.StatusBadRequest, map[string]string{"error": "enter a four-part name, school, section, and a password of at least 8 characters"})
			return
		}
		if errors.Is(err, auth.ErrStudentAlreadyExists) {
			writeJSON(w, http.StatusConflict, map[string]string{"error": "An account with this student name already exists. Please sign in."})
			return
		}
		writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "could not create student account"})
		return
	}
	writeJSON(w, http.StatusCreated, response)
}

func (h *authHandler) loginStudent(w http.ResponseWriter, r *http.Request) {
	var input struct {
		FullName string `json:"full_name"`
		Password string `json:"password"`
	}
	if err := json.NewDecoder(r.Body).Decode(&input); err != nil {
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "invalid JSON body"})
		return
	}
	response, err := h.service.LoginStudent(r.Context(), input.FullName, input.Password)
	if errors.Is(err, auth.ErrStudentNotFound) {
		writeJSON(w, http.StatusNotFound, map[string]string{"error": "student account not found"})
		return
	}
	if errors.Is(err, auth.ErrInvalidCredentials) {
		writeJSON(w, http.StatusUnauthorized, map[string]string{"error": "incorrect student name or password"})
		return
	}
	if err != nil {
		writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "could not sign in"})
		return
	}
	writeJSON(w, http.StatusOK, response)
}
