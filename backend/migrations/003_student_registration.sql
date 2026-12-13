-- Student registration details collected by the mobile application.
ALTER TABLE students
  ADD COLUMN IF NOT EXISTS school TEXT NOT NULL DEFAULT '';

ALTER TABLE students
  DROP CONSTRAINT IF EXISTS students_school_not_blank;

ALTER TABLE students
  ADD CONSTRAINT students_school_not_blank CHECK (btrim(school) <> '');
