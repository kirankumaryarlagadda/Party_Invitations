-- Party Invitations: optional kid photos for sticker picks.
-- Additive only: adds one NULLABLE column to party_sticker_picks (existing rows keep NULL)
-- and a PRIVATE storage bucket. party_rsvps is not touched.
-- Requires party_rsvps.sql and party_sticker_picks.sql first. Run once in the SQL editor. Safe to re-run.

BEGIN;

ALTER TABLE party_sticker_picks
  ADD COLUMN IF NOT EXISTS photo_path TEXT
  CHECK (photo_path IS NULL OR photo_path ~ '^[a-z0-9-]{1,60}/[a-f0-9-]{36}\.(jpg|png|webp|heic|heif)$');

-- Private bucket: never public, images only, 10 MB max per file.
INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
VALUES ('party-photos', 'party-photos', false, 10485760,
        ARRAY['image/jpeg', 'image/png', 'image/webp', 'image/heic', 'image/heif'])
ON CONFLICT (id) DO UPDATE
  SET public = false,
      file_size_limit = EXCLUDED.file_size_limit,
      allowed_mime_types = EXCLUDED.allowed_mime_types;

-- Guests can upload new files (random names only) but can never list, read, overwrite or delete.
DROP POLICY IF EXISTS "party_photos_insert_anyone" ON storage.objects;
CREATE POLICY "party_photos_insert_anyone"
  ON storage.objects FOR INSERT TO anon, authenticated
  WITH CHECK (bucket_id = 'party-photos'
              AND name ~ '^[a-z0-9-]{1,60}/[a-f0-9-]{36}\.(jpg|png|webp|heic|heif)$');

-- Only listed admins can view / download / delete.
DROP POLICY IF EXISTS "party_photos_select_admin" ON storage.objects;
CREATE POLICY "party_photos_select_admin"
  ON storage.objects FOR SELECT TO authenticated
  USING (bucket_id = 'party-photos' AND public.is_party_admin());

DROP POLICY IF EXISTS "party_photos_delete_admin" ON storage.objects;
CREATE POLICY "party_photos_delete_admin"
  ON storage.objects FOR DELETE TO authenticated
  USING (bucket_id = 'party-photos' AND public.is_party_admin());

COMMIT;
