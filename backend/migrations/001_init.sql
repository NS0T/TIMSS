CREATE EXTENSION IF NOT EXISTS citext;

CREATE TYPE user_role AS ENUM ('student', 'teacher', 'admin');
CREATE TYPE question_type AS ENUM (
  'single_choice',
  'multiple_choice',
  'true_false',
  'short_text',
  'long_text',
  'numeric',
  'fill_blank',
  'matching',
  'ordering',
  'image_choice'
);

CREATE TABLE users (
  id BIGSERIAL PRIMARY KEY,
  email CITEXT NOT NULL UNIQUE,
  password_hash TEXT NOT NULL,
  role user_role NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE students (
  id BIGSERIAL PRIMARY KEY,
  user_id BIGINT NOT NULL UNIQUE REFERENCES users(id) ON DELETE CASCADE,
  full_name TEXT NOT NULL,
  grade SMALLINT NOT NULL CHECK (grade IN (4, 8)),
  section TEXT NOT NULL,
  photo_url TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE teachers (
  id BIGSERIAL PRIMARY KEY,
  user_id BIGINT NOT NULL UNIQUE REFERENCES users(id) ON DELETE CASCADE,
  full_name TEXT NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE subjects (
  id BIGSERIAL PRIMARY KEY,
  name TEXT NOT NULL,
  code TEXT NOT NULL UNIQUE
);

CREATE TABLE topics (
  id BIGSERIAL PRIMARY KEY,
  subject_id BIGINT NOT NULL REFERENCES subjects(id) ON DELETE CASCADE,
  name TEXT NOT NULL,
  UNIQUE(subject_id, name)
);

CREATE TABLE exams (
  id BIGSERIAL PRIMARY KEY,
  title TEXT NOT NULL,
  grade SMALLINT NOT NULL CHECK (grade IN (4, 8)),
  subject_id BIGINT REFERENCES subjects(id) ON DELETE SET NULL,
  topic_id BIGINT REFERENCES topics(id) ON DELETE SET NULL,
  duration_seconds INTEGER CHECK (duration_seconds IS NULL OR duration_seconds > 0),
  published BOOLEAN NOT NULL DEFAULT false,
  created_by BIGINT REFERENCES teachers(id) ON DELETE SET NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE questions (
  id BIGSERIAL PRIMARY KEY,
  exam_id BIGINT NOT NULL REFERENCES exams(id) ON DELETE CASCADE,
  question_type question_type NOT NULL,
  prompt TEXT NOT NULL,
  description TEXT,
  image_url TEXT,
  points NUMERIC(8,2) NOT NULL DEFAULT 1 CHECK (points > 0),
  is_required BOOLEAN NOT NULL DEFAULT true,
  position INTEGER NOT NULL CHECK (position >= 0),
  metadata JSONB NOT NULL DEFAULT '{}'::jsonb,
  UNIQUE(exam_id, position)
);

CREATE TABLE question_options (
  id BIGSERIAL PRIMARY KEY,
  question_id BIGINT NOT NULL REFERENCES questions(id) ON DELETE CASCADE,
  option_key TEXT NOT NULL,
  option_text TEXT NOT NULL,
  image_url TEXT,
  position INTEGER NOT NULL CHECK (position >= 0),
  UNIQUE(question_id, option_key),
  UNIQUE(question_id, position)
);

CREATE TABLE question_matching_pairs (
  id BIGSERIAL PRIMARY KEY,
  question_id BIGINT NOT NULL REFERENCES questions(id) ON DELETE CASCADE,
  left_text TEXT NOT NULL,
  right_text TEXT NOT NULL,
  position INTEGER NOT NULL CHECK (position >= 0),
  UNIQUE(question_id, position)
);

CREATE TABLE question_order_items (
  id BIGSERIAL PRIMARY KEY,
  question_id BIGINT NOT NULL REFERENCES questions(id) ON DELETE CASCADE,
  item_text TEXT NOT NULL,
  correct_position INTEGER NOT NULL CHECK (correct_position >= 0),
  UNIQUE(question_id, correct_position)
);

CREATE TABLE attempts (
  id BIGSERIAL PRIMARY KEY,
  exam_id BIGINT NOT NULL REFERENCES exams(id) ON DELETE RESTRICT,
  student_id BIGINT NOT NULL REFERENCES students(id) ON DELETE RESTRICT,
  started_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  submitted_at TIMESTAMPTZ,
  score NUMERIC(8,2),
  UNIQUE(exam_id, student_id, started_at)
);

CREATE TABLE answers (
  id BIGSERIAL PRIMARY KEY,
  attempt_id BIGINT NOT NULL REFERENCES attempts(id) ON DELETE CASCADE,
  question_id BIGINT NOT NULL REFERENCES questions(id) ON DELETE RESTRICT,
  value JSONB NOT NULL,
  is_correct BOOLEAN,
  score NUMERIC(8,2),
  answered_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  UNIQUE(attempt_id, question_id)
);

CREATE INDEX idx_students_grade ON students(grade);
CREATE INDEX idx_exams_grade_subject ON exams(grade, subject_id);
CREATE INDEX idx_questions_exam_position ON questions(exam_id, position);
CREATE INDEX idx_attempts_student ON attempts(student_id);
CREATE INDEX idx_answers_attempt ON answers(attempt_id);
