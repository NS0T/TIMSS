package httpapi

import (
	"encoding/json"
	"testing"
)

// Option ids must be accepted whether the client sends them as a JSON
// number (current app) or as a JSON string (older app builds), so that
// a fully answered exam is scored instead of rejected outright.
func TestParseOptionID(t *testing.T) {
	for _, tc := range []struct {
		name string
		raw  string
		want int64
	}{
		{name: "json number", raw: `123`, want: 123},
		{name: "json string", raw: `"123"`, want: 123},
		{name: "string with spaces", raw: `" 42 "`, want: 42},
		{name: "json float", raw: `7.0`, want: 7},
	} {
		t.Run(tc.name, func(t *testing.T) {
			got, err := parseOptionID(json.RawMessage(tc.raw))
			if err != nil {
				t.Fatalf("parseOptionID(%s) returned error: %v", tc.raw, err)
			}
			if got != tc.want {
				t.Fatalf("parseOptionID(%s) = %d, want %d", tc.raw, got, tc.want)
			}
		})
	}

	for _, raw := range []string{`"abc"`, `true`, `null`, `{}`, `[1]`, ``} {
		if _, err := parseOptionID(json.RawMessage(raw)); err == nil {
			t.Fatalf("parseOptionID(%q) unexpectedly succeeded", raw)
		}
	}
}
