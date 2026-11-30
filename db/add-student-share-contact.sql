-- Apply to an existing database after db/schema.sql has been deployed.
BEGIN;

ALTER TABLE public.student
    ADD COLUMN IF NOT EXISTS share_contact BOOLEAN NOT NULL DEFAULT FALSE;

COMMIT;
