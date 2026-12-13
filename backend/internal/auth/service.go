package auth

import (
	"context"
	"errors"
	"strings"
	"time"

	"timss/internal/users"
)

var ErrInvalidCredentials = errors.New("invalid credentials")

type Service struct {
	repository *users.Repository
	secret     string
	issuer     string
	ttl        time.Duration
}

func NewService(
	repository *users.Repository,
	secret string,
	issuer string,
	ttl time.Duration,
) *Service {
	return &Service{
		repository: repository,
		secret:     secret,
		issuer:     issuer,
		ttl:        ttl,
	}
}

func (s *Service) Login(
	ctx context.Context,
	input LoginInput,
) (LoginResponse, error) {
	email := strings.TrimSpace(
		strings.ToLower(input.Email),
	)

	if email == "" || input.Password == "" {
		return LoginResponse{}, ErrInvalidCredentials
	}

	storedUser, err := s.repository.FindByEmail(ctx, email)
	if err != nil {
		if errors.Is(err, users.ErrNotFound) {
			return LoginResponse{}, ErrInvalidCredentials
		}

		return LoginResponse{}, err
	}

	if !CheckPassword(input.Password, storedUser.PasswordHash) {
		return LoginResponse{}, ErrInvalidCredentials
	}

	user := User{
		ID:    storedUser.ID,
		Email: storedUser.Email,
		Role:  storedUser.Role,
	}

	token, err := IssueToken(
		user,
		s.secret,
		s.issuer,
		s.ttl,
	)
	if err != nil {
		return LoginResponse{}, err
	}

	return LoginResponse{
		AccessToken: token,
		TokenType:   "Bearer",
		ExpiresIn:   int64(s.ttl.Seconds()),
		User:        user,
	}, nil
}