-- Exams are timed practice runs: five minutes per attempt.
UPDATE exams
SET duration_seconds = 300
WHERE duration_seconds IS DISTINCT FROM 300;
