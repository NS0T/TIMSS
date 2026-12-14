# Future exam backend contract

> **Status (Phase 1):** a Go/PostgreSQL backend now lives in `backend/`. The
> original forward-looking sections below are kept for reference. The
> "Implemented API" section records the routes the Flutter app calls today.

The sections below describe the original forward-looking service contract and
remain useful for future schema/API decisions. They are not a source of seeded
questions, exam attempts, or results.

## Implemented API (Phase 1)

The student app uses `/api/...` routes. Authenticated routes require a student
JWT; guest routes are read-only and never write attempts or answers.

| Method | Endpoint | Purpose |
| --- | --- | --- |
| GET | `/api/guest/exams/{examKey}` | Read guest exam questions. |
| POST | `/api/guest/exams/{examKey}/submit` | Score a guest attempt in memory. |
| POST | `/api/guest/exams/{examKey}/timeout` | Score an unfinished guest attempt as 0. |
| GET | `/api/student/exams/{examKey}` | Read authenticated exam questions. |
| POST | `/api/student/exams/{examKey}/submit` | Store and score an authenticated attempt. |
| POST | `/api/student/exams/{examKey}/timeout` | Store an unfinished attempt as 0. |
| GET | `/api/student/attempts/{attemptID}/review` | Read the answer review for an owned submitted attempt. |
| GET | `/api/students/me/dashboard` | Read the authenticated student's dashboard. |
| GET | `/api/students/me/history` | Read every completed authenticated attempt. |

### Timing rules

- Topic exams have `duration_seconds = 600` (10 minutes).
- `Grade 8 Full Exam` has `duration_seconds = 1800` (30 minutes).
- The client turns the duration into an absolute deadline and persists it with
  the in-progress attempt. Time keeps running while the app is backgrounded or
  the student leaves the exam page.
- When the deadline passes, a fully answered attempt is submitted normally;
  otherwise the client records a timeout attempt with score 0.
- Hiding the countdown only hides the timer text. The deadline is still
  enforced.

### Answer review rules

- Review data is never included with exam questions. It becomes available only
  after submission.
- Authenticated reviews are fetched by attempt id and are restricted to the
  student who owns the attempt.
- Guest review data is returned inline in the guest submit/timeout response
  because guest attempts are not stored in PostgreSQL. The app keeps that
  payload in `guest_attempts_v1` on the device.
- Each review question includes the prompt, options, selected option, correct
  option, correctness, earned points, and an explanation. The explanation is
  `questions.metadata.explanation` when present, falling back to
  `questions.description` and then `null`.
- Correctness is resolved with the same rule used for grading: numeric
  `question_options.id` joined through `question_options.option_key =
  questions.metadata.correct_option_key`.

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
