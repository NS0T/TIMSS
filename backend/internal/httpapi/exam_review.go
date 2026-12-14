package httpapi

import (
	"context"

	"github.com/jackc/pgx/v5/pgxpool"
)

// reviewQuestionsQuery builds the answer review for a list of submitted
// answers. questionIDs and optionIDs are parallel arrays; a NULL option id
// means the question was not answered, which is how the timeout endpoint
// stores unfinished attempts.
//
// The correct option is resolved from question_options.option_key, matching
// questions.metadata.correct_option_key. That is the same rule used for
// grading, so the review can never disagree with the recorded score.
const reviewQuestionsQuery = `
SELECT COALESCE(json_agg(json_build_object(
  'question_id', q.id,
  'prompt', q.prompt,
  'description', q.description,
  'explanation', COALESCE(q.metadata->>'explanation', q.description),
  'image_url', q.image_url,
  'question_type', q.question_type::text,
  'points', q.points,
  'options', COALESCE((
    SELECT json_agg(json_build_object(
      'id', o.id, 'text', o.option_text, 'image_url', o.image_url
    ) ORDER BY o.position)
    FROM question_options o WHERE o.question_id = q.id
  ), '[]'::json),
  'selected_option_id', submitted.option_id,
  'correct_option_id', (
    SELECT o.id FROM question_options o
    WHERE o.question_id = q.id
      AND o.option_key = q.metadata->>'correct_option_key'
    LIMIT 1
  ),
  'is_correct', COALESCE(o.option_key = q.metadata->>'correct_option_key', false),
  'earned', CASE WHEN o.option_key = q.metadata->>'correct_option_key' THEN q.points ELSE 0 END
) ORDER BY submitted.ord), '[]'::json)
FROM unnest($1::bigint[], $2::bigint[]) WITH ORDINALITY AS submitted(question_id, option_id, ord)
JOIN questions q ON q.id = submitted.question_id
LEFT JOIN question_options o
  ON o.id = submitted.option_id AND o.question_id = q.id`

func reviewQuestionsJSON(
	ctx context.Context,
	pool *pgxpool.Pool,
	questionIDs []int64,
	optionIDs []*int64,
) ([]byte, error) {
	var data []byte
	err := pool.QueryRow(ctx, reviewQuestionsQuery, questionIDs, optionIDs).Scan(&data)
	return data, err
}

func examTitle(ctx context.Context, pool *pgxpool.Pool, examID int64) (string, error) {
	var title string
	err := pool.QueryRow(ctx, `SELECT title FROM exams WHERE id = $1`, examID).Scan(&title)
	return title, err
}

// optionalOptionIDs converts a slice of option ids into the nullable array the
// review query expects.
func optionalOptionIDs(values []int64) []*int64 {
	result := make([]*int64, len(values))
	for index := range values {
		value := values[index]
		result[index] = &value
	}
	return result
}
