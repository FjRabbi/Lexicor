-- Enable Row-Level Security (RLS) on all public tables and restrict access to row owners.
-- Note: In Supabase Auth, email/password, Google OAuth, and anonymous guest users all have
-- the `authenticated` role and a valid `auth.uid()`.

-- 1. public.users
ALTER TABLE public.users ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Users can view own profile" ON public.users;
DROP POLICY IF EXISTS "Users can insert own profile" ON public.users;
DROP POLICY IF EXISTS "Users can update own profile" ON public.users;
DROP POLICY IF EXISTS "Users can delete own profile" ON public.users;

CREATE POLICY "Users can view own profile"
  ON public.users FOR SELECT
  TO authenticated
  USING (auth.uid() = id);

CREATE POLICY "Users can insert own profile"
  ON public.users FOR INSERT
  TO authenticated
  WITH CHECK (auth.uid() = id);

CREATE POLICY "Users can update own profile"
  ON public.users FOR UPDATE
  TO authenticated
  USING (auth.uid() = id)
  WITH CHECK (auth.uid() = id);

CREATE POLICY "Users can delete own profile"
  ON public.users FOR DELETE
  TO authenticated
  USING (auth.uid() = id);

-- 2. public.language_islands
ALTER TABLE public.language_islands ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Users can manage own language islands" ON public.language_islands;

CREATE POLICY "Users can manage own language islands"
  ON public.language_islands FOR ALL
  TO authenticated
  USING (auth.uid() = user_id)
  WITH CHECK (auth.uid() = user_id);

-- 3. public.sentences (ownership inherited through language_islands.user_id)
ALTER TABLE public.sentences ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Users can manage own sentences" ON public.sentences;

CREATE POLICY "Users can manage own sentences"
  ON public.sentences FOR ALL
  TO authenticated
  USING (
    EXISTS (
      SELECT 1
      FROM public.language_islands li
      WHERE li.id = sentences.island_id
        AND li.user_id = auth.uid()
    )
  )
  WITH CHECK (
    EXISTS (
      SELECT 1
      FROM public.language_islands li
      WHERE li.id = sentences.island_id
        AND li.user_id = auth.uid()
    )
  );

-- 4. public.srs_states
ALTER TABLE public.srs_states ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Users can manage own srs states" ON public.srs_states;

CREATE POLICY "Users can manage own srs states"
  ON public.srs_states FOR ALL
  TO authenticated
  USING (auth.uid() = user_id)
  WITH CHECK (auth.uid() = user_id);

-- 5. public.documents (ensure RLS stays enabled with explicit role)
ALTER TABLE public.documents ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Users can manage their own documents" ON public.documents;

CREATE POLICY "Users can manage their own documents"
  ON public.documents FOR ALL
  TO authenticated
  USING (auth.uid() = user_id)
  WITH CHECK (auth.uid() = user_id);

-- Explicitly revoke unauthenticated (anon) table access
REVOKE ALL ON public.users FROM anon;
REVOKE ALL ON public.language_islands FROM anon;
REVOKE ALL ON public.sentences FROM anon;
REVOKE ALL ON public.srs_states FROM anon;
REVOKE ALL ON public.documents FROM anon;
