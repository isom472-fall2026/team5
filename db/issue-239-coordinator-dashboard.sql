-- Issue #239: one dashboard for the field training coordinator.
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
