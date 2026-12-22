-- Reusable calculations. These views are NOT authorization boundaries.
CREATE VIEW v_last_login AS
SELECT user_id, MAX(attempted_at) AS last_login_at FROM login_logs
WHERE outcome='success' AND user_id IS NOT NULL GROUP BY user_id;

CREATE VIEW v_active_mentor_students AS
SELECT ma.mentor_id, ma.student_id, u.public_id, u.first_name, u.last_name,
 s.standard_id,s.school_id,s.prant_id,ma.assigned_at
FROM mentor_assignments ma JOIN students s ON s.student_id=ma.student_id
JOIN users u ON u.user_id=s.student_id AND u.status='active'
JOIN users m ON m.user_id=ma.mentor_id AND m.status='active'
WHERE ma.ended_at IS NULL;

CREATE VIEW v_assignment_status AS
SELECT r.student_id,a.assignment_id,a.mentor_id,a.subject_id,a.standard_id,a.title,a.due_at,a.max_marks,
 s.submission_id,s.submitted_at,s.first_submitted_at,e.marks,e.feedback,
 CASE WHEN s.submission_id IS NULL THEN IF(a.due_at<UTC_TIMESTAMP(6),'overdue','pending')
 WHEN e.evaluation_id IS NULL THEN 'under_review' ELSE 'marked' END AS work_status,
 CASE WHEN s.submission_id IS NULL THEN a.due_at<UTC_TIMESTAMP(6) ELSE s.first_submitted_at>a.due_at END AS is_late
FROM assignment_recipients r JOIN assignments a USING(assignment_id)
LEFT JOIN submissions s ON s.assignment_id=r.assignment_id AND s.student_id=r.student_id
LEFT JOIN evaluations e USING(submission_id) WHERE r.withdrawn_at IS NULL;

CREATE VIEW v_quiz_totals AS
SELECT q.quiz_id,COALESCE(SUM(qq.marks),0) AS max_marks FROM quizzes q
LEFT JOIN quiz_questions qq USING(quiz_id) GROUP BY q.quiz_id;

CREATE VIEW v_marked_items AS
SELECT student_id,subject_id,mentor_id,marks AS earned,max_marks,'assignment' AS kind FROM v_assignment_status WHERE marks IS NOT NULL
UNION ALL
SELECT a.student_id,q.subject_id,q.mentor_id,a.marks_awarded,t.max_marks,'quiz'
FROM quiz_attempts a JOIN quizzes q USING(quiz_id) JOIN v_quiz_totals t USING(quiz_id)
JOIN quiz_recipients r ON r.quiz_id=a.quiz_id AND r.student_id=a.student_id
WHERE a.marks_awarded IS NOT NULL AND t.max_marks>0 AND r.withdrawn_at IS NULL;

-- Source: classroom.ts progressOf: equal weight per marked item, normalize to ten.
CREATE VIEW v_student_progress AS
SELECT s.student_id,COUNT(m.earned) AS marked_items,
 ROUND(AVG(m.earned/NULLIF(m.max_marks,0)*10),1) AS average_out_of_ten,
 COALESCE(ROUND(AVG(m.earned/NULLIF(m.max_marks,0)*10),1)*10,0) AS progress_pct
FROM students s LEFT JOIN v_marked_items m USING(student_id) GROUP BY s.student_id;

CREATE VIEW v_subject_results AS
SELECT student_id,subject_id,SUM(earned) AS earned,SUM(max_marks) AS available,
 ROUND(100*SUM(earned)/NULLIF(SUM(max_marks),0),2) AS percentage
FROM v_marked_items GROUP BY student_id,subject_id;

-- Global rank; for filtered cohorts re-rank in the scoped query.
CREATE VIEW v_leaderboard AS
SELECT s.student_id,u.public_id,u.first_name,u.last_name,s.standard_id,s.school_id,s.prant_id,
 COALESCE(SUM(p.points),0) AS points,
 RANK() OVER(ORDER BY COALESCE(SUM(p.points),0) DESC) AS global_rank
FROM students s JOIN users u ON u.user_id=s.student_id AND u.status='active'
LEFT JOIN student_points p USING(student_id)
GROUP BY s.student_id,u.public_id,u.first_name,u.last_name,s.standard_id,s.school_id,s.prant_id;

-- Monthly status excludes payment references and bank profile identifiers.
CREATE VIEW v_monthly_scholarship_status AS
SELECT m.month_id,m.award_id,p.student_id,m.period_start,m.amount_due,m.status,m.hold_reason,
 (SELECT COUNT(*) FROM scholarship_month_assignments e WHERE e.month_id=m.month_id) AS required_count,
 (SELECT COUNT(*) FROM scholarship_month_assignments e WHERE e.month_id=m.month_id AND e.met_requirement=1) AS met_count
FROM scholarship_months m JOIN scholarship_awards a USING(award_id)
JOIN vvm_participations p ON p.participation_id=a.winner_participation_id;
