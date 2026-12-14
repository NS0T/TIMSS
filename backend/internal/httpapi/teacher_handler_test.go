package httpapi

import "testing"

func choiceInput(correct string, options ...string) createQuestionInput {
	input := createQuestionInput{
		QuestionType:     "single_choice",
		Prompt:           "Which organ pumps blood?",
		CorrectOptionKey: correct,
	}
	for _, text := range options {
		input.Options = append(input.Options, struct {
			ID   string `json:"id"`
			Text string `json:"text"`
		}{Text: text})
	}
	return input
}

func TestPrepareTeacherQuestion(t *testing.T) {
	t.Run("valid single choice keeps cleaned options and key", func(t *testing.T) {
		key, options, err := prepareTeacherQuestion(
			choiceInput("b", " Heart ", "", "Lungs"))
		if err != nil {
			t.Fatalf("unexpected error: %v", err)
		}
		if key != "B" {
			t.Fatalf("correct key = %q, want B", key)
		}
		if len(options) != 2 || options[0] != "Heart" || options[1] != "Lungs" {
			t.Fatalf("options = %v, want [Heart Lungs]", options)
		}
	})

	t.Run("missing or out-of-range correct key is rejected", func(t *testing.T) {
		for _, correct := range []string{"", "C", "1", "AB"} {
			if _, _, err := prepareTeacherQuestion(choiceInput(correct, "A", "B")); err == nil {
				t.Fatalf("correct key %q unexpectedly accepted", correct)
			}
		}
	})

	t.Run("choice question needs at least two options", func(t *testing.T) {
		if _, _, err := prepareTeacherQuestion(choiceInput("A", "Only")); err == nil {
			t.Fatal("single-option choice question unexpectedly accepted")
		}
	})

	t.Run("multiple choice stores no single correct key", func(t *testing.T) {
		input := choiceInput("A", "One", "Two")
		input.QuestionType = "multiple_choice"
		key, _, err := prepareTeacherQuestion(input)
		if err != nil {
			t.Fatalf("unexpected error: %v", err)
		}
		if key != "" {
			t.Fatalf("correct key = %q, want empty", key)
		}
	})

	t.Run("text question needs no options or key", func(t *testing.T) {
		input := choiceInput("A")
		input.QuestionType = "short_text"
		key, options, err := prepareTeacherQuestion(input)
		if err != nil {
			t.Fatalf("unexpected error: %v", err)
		}
		if key != "" || len(options) != 0 {
			t.Fatalf("got key %q options %v, want empty", key, options)
		}
	})

	t.Run("empty prompt or unknown type is rejected", func(t *testing.T) {
		input := choiceInput("A", "One", "Two")
		input.Prompt = " "
		if _, _, err := prepareTeacherQuestion(input); err == nil {
			t.Fatal("empty prompt unexpectedly accepted")
		}
		input.Prompt = "Q?"
		input.QuestionType = "unknown_type"
		if _, _, err := prepareTeacherQuestion(input); err == nil {
			t.Fatal("unknown type unexpectedly accepted")
		}
	})
}
