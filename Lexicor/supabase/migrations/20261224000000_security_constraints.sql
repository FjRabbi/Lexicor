-- Ensure expected user progress columns exist before adding constraints
ALTER TABLE public.users
  ADD COLUMN IF NOT EXISTS daily_goal integer DEFAULT 20,
  ADD COLUMN IF NOT EXISTS streak_count integer DEFAULT 0,
  ADD COLUMN IF NOT EXISTS cards_reviewed_today integer DEFAULT 0,
  ADD COLUMN IF NOT EXISTS last_study_date timestamp with time zone DEFAULT NULL;

-- Database integrity and anti-abuse constraints (idempotent).
-- Prevents oversized text payloads, negative counters, or out-of-range SRS values
-- even if an authenticated user calls the REST API directly.

DO $$
BEGIN
  -- sentences constraints
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'sentences_original_len_chk') THEN
    ALTER TABLE public.sentences
      ADD CONSTRAINT sentences_original_len_chk CHECK (char_length(original_text) BETWEEN 1 AND 1000);
  END IF;

  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'sentences_translated_len_chk') THEN
    ALTER TABLE public.sentences
      ADD CONSTRAINT sentences_translated_len_chk CHECK (char_length(translated_text) BETWEEN 1 AND 1000);
  END IF;

  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'sentences_srs_bounds_chk') THEN
    ALTER TABLE public.sentences
      ADD CONSTRAINT sentences_srs_bounds_chk CHECK (
        coalesce(repetitions, 0) >= 0
        AND coalesce(interval_days, 0) >= 0
        AND coalesce(ease_factor, 2.5) BETWEEN 1.3 AND 5.0
      );
  END IF;

  -- language_islands constraints
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'islands_topic_len_chk') THEN
    ALTER TABLE public.language_islands
      ADD CONSTRAINT islands_topic_len_chk CHECK (char_length(topic) BETWEEN 1 AND 120);
  END IF;

  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'islands_lang_len_chk') THEN
    ALTER TABLE public.language_islands
      ADD CONSTRAINT islands_lang_len_chk CHECK (char_length(target_language) BETWEEN 2 AND 10);
  END IF;

  -- users constraints
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'users_goal_bounds_chk') THEN
    ALTER TABLE public.users
      ADD CONSTRAINT users_goal_bounds_chk CHECK (
        coalesce(daily_goal, 20) BETWEEN 1 AND 500
        AND coalesce(streak_count, 0) >= 0
        AND coalesce(cards_reviewed_today, 0) >= 0
      );
  END IF;
END $$;

-- Defense in depth: revoke any PUBLIC role table privileges
REVOKE ALL ON public.users FROM PUBLIC;
REVOKE ALL ON public.language_islands FROM PUBLIC;
REVOKE ALL ON public.sentences FROM PUBLIC;
REVOKE ALL ON public.srs_states FROM PUBLIC;
REVOKE ALL ON public.documents FROM PUBLIC;
