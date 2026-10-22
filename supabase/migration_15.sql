-- Migration 15: Backfill user emails from auth.users and create automatic sync trigger

-- 1. Ensure email column exists on tuk_hackathon_profiles
ALTER TABLE public.tuk_hackathon_profiles
ADD COLUMN IF NOT EXISTS email text,
ADD COLUMN IF NOT EXISTS phone text;

-- 2. Backfill email for all existing profiles directly from auth.users
UPDATE public.tuk_hackathon_profiles p
SET email = u.email
FROM auth.users u
WHERE p.id = u.id AND (p.email IS NULL OR p.email != u.email);

-- 3. Create or replace a trigger function to keep profiles.email in sync with auth.users
CREATE OR REPLACE FUNCTION public.handle_sync_user_email()
RETURNS trigger AS $$
BEGIN
  UPDATE public.tuk_hackathon_profiles
  SET email = NEW.email
  WHERE id = NEW.id;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- 4. Trigger on auth.users when a user is created or updated
DROP TRIGGER IF EXISTS on_auth_user_sync_email ON auth.users;
CREATE TRIGGER on_auth_user_sync_email
  AFTER INSERT OR UPDATE OF email ON auth.users
  FOR EACH ROW EXECUTE FUNCTION public.handle_sync_user_email();
