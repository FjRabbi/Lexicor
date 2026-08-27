-- Add SRS columns to the sentences table

ALTER TABLE public.sentences
ADD COLUMN repetitions integer DEFAULT 0,
ADD COLUMN interval_days integer DEFAULT 0,
ADD COLUMN ease_factor double precision DEFAULT 2.5,
ADD COLUMN next_review_date timestamp with time zone DEFAULT NULL;
