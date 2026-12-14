-- The comprehensive Grade 8 exam is stored as a real exam row (without its own
-- questions) so full-exam attempts can be recorded next to topic attempts.
INSERT INTO exams (title, grade, subject_id, topic_id, duration_seconds, published)
SELECT 'Grade 8 Full Exam', 8, NULL, NULL, 300, true
WHERE NOT EXISTS (
  SELECT 1 FROM exams WHERE grade = 8 AND title = 'Grade 8 Full Exam'
);
