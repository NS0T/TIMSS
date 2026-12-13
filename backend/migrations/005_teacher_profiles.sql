-- A teacher login needs both a users row (credentials) and a teachers row
-- (profile). This also repairs existing teacher users created before profiles
-- were enforced. It is safe when only the users table already exists.
CREATE TABLE IF NOT EXISTS teachers (
  id BIGSERIAL PRIMARY KEY,
  user_id BIGINT NOT NULL UNIQUE REFERENCES users(id) ON DELETE CASCADE,
  full_name TEXT NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

ALTER TABLE teachers
  ADD COLUMN IF NOT EXISTS phone TEXT NOT NULL DEFAULT '',
  ADD COLUMN IF NOT EXISTS photo_url TEXT;

INSERT INTO teachers (user_id, full_name)
SELECT u.id, split_part(u.email::text, '@', 1)
FROM users u
WHERE u.role = 'teacher'
  AND NOT EXISTS (SELECT 1 FROM teachers t WHERE t.user_id = u.id);
