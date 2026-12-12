# Future exam backend contract

No backend or database exists in this Flutter project today. This document is a
contract for a future service; it must not be treated as a source of seeded
questions, exam attempts, or results.

## Entity relationships

```text
User 1--* ExamAttempt *--1 Exam
Grade 1--* Subject 1--* Topic
Grade 1--* Exam
Exam *--* Topic
Exam 1--* Question
ExamAttempt 1--* StudentAnswer *--1 Question
ExamAttempt 1--0..1 ExamResult
```

Suggested entities and essential fields:

- `users`: `id`, identity-provider reference, `displayName`, timestamps.
- `grades`: `id`, `number`, `label`.
- `subjects`: `id`, `gradeId`, `name`, `area`.
- `topics`: `id`, `subjectId`, `name`, `sortOrder`.
- `questions`: `id`, `topicId`, lifecycle status, question payload, scoring
  metadata. Question payload format and scoring fields remain undefined.
- `exams`: `id`, `gradeId`, `kind` (`topic` or `fullGrade`), `title`, lifecycle
  status. A join table `exam_topics` associates full exams with topics.
- `exam_attempts`: `id`, `examId`, `userId`, status, timing timestamps.
- `student_answers`: `id`, `attemptId`, `questionId`, answer payload, saved time.
- `exam_results`: `id`, `attemptId`, status, calculated-at timestamp, result
  payload. Scoring and result payloads are intentionally unspecified.

## API v1 contracts

All endpoints require authenticated users except the public catalog endpoints
if product policy allows them. IDs are opaque strings. The API must return only
published exams and questions to a student.

| Method | Endpoint | Purpose |
| --- | --- | --- |
| GET | `/v1/grades` | List available grades. |
| GET | `/v1/grades/{gradeId}/subjects` | List subjects and topics. |
| GET | `/v1/exams?gradeId={id}` | List published exam metadata only. |
| GET | `/v1/exams/{examId}` | Read exam metadata and availability. |
| POST | `/v1/exams/{examId}/attempts` | Create a real attempt only after content publication. |
| GET | `/v1/attempts/{attemptId}` | Read attempt state. |
| PUT | `/v1/attempts/{attemptId}/answers/{questionId}` | Save one student answer. |
| POST | `/v1/attempts/{attemptId}/submit` | Request submission; grading behavior is TBD. |
| GET | `/v1/attempts/{attemptId}/result` | Read result only when actually produced. |
| GET | `/v1/students/me/dashboard` | Read the authenticated student's profile and latest topic scores. |
| GET | `/v1/students/me/exam-history` | Read every completed exam attempt and history summary. |

The frontend currently calls none of these routes. Before integration, define
question schema, accommodations, timing rules, scoring policy, authorization,
audit requirements, and error states.

## Dashboard rule

`GET /v1/students/me/dashboard` should provide the authenticated student's
name, grade, section, and at most one score per topic. For each topic, select
the **most recently completed** submitted attempt by `completedAt`, regardless
of whether that score is higher or lower than earlier attempts. For example, an
Algebra score of `4/5` followed by a later `2/5` must return `2/5`.

## Exam history rule

`GET /v1/students/me/exam-history` must return every completed attempt as a
separate record, ordered by `completedAt` descending. Do not collapse retakes
into a single exam record. Its summary contains the backend-calculated total
number of completed exams and average score; the frontend does not calculate
or invent either value.
