package users

import (
	"context"
	"errors"
	"fmt"

	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgconn"
	"github.com/jackc/pgx/v5/pgxpool"
)

var ErrNotFound = errors.New("user not found")
var ErrEmailTaken = errors.New("email already exists")

type Repository struct {
	pool *pgxpool.Pool
}

func NewRepository(pool *pgxpool.Pool) *Repository {
	return &Repository{
		pool: pool,
	}
}

func (r *Repository) FindByEmail(
	ctx context.Context,
	email string,
) (User, error) {
	var user User

	err := r.pool.QueryRow(
		ctx,
		`
		SELECT
			id,
			email,
			password_hash,
			role::text
		FROM users
		WHERE email = $1
		`,
		email,
	).Scan(
		&user.ID,
		&user.Email,
		&user.PasswordHash,
		&user.Role,
	)

	if errors.Is(err, pgx.ErrNoRows) {
		return User{}, ErrNotFound
	}

	if err != nil {
		return User{}, fmt.Errorf(
			"find user by email: %w",
			err,
		)
	}

	return user, nil
}

// FindStudentByFullName returns the account linked to an existing student
// profile. Student accounts use an internal email, so students sign in with
// their four-part name instead.
func (r *Repository) FindStudentByFullName(ctx context.Context, fullName string) (User, error) {
	var user User
	err := r.pool.QueryRow(ctx, `
		SELECT u.id, u.email, u.password_hash, u.role::text
		FROM students s
		JOIN users u ON u.id = s.user_id
		WHERE s.full_name = $1
		ORDER BY s.id
		LIMIT 1`, fullName).Scan(&user.ID, &user.Email, &user.PasswordHash, &user.Role)
	if errors.Is(err, pgx.ErrNoRows) {
		return User{}, ErrNotFound
	}
	if err != nil {
		return User{}, fmt.Errorf("find student by full name: %w", err)
	}
	return user, nil
}

// CreateStudent creates the account and its student profile atomically.
// The passwordHash must already be hashed; plain-text passwords never reach
// this repository or the database.
func (r *Repository) CreateStudent(ctx context.Context, input CreateStudentInput) (User, error) {
	tx, err := r.pool.Begin(ctx)
	if err != nil {
		return User{}, fmt.Errorf("begin student registration: %w", err)
	}
	defer func() { _ = tx.Rollback(ctx) }()

	var user User
	err = tx.QueryRow(
		ctx,
		`INSERT INTO users (email, password_hash, role)
		 VALUES ($1, $2, 'student')
		 RETURNING id, email, password_hash, role::text`,
		input.Email, input.PasswordHash,
	).Scan(&user.ID, &user.Email, &user.PasswordHash, &user.Role)
	if err != nil {
		var pgErr *pgconn.PgError
		if errors.As(err, &pgErr) && pgErr.Code == "23505" {
			return User{}, ErrEmailTaken
		}
		return User{}, fmt.Errorf("create user: %w", err)
	}

	_, err = tx.Exec(
		ctx,
		`INSERT INTO students (user_id, full_name, grade, school, section)
		 VALUES ($1, $2, $3, $4, $5)`,
		user.ID, input.FullName, input.Grade, input.School, input.Section,
	)
	if err != nil {
		return User{}, fmt.Errorf("create student profile: %w", err)
	}
	if err := tx.Commit(ctx); err != nil {
		return User{}, fmt.Errorf("commit student registration: %w", err)
	}
	return user, nil
}
