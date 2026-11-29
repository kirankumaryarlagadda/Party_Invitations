-- Party Invitations: per-kid sticker picks (what they love + a sticker style).
-- Additive only: creates one NEW table and never touches party_rsvps or its rows.
-- Requires party_rsvps.sql to have been run first (reuses public.is_party_admin()).
-- Run once in the Supabase SQL editor. Safe to re-run.

BEGIN;

CREATE TABLE IF NOT EXISTS party_sticker_picks (
  id          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  party_slug  TEXT NOT NULL CHECK (party_slug ~ '^[a-z0-9-]{1,60}$'),
  family      TEXT NOT NULL CHECK (char_length(trim(family)) BETWEEN 1 AND 80),
  kid_name    TEXT NOT NULL CHECK (char_length(trim(kid_name)) BETWEEN 1 AND 60),
  likes       TEXT CHECK (likes IS NULL OR char_length(likes) <= 200),
  style       TEXT NOT NULL CHECK (style ~ '^[a-z0-9-]{1,40}$'),
  created_at  TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS party_sticker_picks_slug_created_idx ON party_sticker_picks (party_slug, created_at DESC);

ALTER TABLE party_sticker_picks ENABLE ROW LEVEL SECURITY;

-- Guests (no login) can submit, but can never read anyone's picks.
DROP POLICY IF EXISTS "party_sticker_picks_insert_anyone" ON party_sticker_picks;
CREATE POLICY "party_sticker_picks_insert_anyone"
  ON party_sticker_picks FOR INSERT TO anon, authenticated
  WITH CHECK (true);

-- Only listed admins can read / clean up.
DROP POLICY IF EXISTS "party_sticker_picks_select_admin" ON party_sticker_picks;
CREATE POLICY "party_sticker_picks_select_admin"
  ON party_sticker_picks FOR SELECT TO authenticated
  USING (public.is_party_admin());

DROP POLICY IF EXISTS "party_sticker_picks_delete_admin" ON party_sticker_picks;
CREATE POLICY "party_sticker_picks_delete_admin"
  ON party_sticker_picks FOR DELETE TO authenticated
  USING (public.is_party_admin());

COMMIT;
