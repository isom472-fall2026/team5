-- One shared OSTA/coordinator account and one unplaced student for the demo.
-- Run after db/testing_accounts.sql. Safe to run again; rerunning resets Noura
-- to the unplaced state but leaves other student rows alone.
--
-- Keeps asma.coordinator.test@example.test, removes the old
-- asma.coordinator@example.test auth account and any duplicate Asma profile,
-- then creates Noura Sample with no placement and no applications.

CREATE EXTENSION IF NOT EXISTS pgcrypto WITH SCHEMA extensions;

DO $$
DECLARE
    v_keep_uid UUID;
    v_extra_uid UUID;
    v_keep_prof INT;
    v_cycle_id INT;
    v_student_uid UUID;
    v_student_id INT;
    v_civil_id VARCHAR(12);
    v_next_civil INT;
BEGIN
    ------------------------------------------------------------------
    -- 1. One OSTA account
    ------------------------------------------------------------------
    SELECT id INTO v_keep_uid
    FROM auth.users
    WHERE email = 'asma.coordinator.test@example.test';

    IF v_keep_uid IS NULL THEN
        RAISE EXCEPTION 'The OSTA account asma.coordinator.test@example.test is missing. Run db/testing_accounts.sql first.';
    END IF;

    SELECT professor_id INTO v_keep_prof
    FROM public.SupervisingProfessor
    WHERE user_id = v_keep_uid
    ORDER BY professor_id
    LIMIT 1;

    IF v_keep_prof IS NULL THEN
        SELECT professor_id INTO v_keep_prof
        FROM public.SupervisingProfessor
        WHERE email IN (
            'asma.coordinator.test@example.test',
            'asma.coordinator@example.test'
        )
        ORDER BY CASE
            WHEN email = 'asma.coordinator.test@example.test' THEN 0
            ELSE 1
        END, professor_id
        LIMIT 1;
    END IF;

    IF v_keep_prof IS NULL THEN
        INSERT INTO public.SupervisingProfessor (name, email, department, user_id)
        VALUES (
            'Dr. Asma Sample',
            'asma.coordinator.test@example.test',
            'Student Training',
            v_keep_uid
        )
        RETURNING professor_id INTO v_keep_prof;
    ELSE
        UPDATE public.SupervisingProfessor
        SET name = 'Dr. Asma Sample',
            email = 'asma.coordinator.test@example.test',
            department = 'Student Training',
            user_id = v_keep_uid
        WHERE professor_id = v_keep_prof;
    END IF;

    SELECT id INTO v_extra_uid
    FROM auth.users
    WHERE email = 'asma.coordinator@example.test'
      AND id <> v_keep_uid;

    -- Move every reference off duplicate Asma profiles before deleting them.
    UPDATE public.InternshipCycle
    SET professor_id = v_keep_prof
    WHERE professor_id IN (
        SELECT professor_id
        FROM public.SupervisingProfessor
        WHERE professor_id <> v_keep_prof
          AND (
              user_id = v_keep_uid
              OR user_id = v_extra_uid
              OR email IN (
                  'asma.coordinator.test@example.test',
                  'asma.coordinator@example.test'
              )
          )
    );

    UPDATE public.InternshipEvaluation
    SET professor_id = v_keep_prof
    WHERE professor_id IN (
        SELECT professor_id
        FROM public.SupervisingProfessor
        WHERE professor_id <> v_keep_prof
          AND (
              user_id = v_keep_uid
              OR user_id = v_extra_uid
              OR email IN (
                  'asma.coordinator.test@example.test',
                  'asma.coordinator@example.test'
              )
          )
    );

    UPDATE public.SupervisorNotification
    SET professor_id = v_keep_prof
    WHERE professor_id IN (
        SELECT professor_id
        FROM public.SupervisingProfessor
        WHERE professor_id <> v_keep_prof
          AND (
              user_id = v_keep_uid
              OR user_id = v_extra_uid
              OR email IN (
                  'asma.coordinator.test@example.test',
                  'asma.coordinator@example.test'
              )
          )
    );

    UPDATE public.InternshipIssueNotification
    SET professor_id = v_keep_prof
    WHERE professor_id IN (
        SELECT professor_id
        FROM public.SupervisingProfessor
        WHERE professor_id <> v_keep_prof
          AND (
              user_id = v_keep_uid
              OR user_id = v_extra_uid
              OR email IN (
                  'asma.coordinator.test@example.test',
                  'asma.coordinator@example.test'
              )
          )
    );

    DELETE FROM public.SupervisingProfessor
    WHERE professor_id <> v_keep_prof
      AND (
          user_id = v_keep_uid
          OR user_id = v_extra_uid
          OR email IN (
              'asma.coordinator.test@example.test',
              'asma.coordinator@example.test'
          )
      );

    IF v_extra_uid IS NOT NULL THEN
        IF EXISTS (SELECT 1 FROM public.Student WHERE user_id = v_extra_uid)
           OR EXISTS (SELECT 1 FROM public.EmploymentPlace WHERE user_id = v_extra_uid) THEN
            RAISE EXCEPTION 'The old OSTA account is linked to a student or training-site record. Reassign those records before deleting it.';
        END IF;

        DELETE FROM auth.identities WHERE user_id = v_extra_uid;
        DELETE FROM auth.users WHERE id = v_extra_uid;
    END IF;

    ------------------------------------------------------------------
    -- 2. New student with no placement
    ------------------------------------------------------------------
    SELECT id INTO v_student_uid
    FROM auth.users
    WHERE email = 'noura.sample.test@example.test';

    IF v_student_uid IS NULL THEN
        v_student_uid := extensions.gen_random_uuid();
        INSERT INTO auth.users (
            instance_id, id, aud, role, email, encrypted_password,
            email_confirmed_at, confirmation_token, recovery_token,
            email_change_token_current, email_change_token_new, email_change,
            phone_change_token, phone_change, reauthentication_token,
            email_change_confirm_status, raw_app_meta_data, raw_user_meta_data,
            created_at, updated_at, is_anonymous
        ) VALUES (
            '00000000-0000-0000-0000-000000000000',
            v_student_uid,
            'authenticated',
            'authenticated',
            'noura.sample.test@example.test',
            extensions.crypt('Student-6Q!mT9vR4xK2', extensions.gen_salt('bf')),
            NOW(),
            '', '', '', '', '', '', '', '', 0,
            '{"provider":"email","providers":["email"]}'::jsonb,
            '{"name":"Noura Sample"}'::jsonb,
            NOW(),
            NOW(),
            FALSE
        );
    ELSE
        UPDATE auth.users
        SET encrypted_password = extensions.crypt(
                'Student-6Q!mT9vR4xK2',
                extensions.gen_salt('bf')
            ),
            email_confirmed_at = COALESCE(email_confirmed_at, NOW()),
            confirmation_token = '',
            recovery_token = '',
            email_change_token_current = '',
            email_change_token_new = '',
            email_change = '',
            phone_change_token = '',
            phone_change = '',
            reauthentication_token = '',
            email_change_confirm_status = 0,
            raw_app_meta_data = '{"provider":"email","providers":["email"]}'::jsonb,
            raw_user_meta_data = '{"name":"Noura Sample"}'::jsonb,
            updated_at = NOW()
        WHERE id = v_student_uid;
    END IF;

    INSERT INTO auth.identities (
        id, user_id, identity_data, provider, provider_id,
        last_sign_in_at, created_at, updated_at
    )
    SELECT
        extensions.gen_random_uuid(),
        v_student_uid,
        jsonb_build_object(
            'sub', v_student_uid::text,
            'email', 'noura.sample.test@example.test',
            'email_verified', true,
            'phone_verified', false
        ),
        'email',
        v_student_uid::text,
        NOW(),
        NOW(),
        NOW()
    WHERE NOT EXISTS (
        SELECT 1 FROM auth.identities
        WHERE provider = 'email'
          AND provider_id = v_student_uid::text
    );

    -- The OSTA account must own a cycle to review and place this student.
    SELECT cycle_id INTO v_cycle_id
    FROM public.InternshipCycle
    WHERE professor_id = v_keep_prof
    ORDER BY CASE WHEN place_name = 'Sample Research Center' THEN 0 ELSE 1 END, cycle_id
    LIMIT 1;

    IF v_cycle_id IS NULL THEN
        RAISE EXCEPTION 'The OSTA account has no internship cycle. Run db/testing_accounts.sql first.';
    END IF;

    -- Supabase's signup trigger may have created the Student row already;
    -- update it instead of inserting a duplicate.
    -- Reuse Noura's row if this script has run before; otherwise choose a
    -- TESTSTU civil_id that is not already taken.
    SELECT student_id, civil_id
    INTO v_student_id, v_civil_id
    FROM public.Student
    WHERE user_id = v_student_uid
       OR student_email = 'noura.sample.test@example.test'
    ORDER BY CASE WHEN user_id = v_student_uid THEN 0 ELSE 1 END, student_id
    LIMIT 1;

    IF v_student_id IS NULL THEN
        SELECT COALESCE(MAX((substring(civil_id from 8))::INT), 0) + 1
        INTO v_next_civil
        FROM public.Student
        WHERE civil_id ~ '^TESTSTU[0-9]{5}$';

        v_civil_id := 'TESTSTU' || lpad(v_next_civil::text, 5, '0');

        INSERT INTO public.Student (
            name, age, gpa, major, student_email, phone_number, credits_passed,
            employment_preference, employment_place, student_department,
            internship_cycle_id, civil_id, skills, user_id
        ) VALUES (
            'Noura Sample',
            21,
            3.30,
            'Information Systems',
            'noura.sample.test@example.test',
            '+00000000104',
            95,
            NULL,
            NULL,
            'Information Systems',
            v_cycle_id,
            v_civil_id,
            'Excel, SQL, communication',
            v_student_uid
        )
        RETURNING student_id INTO v_student_id;
    ELSE
        UPDATE public.Student
        SET name = 'Noura Sample',
            age = 21,
            gpa = 3.30,
            major = 'Information Systems',
            student_email = 'noura.sample.test@example.test',
            phone_number = '+00000000104',
            credits_passed = 95,
            student_department = 'Information Systems',
            internship_cycle_id = v_cycle_id,
            skills = 'Excel, SQL, communication',
            user_id = v_student_uid
        WHERE student_id = v_student_id;
    END IF;

    DELETE FROM public.Student
    WHERE student_email = 'noura.sample.test@example.test'
      AND student_id <> v_student_id;

    -- Reset in two steps: the preference guard rejects clearing a preference
    -- while an old placement is still present.
    UPDATE public.Student
    SET employment_place = NULL
    WHERE student_id = v_student_id
      AND employment_place IS NOT NULL;

    UPDATE public.Student
    SET employment_preference = NULL
    WHERE student_id = v_student_id
      AND employment_preference IS NOT NULL;

    DELETE FROM public.InternshipApplication
    WHERE student_id = v_student_id;
END;
$$;
