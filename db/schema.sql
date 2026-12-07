-- =======================================================================================
-- 1. CLEANUP: DROP EVERYTHING FROM SCRATCH (Including new tables)
-- =======================================================================================
DROP TABLE IF EXISTS InternshipCertificate CASCADE;
DROP TABLE IF EXISTS InternshipIssueNotification CASCADE;
DROP TABLE IF EXISTS InternshipIssueReport CASCADE;
DROP TABLE IF EXISTS SupervisorNotification CASCADE;
DROP TABLE IF EXISTS WeeklyProgressReport CASCADE;
DROP TABLE IF EXISTS DailyInternshipLog CASCADE;
DROP TABLE IF EXISTS CompanyChannel CASCADE;
DROP TABLE IF EXISTS AcceptanceDocument CASCADE;
DROP TABLE IF EXISTS InternshipEvaluation CASCADE;
DROP TABLE IF EXISTS InternshipFeedback CASCADE;
DROP TABLE IF EXISTS PlaceEnrolledinSemester CASCADE;
DROP TABLE IF EXISTS Student CASCADE;
DROP TABLE IF EXISTS InternshipCycle CASCADE;
DROP TABLE IF EXISTS EmploymentPlace CASCADE;
DROP TABLE IF EXISTS SupervisingProfessor CASCADE;
DROP TYPE IF EXISTS semester_enum CASCADE;
DROP FUNCTION IF EXISTS public.handle_new_student CASCADE;
DROP FUNCTION IF EXISTS public.professor_owns_student_cycle(INT);
DROP FUNCTION IF EXISTS public.employer_owns_student(INT);
DROP FUNCTION IF EXISTS public.get_employer_attendance_roster();
DROP FUNCTION IF EXISTS public.get_accepted_students_for_employer();
DROP FUNCTION IF EXISTS public.get_coordinator_dashboard();

-- =======================================================================================
-- 2. CREATE CUSTOM TYPES
-- =======================================================================================
CREATE TYPE semester_enum AS ENUM ('Fall', 'Spring', 'Summer');

-- =======================================================================================
-- 3. CREATE CORE TABLES
-- =======================================================================================

CREATE TABLE SupervisingProfessor (
    professor_id SERIAL PRIMARY KEY,
    name VARCHAR(150),
    email VARCHAR(255),
    department VARCHAR(100),
    user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE
);

CREATE TABLE EmploymentPlace (
    place_id SERIAL PRIMARY KEY,
    place_name VARCHAR(150) NOT NULL UNIQUE, -- Made UNIQUE to allow foreign key references from other tables
    phone_number VARCHAR(30),
    coordination_office VARCHAR(150),
    available_departments VARCHAR(255),
    email VARCHAR(100),
    user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE,
    
    -- New columns from Issues #13, #20, #37, #48
    sector VARCHAR(50), 
    target_major VARCHAR(100),
    is_approved BOOLEAN DEFAULT FALSE,
    opportunity_description TEXT,
    requirements TEXT,
    required_documents TEXT,
    company_requirements TEXT,
    last_updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE InternshipCycle (
    cycle_id SERIAL PRIMARY KEY,
    professor_id INT NOT NULL,
    place_name VARCHAR(150) NOT NULL,
    semester semester_enum NOT NULL,
    year INT NOT NULL,
    CONSTRAINT fk_professor
        FOREIGN KEY(professor_id) REFERENCES SupervisingProfessor(professor_id) ON DELETE CASCADE,
    CONSTRAINT fk_cycle_place
        FOREIGN KEY(place_name) REFERENCES EmploymentPlace(place_name) ON DELETE CASCADE
);

CREATE TABLE PlaceEnrolledinSemester (
    Place_id INT NOT NULL,
    Cycle_id INT NOT NULL,
    PRIMARY KEY (Place_id, Cycle_id),
    CONSTRAINT fk_place
        FOREIGN KEY(Place_id) REFERENCES EmploymentPlace(place_id) ON DELETE CASCADE,
    CONSTRAINT fk_cycle
        FOREIGN KEY(Cycle_id) REFERENCES InternshipCycle(cycle_id) ON DELETE CASCADE
);

CREATE TABLE Student (
    student_id SERIAL PRIMARY KEY,
    name VARCHAR(150),
    age INT,
    GPA DECIMAL(3, 2),
    major VARCHAR(100),
    student_email VARCHAR(255),
    phone_number VARCHAR(30),
    share_contact BOOLEAN NOT NULL DEFAULT FALSE,
    credits_passed INT,
    completed_units INT GENERATED ALWAYS AS (credits_passed) STORED,
    learning_objective TEXT,
    objective_status VARCHAR(30),
    
    -- Updated column from Issue #33
    employment_preference VARCHAR(150), 
    
    employment_place VARCHAR(150),
    student_department VARCHAR(100),
    grade_set VARCHAR(100),
    Internship_cycle_id INT,
    CV BYTEA,
    user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE,
    
    -- New columns from Issue #23 (SKIPPED Issue #30 password_hash)
    civil_id VARCHAR(12) UNIQUE NOT NULL,
    profile_picture VARCHAR(255),
    cv_url VARCHAR(255),
    skills TEXT,

    CONSTRAINT student_learning_objective_length CHECK (
        learning_objective IS NULL
        OR length(btrim(learning_objective)) BETWEEN 1 AND 500
    ),
    CONSTRAINT student_objective_status_valid CHECK (
        objective_status IS NULL
        OR objective_status IN ('Pending', 'Approved', 'Revision Suggested')
    ),
    CONSTRAINT fk_internship_cycle
        FOREIGN KEY(Internship_cycle_id) REFERENCES InternshipCycle(cycle_id) ON DELETE SET NULL,
    CONSTRAINT fk_employment_preference
        FOREIGN KEY(employment_preference) REFERENCES EmploymentPlace(place_name) ON DELETE SET NULL
);

CREATE OR REPLACE FUNCTION public.validate_student_employment_preference()
RETURNS TRIGGER
LANGUAGE plpgsql
SET search_path = ''
AS $$
BEGIN
    IF auth.uid() = OLD.user_id
       AND NEW.employment_place IS DISTINCT FROM OLD.employment_place THEN
        RAISE EXCEPTION 'The final placement is managed by the coordinator.';
    END IF;

    IF NEW.employment_preference IS DISTINCT FROM OLD.employment_preference THEN
        IF OLD.employment_place IS NOT NULL THEN
            RAISE EXCEPTION 'The preferred site cannot be changed after a final placement is assigned.';
        END IF;

        IF NEW.employment_preference IS NOT NULL
           AND NOT EXISTS (
               SELECT 1
               FROM public.employmentplace ep
               WHERE ep.place_name = NEW.employment_preference
                 AND ep.is_approved IS TRUE
           ) THEN
            RAISE EXCEPTION 'The preferred site must be an approved internship site.';
        END IF;
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER validate_student_employment_preference
BEFORE UPDATE OF employment_preference, employment_place ON public.student
FOR EACH ROW
EXECUTE FUNCTION public.validate_student_employment_preference();

-- =======================================================================================
-- 4. CREATE NEW TABLES FROM ISSUES
-- =======================================================================================

-- Issue #54: Provide Feedback on Internship Experience
CREATE TABLE InternshipFeedback (
    feedback_id SERIAL PRIMARY KEY,
    student_id INT REFERENCES Student(student_id) ON DELETE CASCADE,
    rating INT,
    comments TEXT,
    submitted_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Issue #25: Evaluate Training Site
CREATE TABLE InternshipEvaluation (
    evaluation_id SERIAL PRIMARY KEY,
    student_id INT NOT NULL REFERENCES Student(student_id) ON DELETE CASCADE,
    place_name VARCHAR(150) NOT NULL REFERENCES EmploymentPlace(place_name) ON DELETE CASCADE,
    professor_id INT NOT NULL REFERENCES SupervisingProfessor(professor_id) ON DELETE CASCADE,
    site_rating INT NOT NULL CONSTRAINT internship_evaluation_site_rating_range CHECK (site_rating BETWEEN 1 AND 5),
    supervisor_rating INT NOT NULL CONSTRAINT internship_evaluation_supervisor_rating_range CHECK (supervisor_rating BETWEEN 1 AND 5),
    feedback_comments TEXT NOT NULL CONSTRAINT internship_evaluation_feedback_not_blank CHECK (length(btrim(feedback_comments)) > 0),
    submitted_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Issue #49: Attach Acceptance Documents to Channels
CREATE TABLE AcceptanceDocument (
    document_id SERIAL PRIMARY KEY,
    place_name VARCHAR(150) REFERENCES EmploymentPlace(place_name) ON DELETE CASCADE,
    document_name VARCHAR(255),
    file_path VARCHAR(255),
    uploaded_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Issue #39: Create Company-Specific Internship Channels
CREATE TABLE CompanyChannel (
    channel_id SERIAL PRIMARY KEY,
    channel_name VARCHAR(150),
    place_name VARCHAR(150) REFERENCES EmploymentPlace(place_name) ON DELETE CASCADE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Issue #34: Log Daily Internship Hours
CREATE TABLE DailyInternshipLog (
    log_id SERIAL PRIMARY KEY,
    student_id INT NOT NULL REFERENCES Student(student_id) ON DELETE CASCADE,
    work_date DATE NOT NULL,
    check_in_time TIME NOT NULL,
    check_out_time TIME NOT NULL,
    total_hours DECIMAL(5,2) GENERATED ALWAYS AS (
        round((EXTRACT(EPOCH FROM (check_out_time - check_in_time)) / 3600)::NUMERIC, 2)
    ) STORED,
    approval_status VARCHAR(20) DEFAULT 'Pending',
    supervisor_notes TEXT,
    CONSTRAINT daily_log_checkout_after_checkin CHECK (check_out_time > check_in_time),
    CONSTRAINT daily_log_half_hour_time_slots CHECK (
        EXTRACT(MINUTE FROM check_in_time) IN (0, 30)
        AND EXTRACT(SECOND FROM check_in_time) = 0
        AND EXTRACT(MINUTE FROM check_out_time) IN (0, 30)
        AND EXTRACT(SECOND FROM check_out_time) = 0
    )
);

-- Issue #26: Request Internship Certificate
CREATE TABLE InternshipCertificate (
    certificate_id SERIAL PRIMARY KEY,
    student_id INT REFERENCES Student(student_id) ON DELETE CASCADE,
    request_date DATE DEFAULT CURRENT_DATE,
    verification_status VARCHAR(30) DEFAULT 'Pending Approval',
    issue_date DATE,
    certificate_file_path VARCHAR(255)
);

CREATE TABLE WeeklyProgressReport (
    report_id SERIAL PRIMARY KEY,
    student_id INT NOT NULL REFERENCES Student(student_id) ON DELETE CASCADE,
    week_start DATE NOT NULL,
    weekly_hours NUMERIC(5,2) NOT NULL CHECK (weekly_hours >= 0 AND weekly_hours <= 168),
    progress_details TEXT NOT NULL CHECK (length(btrim(progress_details)) > 0),
    submitted_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    UNIQUE (student_id, week_start),
    CHECK (EXTRACT(ISODOW FROM week_start) = 1)
);

CREATE TABLE SupervisorNotification (
    notification_id SERIAL PRIMARY KEY,
    professor_id INT NOT NULL REFERENCES SupervisingProfessor(professor_id) ON DELETE CASCADE,
    report_id INT NOT NULL UNIQUE REFERENCES WeeklyProgressReport(report_id) ON DELETE CASCADE,
    message TEXT NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE InternshipIssueReport (
    issue_report_id SERIAL PRIMARY KEY,
    student_id INT NOT NULL REFERENCES Student(student_id) ON DELETE CASCADE,
    category VARCHAR(30) NOT NULL CHECK (
        category IN ('Workplace', 'Supervision', 'Workload', 'Safety', 'Other')
    ),
    description TEXT NOT NULL CHECK (length(btrim(description)) > 0),
    status VARCHAR(20) NOT NULL DEFAULT 'Submitted' CHECK (
        status IN ('Submitted', 'Under review', 'Resolved')
    ),
    submitted_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE InternshipIssueNotification (
    notification_id SERIAL PRIMARY KEY,
    professor_id INT NOT NULL REFERENCES SupervisingProfessor(professor_id) ON DELETE CASCADE,
    issue_report_id INT NOT NULL UNIQUE REFERENCES InternshipIssueReport(issue_report_id) ON DELETE CASCADE,
    message TEXT NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE OR REPLACE FUNCTION public.prevent_internship_issue_report_content_changes()
RETURNS TRIGGER
LANGUAGE plpgsql
SET search_path = ''
AS $$
BEGIN
    IF NEW.student_id IS DISTINCT FROM OLD.student_id
        OR NEW.category IS DISTINCT FROM OLD.category
        OR NEW.description IS DISTINCT FROM OLD.description
        OR NEW.submitted_at IS DISTINCT FROM OLD.submitted_at THEN
        RAISE EXCEPTION 'Only report status can be changed';
    END IF;
    RETURN NEW;
END;
$$;

CREATE TRIGGER internship_issue_report_status_only
BEFORE UPDATE ON InternshipIssueReport
FOR EACH ROW
EXECUTE FUNCTION public.prevent_internship_issue_report_content_changes();

CREATE OR REPLACE FUNCTION public.notify_supervisor_of_internship_issue()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
BEGIN
    INSERT INTO public.internshipissuenotification (professor_id, issue_report_id, message)
    SELECT
        ic.professor_id,
        NEW.issue_report_id,
        format(
            'A %s internship issue was reported by %s.',
            NEW.category,
            COALESCE(s.name, 'A student')
        )
    FROM public.student s
    JOIN public.internshipcycle ic ON ic.cycle_id = s.internship_cycle_id
    WHERE s.student_id = NEW.student_id;

    RETURN NEW;
END;
$$;

CREATE TRIGGER on_internship_issue_report_submitted
AFTER INSERT ON InternshipIssueReport
FOR EACH ROW
EXECUTE FUNCTION public.notify_supervisor_of_internship_issue();

-- =======================================================================================
-- 5. ENABLE ROW LEVEL SECURITY (RLS)
-- =======================================================================================
ALTER TABLE Student ENABLE ROW LEVEL SECURITY;
ALTER TABLE SupervisingProfessor ENABLE ROW LEVEL SECURITY;
ALTER TABLE EmploymentPlace ENABLE ROW LEVEL SECURITY;
ALTER TABLE InternshipCycle ENABLE ROW LEVEL SECURITY;
ALTER TABLE PlaceEnrolledinSemester ENABLE ROW LEVEL SECURITY;

-- Applying RLS to new tables to prevent locked-out queries
ALTER TABLE InternshipFeedback ENABLE ROW LEVEL SECURITY;
ALTER TABLE InternshipEvaluation ENABLE ROW LEVEL SECURITY;
ALTER TABLE AcceptanceDocument ENABLE ROW LEVEL SECURITY;
ALTER TABLE CompanyChannel ENABLE ROW LEVEL SECURITY;
ALTER TABLE DailyInternshipLog ENABLE ROW LEVEL SECURITY;
ALTER TABLE InternshipCertificate ENABLE ROW LEVEL SECURITY;
ALTER TABLE WeeklyProgressReport ENABLE ROW LEVEL SECURITY;
ALTER TABLE SupervisorNotification ENABLE ROW LEVEL SECURITY;
ALTER TABLE InternshipIssueReport ENABLE ROW LEVEL SECURITY;
ALTER TABLE InternshipIssueNotification ENABLE ROW LEVEL SECURITY;

CREATE OR REPLACE FUNCTION public.professor_owns_student_cycle(p_student_id INT)
RETURNS BOOLEAN
LANGUAGE SQL
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
    SELECT EXISTS (
        SELECT 1
        FROM public.student s
        JOIN public.internshipcycle ic ON ic.cycle_id = s.internship_cycle_id
        JOIN public.supervisingprofessor sp ON sp.professor_id = ic.professor_id
        WHERE s.student_id = p_student_id
          AND sp.user_id = auth.uid()
    );
$$;
REVOKE ALL ON FUNCTION public.professor_owns_student_cycle(INT) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.professor_owns_student_cycle(INT) TO authenticated;

CREATE OR REPLACE FUNCTION public.assign_student_placement(
    p_student_id INT,
    p_place_name VARCHAR
)
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
    updated_rows INTEGER;
BEGIN
    IF auth.uid() IS NULL THEN
        RAISE EXCEPTION 'Sign in as the supervising professor for this student.';
    END IF;
    IF p_student_id IS NULL OR p_student_id < 1 THEN
        RAISE EXCEPTION 'The student_id is invalid.';
    END IF;
    IF NOT public.professor_owns_student_cycle(p_student_id) THEN
        RAISE EXCEPTION 'This student is not in your internship cycles.';
    END IF;
    IF p_place_name IS NULL OR length(btrim(p_place_name)) = 0 THEN
        RAISE EXCEPTION 'Choose an internship site.';
    END IF;
    IF NOT EXISTS (
        SELECT 1
        FROM public.employmentplace ep
        WHERE ep.place_name = btrim(p_place_name)
          AND ep.is_approved IS TRUE
    ) THEN
        RAISE EXCEPTION 'The selected internship site is not approved.';
    END IF;

    UPDATE public.student s
    SET employment_place = btrim(p_place_name)
    WHERE s.student_id = p_student_id
      AND s.employment_place IS NULL
      AND public.professor_owns_student_cycle(s.student_id);

    GET DIAGNOSTICS updated_rows = ROW_COUNT;
    IF updated_rows = 0 THEN
        RAISE EXCEPTION 'The student already has a placement or is no longer in your internship cycles.';
    END IF;
END;
$$;
REVOKE ALL ON FUNCTION public.assign_student_placement(INT, VARCHAR) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.assign_student_placement(INT, VARCHAR) TO authenticated;

CREATE OR REPLACE FUNCTION public.reject_student_site_preference(p_student_id INT)
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
    updated_rows INTEGER;
BEGIN
    IF auth.uid() IS NULL THEN
        RAISE EXCEPTION 'Sign in as the supervising professor for this student.';
    END IF;
    IF p_student_id IS NULL OR p_student_id < 1 THEN
        RAISE EXCEPTION 'The student_id is invalid.';
    END IF;
    IF NOT public.professor_owns_student_cycle(p_student_id) THEN
        RAISE EXCEPTION 'This student is not in your internship cycles.';
    END IF;

    UPDATE public.student s
    SET employment_preference = NULL
    WHERE s.student_id = p_student_id
      AND s.employment_place IS NULL
      AND s.employment_preference IS NOT NULL
      AND public.professor_owns_student_cycle(s.student_id);

    GET DIAGNOSTICS updated_rows = ROW_COUNT;
    IF updated_rows = 0 THEN
        RAISE EXCEPTION 'The student has a final placement or no preference to reject.';
    END IF;
END;
$$;
REVOKE ALL ON FUNCTION public.reject_student_site_preference(INT) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.reject_student_site_preference(INT) TO authenticated;

CREATE OR REPLACE FUNCTION public.employer_owns_student(p_student_id INT)
RETURNS BOOLEAN
LANGUAGE SQL
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
    SELECT EXISTS (
        SELECT 1
        FROM public.student s
        JOIN public.employmentplace ep ON ep.user_id = auth.uid()
        LEFT JOIN public.internshipcycle ic ON ic.cycle_id = s.internship_cycle_id
        WHERE s.student_id = p_student_id
          AND (s.employment_place = ep.place_name OR ic.place_name = ep.place_name)
    );
$$;
REVOKE ALL ON FUNCTION public.employer_owns_student(INT) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.employer_owns_student(INT) TO authenticated;

CREATE OR REPLACE FUNCTION public.get_employer_attendance_roster()
RETURNS TABLE(student_id INT, name VARCHAR)
LANGUAGE SQL
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
    SELECT DISTINCT s.student_id, s.name
    FROM public.student s
    JOIN public.employmentplace ep ON ep.user_id = auth.uid()
    LEFT JOIN public.internshipcycle ic ON ic.cycle_id = s.internship_cycle_id
    WHERE s.employment_place = ep.place_name OR ic.place_name = ep.place_name
    ORDER BY s.student_id;
$$;
REVOKE ALL ON FUNCTION public.get_employer_attendance_roster() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_employer_attendance_roster() TO authenticated;

-- Story #238: training sites see students whose applications to their site were approved.
-- Contact details are withheld inside the function so a site cannot read them when
-- Student.share_contact is false, even if it queries the database directly.
CREATE OR REPLACE FUNCTION public.get_accepted_students_for_employer()
RETURNS TABLE (
    student_id INT,
    name VARCHAR,
    major VARCHAR,
    student_email VARCHAR,
    phone_number VARCHAR,
    share_contact BOOLEAN
)
LANGUAGE SQL
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
    SELECT DISTINCT
        s.student_id,
        s.name,
        s.major,
        CASE WHEN s.share_contact THEN s.student_email END,
        CASE WHEN s.share_contact THEN s.phone_number END,
        s.share_contact
    FROM public.internshipapplication ia
    JOIN public.student s ON s.student_id = ia.student_id
    JOIN public.employmentplace ep ON ep.place_name = ia.place_name
    WHERE ia.status = 'Approved'
      AND ep.user_id = auth.uid()
    ORDER BY s.name NULLS LAST, s.student_id;
$$;
REVOKE ALL ON FUNCTION public.get_accepted_students_for_employer() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_accepted_students_for_employer() TO authenticated;

CREATE OR REPLACE FUNCTION public.notify_supervisor_of_weekly_report()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
BEGIN
    INSERT INTO public.supervisornotification (professor_id, report_id, message)
    SELECT
        ic.professor_id,
        NEW.report_id,
        format(
            'A weekly progress report for the week of %s was submitted by %s (%s hours).',
            NEW.week_start,
            COALESCE(s.name, 'A student'),
            NEW.weekly_hours
        )
    FROM public.student s
    JOIN public.internshipcycle ic ON ic.cycle_id = s.internship_cycle_id
    WHERE s.student_id = NEW.student_id;

    RETURN NEW;
END;
$$;

CREATE TRIGGER on_weekly_progress_report_submitted
AFTER INSERT ON WeeklyProgressReport
FOR EACH ROW
EXECUTE FUNCTION public.notify_supervisor_of_weekly_report();

-- =======================================================================================
-- 6. CREATE RLS POLICIES
-- ================================================================

-- ---------------------------------------------------------------------------------------
-- 1. AcceptanceDocument (Managed by the associated Employment Place)
-- ---------------------------------------------------------------------------------------

-- Students and professors can read documents for their assigned employment place.
CREATE POLICY "Concerned users can view acceptance documents"
ON AcceptanceDocument FOR SELECT TO authenticated
USING (
    EXISTS (
        SELECT 1 FROM EmploymentPlace ep
        WHERE ep.place_name = AcceptanceDocument.place_name
          AND ep.user_id = auth.uid()
    )
    OR EXISTS (
        SELECT 1 FROM Student s
        WHERE s.user_id = auth.uid()
          AND s.employment_place = AcceptanceDocument.place_name
    )
    OR EXISTS (
        SELECT 1
        FROM InternshipCycle ic
        JOIN SupervisingProfessor sp ON sp.professor_id = ic.professor_id
        WHERE ic.place_name = AcceptanceDocument.place_name
          AND sp.user_id = auth.uid()
    )
);

-- Employment places can upload acceptance documents for their own company
CREATE POLICY "Employment places can upload their acceptance documents" 
ON AcceptanceDocument FOR INSERT TO authenticated
WITH CHECK (
    EXISTS (
        SELECT 1 FROM EmploymentPlace ep
        WHERE ep.place_name = AcceptanceDocument.place_name
          AND ep.user_id = auth.uid()
    )
    OR EXISTS (
        SELECT 1
        FROM InternshipCycle ic
        JOIN SupervisingProfessor sp ON sp.professor_id = ic.professor_id
        WHERE ic.place_name = AcceptanceDocument.place_name
          AND sp.user_id = auth.uid()
    )
);

-- Employment places and supervising professors can update their own documents.
CREATE POLICY "Employment places can update their acceptance documents" 
ON AcceptanceDocument FOR UPDATE TO authenticated
USING (
    EXISTS (
        SELECT 1 FROM EmploymentPlace ep
        WHERE ep.place_name = AcceptanceDocument.place_name
          AND ep.user_id = auth.uid()
    )
    OR EXISTS (
        SELECT 1
        FROM InternshipCycle ic
        JOIN SupervisingProfessor sp ON sp.professor_id = ic.professor_id
        WHERE ic.place_name = AcceptanceDocument.place_name
          AND sp.user_id = auth.uid()
    )
)
WITH CHECK (
    EXISTS (
        SELECT 1 FROM EmploymentPlace ep
        WHERE ep.place_name = AcceptanceDocument.place_name
          AND ep.user_id = auth.uid()
    )
    OR EXISTS (
        SELECT 1
        FROM InternshipCycle ic
        JOIN SupervisingProfessor sp ON sp.professor_id = ic.professor_id
        WHERE ic.place_name = AcceptanceDocument.place_name
          AND sp.user_id = auth.uid()
    )
);

-- Employment places and supervising professors can delete their own documents.
CREATE POLICY "Employment places can delete their acceptance documents" 
ON AcceptanceDocument FOR DELETE TO authenticated
USING (
    EXISTS (
        SELECT 1 FROM EmploymentPlace ep
        WHERE ep.place_name = AcceptanceDocument.place_name
          AND ep.user_id = auth.uid()
    )
    OR EXISTS (
        SELECT 1
        FROM InternshipCycle ic
        JOIN SupervisingProfessor sp ON sp.professor_id = ic.professor_id
        WHERE ic.place_name = AcceptanceDocument.place_name
          AND sp.user_id = auth.uid()
    )
);


-- ---------------------------------------------------------------------------------------
-- 2. CompanyChannel (Managed by the associated Employment Place)
-- ---------------------------------------------------------------------------------------

CREATE POLICY "Concerned users can view company channels"
ON CompanyChannel FOR SELECT TO authenticated
USING (
    EXISTS (
        SELECT 1 FROM Student s
        WHERE s.user_id = auth.uid()
          AND s.employment_place = CompanyChannel.place_name
    )
    OR EXISTS (
        SELECT 1 FROM EmploymentPlace ep
        WHERE ep.place_name = CompanyChannel.place_name
          AND ep.user_id = auth.uid()
    )
    OR EXISTS (
        SELECT 1
        FROM InternshipCycle ic
        JOIN SupervisingProfessor sp ON sp.professor_id = ic.professor_id
        WHERE ic.place_name = CompanyChannel.place_name
          AND sp.user_id = auth.uid()
    )
);

-- Employment places and supervising professors can create channels for their place.
CREATE POLICY "Employment places can create channels" 
ON CompanyChannel FOR INSERT TO authenticated
WITH CHECK (
    EXISTS (
        SELECT 1 FROM EmploymentPlace ep
        WHERE ep.place_name = CompanyChannel.place_name
          AND ep.user_id = auth.uid()
    )
    OR EXISTS (
        SELECT 1
        FROM InternshipCycle ic
        JOIN SupervisingProfessor sp ON sp.professor_id = ic.professor_id
        WHERE ic.place_name = CompanyChannel.place_name
          AND sp.user_id = auth.uid()
    )
);

-- Employment places and supervising professors can update their channels.
CREATE POLICY "Employment places can update their channels" 
ON CompanyChannel FOR UPDATE TO authenticated
USING (
    EXISTS (
        SELECT 1 FROM EmploymentPlace ep
        WHERE ep.place_name = CompanyChannel.place_name
          AND ep.user_id = auth.uid()
    )
    OR EXISTS (
        SELECT 1
        FROM InternshipCycle ic
        JOIN SupervisingProfessor sp ON sp.professor_id = ic.professor_id
        WHERE ic.place_name = CompanyChannel.place_name
          AND sp.user_id = auth.uid()
    )
)
WITH CHECK (
    EXISTS (
        SELECT 1 FROM EmploymentPlace ep
        WHERE ep.place_name = CompanyChannel.place_name
          AND ep.user_id = auth.uid()
    )
    OR EXISTS (
        SELECT 1
        FROM InternshipCycle ic
        JOIN SupervisingProfessor sp ON sp.professor_id = ic.professor_id
        WHERE ic.place_name = CompanyChannel.place_name
          AND sp.user_id = auth.uid()
    )
);

-- Employment places and supervising professors can delete their channels.
CREATE POLICY "Employment places can delete their channels" 
ON CompanyChannel FOR DELETE TO authenticated
USING (
    EXISTS (
        SELECT 1 FROM EmploymentPlace ep
        WHERE ep.place_name = CompanyChannel.place_name
          AND ep.user_id = auth.uid()
    )
    OR EXISTS (
        SELECT 1
        FROM InternshipCycle ic
        JOIN SupervisingProfessor sp ON sp.professor_id = ic.professor_id
        WHERE ic.place_name = CompanyChannel.place_name
          AND sp.user_id = auth.uid()
    )
);


-- ---------------------------------------------------------------------------------------
-- 3. InternshipCertificate (Requested by Student, Approved/Updated by Professor)
-- ---------------------------------------------------------------------------------------

-- Students can submit certificate requests only for themselves with pending status
CREATE POLICY "Students can request their own certificate" 
ON InternshipCertificate FOR INSERT TO authenticated
WITH CHECK (
    verification_status = 'Pending Approval'
    AND EXISTS (
        SELECT 1 FROM Student s
        WHERE s.student_id = InternshipCertificate.student_id
          AND s.user_id = auth.uid()
    )
);

-- Students can withdraw/cancel their own pending certificate request
CREATE POLICY "Students can cancel their pending certificate request" 
ON InternshipCertificate FOR DELETE TO authenticated
USING (
    verification_status = 'Pending Approval'
    AND EXISTS (
        SELECT 1 FROM Student s
        WHERE s.student_id = InternshipCertificate.student_id
          AND s.user_id = auth.uid()
    )
);

-- Supervising professors can update certificate status, file path, and issue date
CREATE POLICY "Professors can review and issue certificates" 
ON InternshipCertificate FOR UPDATE TO authenticated
USING (public.professor_owns_student_cycle(InternshipCertificate.student_id))
WITH CHECK (public.professor_owns_student_cycle(InternshipCertificate.student_id));

CREATE POLICY "Students and their professors can view weekly progress reports"
ON WeeklyProgressReport FOR SELECT TO authenticated
USING (
    EXISTS (
        SELECT 1 FROM Student s
        WHERE s.student_id = WeeklyProgressReport.student_id
          AND s.user_id = auth.uid()
    )
    OR public.professor_owns_student_cycle(WeeklyProgressReport.student_id)
);

CREATE POLICY "Students can submit their own weekly progress report before the deadline"
ON WeeklyProgressReport FOR INSERT TO authenticated
WITH CHECK (
    week_start = date_trunc('week', timezone('Asia/Kuwait', now()))::date
    AND timezone('Asia/Kuwait', now()) < week_start + 5
    AND EXISTS (
        SELECT 1
        FROM Student s
        JOIN InternshipCycle ic ON ic.cycle_id = s.internship_cycle_id
        WHERE s.student_id = WeeklyProgressReport.student_id
          AND s.user_id = auth.uid()
    )
);

CREATE POLICY "Supervising professors can view their weekly report notifications"
ON SupervisorNotification FOR SELECT TO authenticated
USING (
    EXISTS (
        SELECT 1 FROM SupervisingProfessor sp
        WHERE sp.professor_id = SupervisorNotification.professor_id
          AND sp.user_id = auth.uid()
    )
);

CREATE POLICY "Students and their professors can view internship issue reports"
ON InternshipIssueReport FOR SELECT TO authenticated
USING (
    EXISTS (
        SELECT 1 FROM Student s
        WHERE s.student_id = InternshipIssueReport.student_id
          AND s.user_id = auth.uid()
    )
    OR public.professor_owns_student_cycle(InternshipIssueReport.student_id)
);

CREATE POLICY "Students can submit internship issues for themselves"
ON InternshipIssueReport FOR INSERT TO authenticated
WITH CHECK (
    status = 'Submitted'
    AND EXISTS (
        SELECT 1
        FROM Student s
        JOIN InternshipCycle ic ON ic.cycle_id = s.internship_cycle_id
        WHERE s.student_id = InternshipIssueReport.student_id
          AND s.user_id = auth.uid()
    )
);

CREATE POLICY "Supervising professors can update issue status for their students"
ON InternshipIssueReport FOR UPDATE TO authenticated
USING (public.professor_owns_student_cycle(InternshipIssueReport.student_id))
WITH CHECK (public.professor_owns_student_cycle(InternshipIssueReport.student_id));

REVOKE UPDATE ON TABLE public.InternshipIssueReport FROM authenticated;
GRANT UPDATE (status) ON TABLE public.InternshipIssueReport TO authenticated;

CREATE POLICY "Assigned professors can read internship issue notifications"
ON InternshipIssueNotification FOR SELECT TO authenticated
USING (
    EXISTS (
        SELECT 1 FROM SupervisingProfessor sp
        WHERE sp.professor_id = InternshipIssueNotification.professor_id
          AND sp.user_id = auth.uid()
    )
);

CREATE POLICY "Students and their professors can view student profiles"
ON Student FOR SELECT TO authenticated
USING (
    auth.uid() = user_id
    OR public.professor_owns_student_cycle(Student.student_id)
);
CREATE POLICY "Students can update own profile" ON Student FOR UPDATE TO authenticated USING (auth.uid() = user_id);

CREATE POLICY "Authenticated users can view professors" ON SupervisingProfessor FOR SELECT TO authenticated USING (true);
CREATE POLICY "Professors can update own profile" ON SupervisingProfessor FOR UPDATE TO authenticated USING (auth.uid() = user_id);

CREATE POLICY "Users can view approved or assigned employment places"
ON EmploymentPlace FOR SELECT TO authenticated
USING (
    is_approved = true
    OR user_id = auth.uid()
    OR EXISTS (
        SELECT 1 FROM Student s
        WHERE s.user_id = auth.uid()
          AND s.employment_place = EmploymentPlace.place_name
    )
    OR EXISTS (
        SELECT 1
        FROM InternshipCycle ic
        JOIN SupervisingProfessor sp ON sp.professor_id = ic.professor_id
        WHERE ic.place_name = EmploymentPlace.place_name
          AND sp.user_id = auth.uid()
    )
);
CREATE POLICY "Employment places and assigned professors can update place information"
ON EmploymentPlace FOR UPDATE TO authenticated
USING (
    user_id = auth.uid()
    OR EXISTS (
        SELECT 1
        FROM InternshipCycle ic
        JOIN SupervisingProfessor sp ON sp.professor_id = ic.professor_id
        WHERE ic.place_name = EmploymentPlace.place_name
          AND sp.user_id = auth.uid()
    )
)
WITH CHECK (
    user_id = auth.uid()
    OR EXISTS (
        SELECT 1
        FROM InternshipCycle ic
        JOIN SupervisingProfessor sp ON sp.professor_id = ic.professor_id
        WHERE ic.place_name = EmploymentPlace.place_name
          AND sp.user_id = auth.uid()
    )
);

CREATE POLICY "Authenticated users can view internship cycles" ON InternshipCycle FOR SELECT TO authenticated USING (true);
CREATE POLICY "Professors can manage their own internship cycles" ON InternshipCycle FOR ALL TO authenticated USING (professor_id IN (SELECT professor_id FROM SupervisingProfessor WHERE user_id = auth.uid()));
CREATE POLICY "Authenticated users can view place enrollments" ON PlaceEnrolledinSemester FOR SELECT TO authenticated USING (true);
CREATE POLICY "Professors manage enrollments for their cycles" ON PlaceEnrolledinSemester FOR ALL TO authenticated
USING (
    EXISTS (
        SELECT 1
        FROM InternshipCycle ic
        JOIN SupervisingProfessor sp ON sp.professor_id = ic.professor_id
        WHERE ic.cycle_id = PlaceEnrolledinSemester.Cycle_id
          AND sp.user_id = auth.uid()
    )
)
WITH CHECK (
    EXISTS (
        SELECT 1
        FROM InternshipCycle ic
        JOIN SupervisingProfessor sp ON sp.professor_id = ic.professor_id
        WHERE ic.cycle_id = PlaceEnrolledinSemester.Cycle_id
          AND sp.user_id = auth.uid()
    )
);

CREATE POLICY "Students and their professors can view feedback"
ON InternshipFeedback FOR SELECT TO authenticated
USING (
    EXISTS (
        SELECT 1 FROM Student s
        WHERE s.student_id = InternshipFeedback.student_id
          AND s.user_id = auth.uid()
    )
    OR public.professor_owns_student_cycle(InternshipFeedback.student_id)
);

CREATE POLICY "Students and their professors can view evaluations"
ON InternshipEvaluation FOR SELECT TO authenticated
USING (
    EXISTS (
        SELECT 1 FROM Student s
        WHERE s.student_id = InternshipEvaluation.student_id
          AND s.user_id = auth.uid()
    )
    OR public.professor_owns_student_cycle(InternshipEvaluation.student_id)
);

CREATE POLICY "Students and their professors can view daily logs"
ON DailyInternshipLog FOR SELECT TO authenticated
USING (
    EXISTS (
        SELECT 1 FROM Student s
        WHERE s.student_id = DailyInternshipLog.student_id
          AND s.user_id = auth.uid()
    )
    OR public.professor_owns_student_cycle(DailyInternshipLog.student_id)
    OR public.employer_owns_student(DailyInternshipLog.student_id)
);

CREATE POLICY "Workplace supervisors record attendance for their interns"
ON DailyInternshipLog FOR INSERT TO authenticated
WITH CHECK (
    approval_status = 'Approved'
    AND public.employer_owns_student(DailyInternshipLog.student_id)
);

CREATE POLICY "Students and their professors can view certificate requests"
ON InternshipCertificate FOR SELECT TO authenticated
USING (
    EXISTS (
        SELECT 1 FROM Student s
        WHERE s.student_id = InternshipCertificate.student_id
          AND s.user_id = auth.uid()
    )
    OR public.professor_owns_student_cycle(InternshipCertificate.student_id)
);

CREATE POLICY "Students submit their own feedback" ON InternshipFeedback FOR INSERT TO authenticated
WITH CHECK (
    EXISTS (
        SELECT 1 FROM Student s
        WHERE s.student_id = InternshipFeedback.student_id
          AND s.user_id = auth.uid()
    )
);
CREATE POLICY "Students update their own feedback" ON InternshipFeedback FOR UPDATE TO authenticated
USING (
    EXISTS (
        SELECT 1 FROM Student s
        WHERE s.student_id = InternshipFeedback.student_id
          AND s.user_id = auth.uid()
    )
)
WITH CHECK (
    EXISTS (
        SELECT 1 FROM Student s
        WHERE s.student_id = InternshipFeedback.student_id
          AND s.user_id = auth.uid()
    )
);

CREATE POLICY "Students submit evaluations for their assigned cycle" ON InternshipEvaluation FOR INSERT TO authenticated
WITH CHECK (
    EXISTS (
        SELECT 1
        FROM Student s
        JOIN InternshipCycle ic ON ic.cycle_id = s.internship_cycle_id
        WHERE s.student_id = InternshipEvaluation.student_id
          AND s.user_id = auth.uid()
          AND ic.place_name = InternshipEvaluation.place_name
          AND ic.professor_id = InternshipEvaluation.professor_id
    )
);
CREATE POLICY "Students update evaluations for their assigned cycle" ON InternshipEvaluation FOR UPDATE TO authenticated
USING (
    EXISTS (
        SELECT 1
        FROM Student s
        JOIN InternshipCycle ic ON ic.cycle_id = s.internship_cycle_id
        WHERE s.student_id = InternshipEvaluation.student_id
          AND s.user_id = auth.uid()
          AND ic.place_name = InternshipEvaluation.place_name
          AND ic.professor_id = InternshipEvaluation.professor_id
    )
)
WITH CHECK (
    EXISTS (
        SELECT 1
        FROM Student s
        JOIN InternshipCycle ic ON ic.cycle_id = s.internship_cycle_id
        WHERE s.student_id = InternshipEvaluation.student_id
          AND s.user_id = auth.uid()
          AND ic.place_name = InternshipEvaluation.place_name
          AND ic.professor_id = InternshipEvaluation.professor_id
    )
);

CREATE POLICY "Students submit their own daily logs" ON DailyInternshipLog FOR INSERT TO authenticated
WITH CHECK (
    approval_status = 'Pending'
    AND
    EXISTS (
        SELECT 1 FROM Student s
        WHERE s.student_id = DailyInternshipLog.student_id
          AND s.user_id = auth.uid()
    )
);
CREATE POLICY "Students update their own pending logs" ON DailyInternshipLog FOR UPDATE TO authenticated
USING (
    approval_status = 'Pending'
    AND EXISTS (
        SELECT 1 FROM Student s
        WHERE s.student_id = DailyInternshipLog.student_id
          AND s.user_id = auth.uid()
    )
)
WITH CHECK (
    approval_status = 'Pending'
    AND EXISTS (
        SELECT 1 FROM Student s
        WHERE s.student_id = DailyInternshipLog.student_id
          AND s.user_id = auth.uid()
    )
);
CREATE POLICY "Professors review logs for their students" ON DailyInternshipLog FOR UPDATE TO authenticated
USING (public.professor_owns_student_cycle(DailyInternshipLog.student_id))
WITH CHECK (public.professor_owns_student_cycle(DailyInternshipLog.student_id));

INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
VALUES (
    'student-documents',
    'student-documents',
    FALSE,
    5242880,
    ARRAY['application/pdf', 'image/jpeg', 'image/png']::TEXT[]
)
ON CONFLICT (id) DO UPDATE
SET name = EXCLUDED.name,
    public = EXCLUDED.public,
    file_size_limit = EXCLUDED.file_size_limit,
    allowed_mime_types = EXCLUDED.allowed_mime_types;

DROP POLICY IF EXISTS "Students upload documents for approved companies" ON storage.objects;
CREATE POLICY "Students upload documents for approved companies"
ON storage.objects FOR INSERT TO authenticated
WITH CHECK (
    bucket_id = 'student-documents'
    AND array_length(storage.foldername(name), 1) = 2
    AND (storage.foldername(name))[1] = auth.uid()::TEXT
    AND EXISTS (
        SELECT 1
        FROM public.student s
        WHERE s.user_id = auth.uid()
          AND s.credits_passed >= 90
    )
    AND EXISTS (
        SELECT 1
        FROM public.employmentplace ep
        WHERE ep.place_id::TEXT = (storage.foldername(name))[2]
          AND ep.is_approved = TRUE
    )
);

DROP POLICY IF EXISTS "Students view their own documents" ON storage.objects;
CREATE POLICY "Students view their own documents"
ON storage.objects FOR SELECT TO authenticated
USING (
    bucket_id = 'student-documents'
    AND array_length(storage.foldername(name), 1) = 2
    AND (storage.foldername(name))[1] = auth.uid()::TEXT
);

DROP POLICY IF EXISTS "Companies view submitted student documents" ON storage.objects;
CREATE POLICY "Companies view submitted student documents"
ON storage.objects FOR SELECT TO authenticated
USING (
    bucket_id = 'student-documents'
    AND array_length(storage.foldername(name), 1) = 2
    AND EXISTS (
        SELECT 1
        FROM public.employmentplace ep
        WHERE ep.place_id::TEXT = (storage.foldername(name))[2]
          AND ep.user_id = auth.uid()
    )
);

DROP POLICY IF EXISTS "Students update their own documents" ON storage.objects;
CREATE POLICY "Students update their own documents"
ON storage.objects FOR UPDATE TO authenticated
USING (
    bucket_id = 'student-documents'
    AND array_length(storage.foldername(name), 1) = 2
    AND (storage.foldername(name))[1] = auth.uid()::TEXT
)
WITH CHECK (
    bucket_id = 'student-documents'
    AND array_length(storage.foldername(name), 1) = 2
    AND (storage.foldername(name))[1] = auth.uid()::TEXT
    AND EXISTS (
        SELECT 1
        FROM public.student s
        WHERE s.user_id = auth.uid()
          AND s.credits_passed >= 90
    )
    AND EXISTS (
        SELECT 1
        FROM public.employmentplace ep
        WHERE ep.place_id::TEXT = (storage.foldername(name))[2]
          AND ep.is_approved = TRUE
    )
);

INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
VALUES (
    'acceptance-documents',
    'acceptance-documents',
    FALSE,
    5242880,
    ARRAY[
        'application/pdf',
        'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
        'image/jpeg',
        'image/png'
    ]::TEXT[]
)
ON CONFLICT (id) DO NOTHING;

DROP POLICY IF EXISTS "Sites and professors upload acceptance documents" ON storage.objects;
CREATE POLICY "Sites and professors upload acceptance documents"
ON storage.objects FOR INSERT TO authenticated
WITH CHECK (
    bucket_id = 'acceptance-documents'
    AND (
        EXISTS (
            SELECT 1
            FROM public.employmentplace ep
            WHERE ep.user_id = auth.uid()
        )
        OR EXISTS (
            SELECT 1
            FROM public.supervisingprofessor sp
            WHERE sp.user_id = auth.uid()
        )
    )
);

DROP POLICY IF EXISTS "Signed-in users download acceptance documents" ON storage.objects;
CREATE POLICY "Signed-in users download acceptance documents"
ON storage.objects FOR SELECT TO authenticated
USING (bucket_id = 'acceptance-documents');

-- =======================================================================================
-- 7. AUTOMATED USER SIGNUP TRIGGER
-- =======================================================================================
-- Note: Dummy civil_id added since NOT NULL unique is required by Issue #23. 
-- In production, the user must provide civil_id during auth sign up meta data.
CREATE OR REPLACE FUNCTION public.handle_new_student()
RETURNS TRIGGER AS $$
BEGIN
  INSERT INTO public.Student (user_id, name, student_email, civil_id)
  VALUES (
    new.id, 
    COALESCE(new.raw_user_meta_data->>'name', 'New Student'), 
    new.email,
    COALESCE(new.raw_user_meta_data->>'civil_id', substring(new.id::text from 1 for 12)) 
  );
  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE FUNCTION public.handle_new_student();
-- =======================================================================================
-- 8. ISSUE #36: UNIVERSITY NOTIFICATIONS
-- =======================================================================================
DROP TABLE IF EXISTS UniversityAnnouncement CASCADE;

CREATE TABLE UniversityAnnouncement (
    announcement_id SERIAL PRIMARY KEY,
    title VARCHAR(200) NOT NULL CHECK (length(btrim(title)) > 0),
    event_date DATE NOT NULL,
    event_time TIME,
    location VARCHAR(200),
    audience VARCHAR(50) NOT NULL DEFAULT 'interns',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

ALTER TABLE UniversityAnnouncement ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Signed-in users can view university announcements"
ON UniversityAnnouncement FOR SELECT TO authenticated
USING (true);
-- =======================================================================================
-- 9. ISSUE #38: CONTACT SUPERVISOR OR COORDINATOR
-- =======================================================================================
ALTER TABLE SupervisingProfessor ADD COLUMN IF NOT EXISTS phone_number VARCHAR(30);

DROP TABLE IF EXISTS StudentInquiry CASCADE;

CREATE TABLE StudentInquiry (
    inquiry_id SERIAL PRIMARY KEY,
    student_id INT NOT NULL REFERENCES Student(student_id) ON DELETE CASCADE,
    recipient_role VARCHAR(20) NOT NULL CHECK (recipient_role IN ('supervisor', 'coordinator')),
    recipient_email VARCHAR(255) NOT NULL CHECK (recipient_email ~ '^[^@\s]+@[^@\s]+\.[^@\s]+$'),
    message_content TEXT NOT NULL CHECK (length(btrim(message_content)) BETWEEN 1 AND 2000),
    sent_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

ALTER TABLE StudentInquiry ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Students send inquiries for themselves"
ON StudentInquiry FOR INSERT TO authenticated
WITH CHECK (
    EXISTS (
        SELECT 1 FROM Student s
        WHERE s.student_id = StudentInquiry.student_id
          AND s.user_id = auth.uid()
    )
);

CREATE POLICY "Students, supervisors and coordinators view inquiries"
ON StudentInquiry FOR SELECT TO authenticated
USING (
    EXISTS (
        SELECT 1 FROM Student s
        WHERE s.student_id = StudentInquiry.student_id
          AND s.user_id = auth.uid()
    )
    OR public.professor_owns_student_cycle(StudentInquiry.student_id)
    OR public.employer_owns_student(StudentInquiry.student_id)
);

-- =======================================================================================
-- 10. ISSUE #43: VIEW INTERNSHIP SITE REVIEWS
-- =======================================================================================
-- Students may only read their own InternshipEvaluation rows (RLS), so this function
-- returns every review of approved sites WITHOUT student_id or names.
CREATE OR REPLACE FUNCTION public.get_site_reviews()
RETURNS TABLE(place_name VARCHAR, site_rating INT, feedback_comments TEXT, submitted_at TIMESTAMP)
LANGUAGE SQL
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
    SELECT e.place_name, e.site_rating, e.feedback_comments, e.submitted_at
    FROM public.internshipevaluation e
    JOIN public.employmentplace ep ON ep.place_name = e.place_name
    WHERE ep.is_approved = TRUE
    ORDER BY e.submitted_at DESC;
$$;
REVOKE ALL ON FUNCTION public.get_site_reviews() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_site_reviews() TO authenticated;

-- =======================================================================================
-- 11. ISSUE #42: APPLICATION STATUS NOTIFICATIONS
-- =======================================================================================
DROP TABLE IF EXISTS ApplicationNotification CASCADE;
DROP TABLE IF EXISTS NotificationPreference CASCADE;
DROP TABLE IF EXISTS InternshipApplication CASCADE;

-- One row per application a student makes to a training site
CREATE TABLE InternshipApplication (
    application_id SERIAL PRIMARY KEY,
    student_id INT NOT NULL REFERENCES Student(student_id) ON DELETE CASCADE,
    place_name VARCHAR(150) NOT NULL REFERENCES EmploymentPlace(place_name) ON DELETE CASCADE,
    status VARCHAR(20) NOT NULL DEFAULT 'Pending' CHECK (status IN ('Pending', 'Approved', 'Rejected')),
    decision_note TEXT,
    submitted_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    decided_at TIMESTAMPTZ,
    UNIQUE (student_id, place_name)
);

-- Notifications created automatically when an application is approved or rejected
CREATE TABLE ApplicationNotification (
    notification_id SERIAL PRIMARY KEY,
    student_id INT NOT NULL REFERENCES Student(student_id) ON DELETE CASCADE,
    application_id INT NOT NULL REFERENCES InternshipApplication(application_id) ON DELETE CASCADE,
    message TEXT NOT NULL,
    is_read BOOLEAN NOT NULL DEFAULT FALSE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Which status updates each student wants to be notified about (no row = notify on both)
CREATE TABLE NotificationPreference (
    student_id INT PRIMARY KEY REFERENCES Student(student_id) ON DELETE CASCADE,
    notify_approved BOOLEAN NOT NULL DEFAULT TRUE,
    notify_rejected BOOLEAN NOT NULL DEFAULT TRUE,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Creates the notification immediately when the status changes to Approved or Rejected.
-- Wrong data stops the change with an explicit error, so no notification is generated.
CREATE OR REPLACE FUNCTION public.notify_application_status()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
    place_ok BOOLEAN;
    wants_it BOOLEAN;
BEGIN
    IF NEW.status IS NOT DISTINCT FROM OLD.status OR NEW.status NOT IN ('Approved', 'Rejected') THEN
        RETURN NEW;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.student s WHERE s.student_id = NEW.student_id) THEN
        RAISE EXCEPTION 'Invalid student_id %: application status notification was not generated', NEW.student_id;
    END IF;

    SELECT ep.is_approved INTO place_ok FROM public.employmentplace ep WHERE ep.place_name = NEW.place_name;
    IF place_ok IS NULL THEN
        RAISE EXCEPTION 'Training site "%" has no is_approved value: application status notification was not generated', NEW.place_name;
    END IF;
    IF NEW.status = 'Approved' AND place_ok = FALSE THEN
        RAISE EXCEPTION 'Training site "%" is not approved, so the application cannot be approved: notification was not generated', NEW.place_name;
    END IF;

    NEW.decided_at := CURRENT_TIMESTAMP;

    SELECT CASE WHEN NEW.status = 'Approved' THEN np.notify_approved ELSE np.notify_rejected END
    INTO wants_it FROM public.notificationpreference np WHERE np.student_id = NEW.student_id;
    IF COALESCE(wants_it, TRUE) THEN
        INSERT INTO public.applicationnotification (student_id, application_id, message)
        VALUES (
            NEW.student_id,
            NEW.application_id,
            format('Your internship application to %s was %s.%s',
                   NEW.place_name,
                   lower(NEW.status),
                   CASE WHEN NULLIF(btrim(NEW.decision_note), '') IS NULL THEN '' ELSE ' Note: ' || btrim(NEW.decision_note) END)
        );
    END IF;
    RETURN NEW;
END;
$$;

CREATE TRIGGER on_application_status_changed
BEFORE UPDATE OF status ON InternshipApplication
FOR EACH ROW
EXECUTE FUNCTION public.notify_application_status();

ALTER TABLE InternshipApplication ENABLE ROW LEVEL SECURITY;
ALTER TABLE ApplicationNotification ENABLE ROW LEVEL SECURITY;
ALTER TABLE NotificationPreference ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Students and their professors view applications"
ON InternshipApplication FOR SELECT TO authenticated
USING (
    EXISTS (SELECT 1 FROM Student s WHERE s.student_id = InternshipApplication.student_id AND s.user_id = auth.uid())
    OR public.professor_owns_student_cycle(InternshipApplication.student_id)
);

CREATE POLICY "Students apply for themselves"
ON InternshipApplication FOR INSERT TO authenticated
WITH CHECK (
    status = 'Pending'
    AND EXISTS (SELECT 1 FROM Student s WHERE s.student_id = InternshipApplication.student_id AND s.user_id = auth.uid())
);

CREATE POLICY "Professors decide applications of their students"
ON InternshipApplication FOR UPDATE TO authenticated
USING (EXISTS (SELECT 1 FROM Student s WHERE s.student_id = InternshipApplication.student_id AND public.professor_owns_student_cycle(s.student_id)))
WITH CHECK (EXISTS (SELECT 1 FROM Student s WHERE s.student_id = InternshipApplication.student_id AND public.professor_owns_student_cycle(s.student_id)));

CREATE POLICY "Students view their own notifications"
ON ApplicationNotification FOR SELECT TO authenticated
USING (EXISTS (SELECT 1 FROM Student s WHERE s.student_id = ApplicationNotification.student_id AND s.user_id = auth.uid()));

CREATE POLICY "Students mark their own notifications as read"
ON ApplicationNotification FOR UPDATE TO authenticated
USING (EXISTS (SELECT 1 FROM Student s WHERE s.student_id = ApplicationNotification.student_id AND s.user_id = auth.uid()))
WITH CHECK (EXISTS (SELECT 1 FROM Student s WHERE s.student_id = ApplicationNotification.student_id AND s.user_id = auth.uid()));
REVOKE UPDATE ON TABLE public.ApplicationNotification FROM authenticated;
GRANT UPDATE (is_read) ON TABLE public.ApplicationNotification TO authenticated;

-- Return aggregate issue counts to supervising professors without exposing report details.
CREATE OR REPLACE FUNCTION public.get_open_issues_by_training_site()
RETURNS TABLE (
    training_site_name VARCHAR,
    open_issue_count BIGINT,
    total_issue_count BIGINT
)
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM public.supervisingprofessor sp
        WHERE sp.user_id = auth.uid()
    ) THEN
        RAISE EXCEPTION 'This page is for the field training coordinator.'
            USING ERRCODE = '42501';
    END IF;

    RETURN QUERY
    SELECT
        COALESCE(s.employment_place, ic.place_name, 'Unassigned')::VARCHAR,
        COUNT(*) FILTER (WHERE ir.status <> 'Resolved'),
        COUNT(*)
    FROM public.internshipissuereport ir
    JOIN public.student s ON s.student_id = ir.student_id
    LEFT JOIN public.internshipcycle ic ON ic.cycle_id = s.internship_cycle_id
    GROUP BY 1
    ORDER BY 2 DESC, 3 DESC, 1 ASC;
END;
$$;
REVOKE ALL ON FUNCTION public.get_open_issues_by_training_site() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_open_issues_by_training_site() TO authenticated;

-- =======================================================================================
-- 12. ISSUE #239: COORDINATOR DASHBOARD
-- =======================================================================================
-- The coordinator account is a SupervisingProfessor in the current schema.
-- SECURITY DEFINER is required because RLS limits a professor to their own
-- cycles, while this dashboard reports on the whole cohort.
CREATE OR REPLACE FUNCTION public.get_coordinator_dashboard()
RETURNS TABLE (
    accepted_students BIGINT,
    rejected_students BIGINT,
    no_placement_students BIGINT,
    pending_hours NUMERIC
)
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM public.supervisingprofessor sp
        WHERE sp.user_id = auth.uid()
    ) THEN
        RAISE EXCEPTION 'This page is for the field training coordinator.'
            USING ERRCODE = '42501';
    END IF;

    RETURN QUERY
    WITH student_status AS (
        SELECT
            s.student_id,
            s.employment_place IS NOT NULL AS placed,
            COALESCE(bool_or(ia.status = 'Approved'), FALSE) AS approved,
            COALESCE(bool_or(ia.status = 'Rejected'), FALSE) AS rejected
        FROM public.student s
        LEFT JOIN public.internshipapplication ia ON ia.student_id = s.student_id
        GROUP BY s.student_id, s.employment_place
    )
    SELECT
        COUNT(*) FILTER (WHERE placed OR approved),
        COUNT(*) FILTER (WHERE NOT (placed OR approved) AND rejected),
        COUNT(*) FILTER (WHERE NOT (placed OR approved) AND NOT rejected),
        (SELECT COALESCE(SUM(dil.total_hours), 0)
         FROM public.dailyinternshiplog dil
         WHERE dil.approval_status = 'Pending')
    FROM student_status;
END;
$$;
REVOKE ALL ON FUNCTION public.get_coordinator_dashboard() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_coordinator_dashboard() TO authenticated;

CREATE POLICY "Students manage their own notification preferences"
ON NotificationPreference FOR ALL TO authenticated
USING (EXISTS (SELECT 1 FROM Student s WHERE s.student_id = NotificationPreference.student_id AND s.user_id = auth.uid()))
WITH CHECK (EXISTS (SELECT 1 FROM Student s WHERE s.student_id = NotificationPreference.student_id AND s.user_id = auth.uid()));






