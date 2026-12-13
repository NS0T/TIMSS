package config

import (
	"fmt"
	"os"
	"strconv"
	"time"
)

type Config struct {
	AppEnv       string
	HTTPAddr     string
	DatabaseURL  string
	DBMaxConns   int32
	DBMinConns   int32
	JWTSecret    string
	JWTIssuer    string
	JWTAccessTTL time.Duration
}

func Load() (Config, error) {
	maxConns, err := intEnv("DB_MAX_CONNS", 10)
	if err != nil {
		return Config{}, err
	}

	minConns, err := intEnv("DB_MIN_CONNS", 2)
	if err != nil {
		return Config{}, err
	}

	databaseURL := os.Getenv("DATABASE_URL")
	if databaseURL == "" {
		return Config{}, fmt.Errorf("DATABASE_URL is required")
	}

	jwtSecret := os.Getenv("JWT_SECRET")
	if len(jwtSecret) < 32 {
		return Config{}, fmt.Errorf(
			"JWT_SECRET must be at least 32 characters",
		)
	}

	jwtAccessTTL, err := durationEnv(
		"JWT_ACCESS_TTL",
		24*time.Hour,
	)
	if err != nil {
		return Config{}, err
	}

	if jwtAccessTTL <= 0 {
		return Config{}, fmt.Errorf(
			"JWT_ACCESS_TTL must be positive",
		)
	}

	return Config{
		AppEnv:       os.Getenv("APP_ENV"),
		HTTPAddr:     valueOr("HTTP_ADDR", ":8080"),
		DatabaseURL:  databaseURL,
		DBMaxConns:   int32(maxConns),
		DBMinConns:   int32(minConns),
		JWTSecret:    jwtSecret,
		JWTIssuer:    valueOr("JWT_ISSUER", "timss-api"),
		JWTAccessTTL: jwtAccessTTL,
	}, nil
}

func valueOr(key, fallback string) string {
	value := os.Getenv(key)
	if value != "" {
		return value
	}

	return fallback
}

func intEnv(key string, fallback int) (int, error) {
	value := os.Getenv(key)
	if value == "" {
		return fallback, nil
	}

	parsed, err := strconv.Atoi(value)
	if err != nil {
		return 0, fmt.Errorf(
			"%s must be an integer: %w",
			key,
			err,
		)
	}

	return parsed, nil
}

func durationEnv(
	key string,
	fallback time.Duration,
) (time.Duration, error) {
	value := os.Getenv(key)
	if value == "" {
		return fallback, nil
	}

	parsed, err := time.ParseDuration(value)
	if err != nil {
		return 0, fmt.Errorf(
			"%s must be a duration such as 24h: %w",
			key,
			err,
		)
	}

	return parsed, nil
}
