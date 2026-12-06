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
