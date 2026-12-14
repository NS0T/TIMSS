-- Topic exams are short practice runs, while the comprehensive Grade 8 exam
-- needs enough time to answer every topic: 10 minutes and 30 minutes.
UPDATE exams
SET duration_seconds = 600
WHERE grade = 8 AND topic_id IS NOT NULL;

UPDATE exams
SET duration_seconds = 1800
WHERE grade = 8 AND topic_id IS NULL AND title = 'Grade 8 Full Exam';
