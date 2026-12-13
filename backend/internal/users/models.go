package users

type User struct {
	ID           int64
	Email        string
	PasswordHash string
	Role         string
}

type CreateStudentInput struct {
	Email        string
	PasswordHash string
	FullName     string
	Grade        int16
	School       string
	Section      string
}
