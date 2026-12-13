package auth

import (
	"context"
	"crypto/rand"
	"encoding/hex"
	"errors"
	"strings"
	"time"

	"timss/internal/users"
)

var ErrInvalidCredentials = errors.New("invalid credentials")
var ErrInvalidRegistration = errors.New("invalid student registration")
var ErrStudentNotFound = errors.New("student account not found")
var ErrStudentAlreadyExists = errors.New("student account already exists")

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

func (s *Service) RegisterStudent(ctx context.Context, input RegisterStudentInput) (LoginResponse, error) {
	fullName := strings.Join(strings.Fields(input.FullName), " ")
	school := strings.TrimSpace(input.School)
	section := strings.TrimSpace(input.Section)
	grade := input.Grade
	if grade == 0 {
		grade = 8
	}
	if len(strings.Fields(fullName)) != 4 || school == "" || section == "" ||
		len(input.Password) < 8 || (grade != 4 && grade != 8) {
		return LoginResponse{}, ErrInvalidRegistration
	}
	if _, err := s.repository.FindStudentByFullName(ctx, fullName); err == nil {
		return LoginResponse{}, ErrStudentAlreadyExists
	} else if !errors.Is(err, users.ErrNotFound) {
		return LoginResponse{}, err
	}

	passwordHash, err := HashPassword(input.Password)
	if err != nil {
		return LoginResponse{}, err
	}

	var storedUser users.User
	for range 3 {
		email, err := internalStudentEmail()
		if err != nil {
			return LoginResponse{}, err
		}
		storedUser, err = s.repository.CreateStudent(ctx, users.CreateStudentInput{
			Email: email, PasswordHash: passwordHash, FullName: fullName,
			Grade: grade, School: school, Section: section,
		})
		if !errors.Is(err, users.ErrEmailTaken) {
			break
		}
	}
	if err != nil {
		return LoginResponse{}, err
	}

	user := User{ID: storedUser.ID, Email: storedUser.Email, Role: storedUser.Role}
	token, err := IssueToken(user, s.secret, s.issuer, s.ttl)
	if err != nil {
		return LoginResponse{}, err
	}
	return LoginResponse{AccessToken: token, TokenType: "Bearer", ExpiresIn: int64(s.ttl.Seconds()), User: user}, nil
}

func (s *Service) LoginStudent(ctx context.Context, fullName, password string) (LoginResponse, error) {
	fullName = strings.Join(strings.Fields(fullName), " ")
	if len(strings.Fields(fullName)) != 4 || password == "" {
		return LoginResponse{}, ErrInvalidCredentials
	}
	storedUser, err := s.repository.FindStudentByFullName(ctx, fullName)
	if errors.Is(err, users.ErrNotFound) {
		return LoginResponse{}, ErrStudentNotFound
	}
	if err != nil {
		return LoginResponse{}, err
	}
	if !CheckPassword(password, storedUser.PasswordHash) {
		return LoginResponse{}, ErrInvalidCredentials
	}
	user := User{ID: storedUser.ID, Email: storedUser.Email, Role: storedUser.Role}
	token, err := IssueToken(user, s.secret, s.issuer, s.ttl)
	if err != nil {
		return LoginResponse{}, err
	}
	return LoginResponse{AccessToken: token, TokenType: "Bearer", ExpiresIn: int64(s.ttl.Seconds()), User: user}, nil
}

func internalStudentEmail() (string, error) {
	bytes := make([]byte, 16)
	if _, err := rand.Read(bytes); err != nil {
		return "", err
	}
	return "student-" + hex.EncodeToString(bytes) + "@timss.local", nil
}
