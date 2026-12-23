-- Mentor: Create quiz and questions/options/recipient snapshot within one transaction; freeze structure on first attempt.
-- Named-parameter templates; execute individual named statements with prepared bindings (not SOURCE).
-- Authenticated actor_id comes from server session; role gate and active account check are mandatory.
-- For multi-step operations use ONE connection and transaction; validate every guard/result, rollback on failure.
-- See database/README.md for binding, permissions and transaction contracts.

-- name: list_quizzes
-- Own quizzes; optional class.
SELECT q.quiz_id,q.title,q.subject_id,q.standard_id,q.due_at,q.status,t.max_marks FROM quizzes q JOIN v_quiz_totals t USING(quiz_id) WHERE q.mentor_id=:actor_id
AND (:standard_id IS NULL OR q.standard_id=:standard_id)
ORDER BY q.created_at DESC,q.quiz_id DESC;

-- name: create_quiz
-- Create header; no commit until validated options and recipient snapshot.
INSERT INTO quizzes(mentor_id,subject_id,standard_id,title,due_at,status,created_at) VALUES(:actor_id,:subject_id,:standard_id,:title,:due_at,'active',UTC_TIMESTAMP(6));

-- name: add_question
-- Owner only, freeze after attempt. Lock quiz header before mutation.
INSERT INTO quiz_questions(quiz_id,question_text,marks,display_order) SELECT q.quiz_id,:text,:marks,:display_order FROM quizzes q WHERE q.quiz_id=:quiz_id AND q.mentor_id=:actor_id AND NOT EXISTS(SELECT 1 FROM quiz_attempts a WHERE a.quiz_id=q.quiz_id);

-- name: add_option
-- Owner only; lock header before mutation. Return insert ID as needed.
INSERT INTO quiz_options(question_id,option_text,display_order,is_correct) SELECT x.question_id,:text,:display_order,:is_correct FROM quiz_questions x JOIN quizzes q USING(quiz_id)
WHERE x.question_id=:question_id AND q.mentor_id=:actor_id AND NOT EXISTS(SELECT 1 FROM quiz_attempts a WHERE a.quiz_id=q.quiz_id);

-- name: invalid_questions
-- Must be no invalid rows AND at least one question before commit.
SELECT x.question_id FROM quiz_questions x JOIN quizzes q USING(quiz_id) LEFT JOIN quiz_options o USING(question_id)
WHERE q.quiz_id=:quiz_id AND q.mentor_id=:actor_id GROUP BY x.question_id HAVING COUNT(o.option_id)<>4 OR COALESCE(SUM(o.is_correct),0)<>1;

-- name: snapshot_quiz_recipients
-- Same creation transaction, no later silent backfill.
INSERT INTO quiz_recipients(quiz_id,student_id,assigned_at)
SELECT q.quiz_id,r.student_id,UTC_TIMESTAMP(6) FROM quizzes q JOIN v_active_mentor_students r ON r.mentor_id=q.mentor_id AND r.standard_id=q.standard_id WHERE q.quiz_id=:quiz_id AND q.mentor_id=:actor_id;

-- name: review_scores
-- Own quiz roster with nullable marks.
SELECT r.student_id,a.attempted_at,a.marks_awarded,a.score_source FROM quiz_recipients r JOIN quizzes q USING(quiz_id) LEFT JOIN quiz_attempts a ON a.quiz_id=r.quiz_id AND a.student_id=r.student_id WHERE q.quiz_id=:quiz_id AND q.mentor_id=:actor_id AND r.withdrawn_at IS NULL;

-- name: record_manual_score
-- Lock quiz header and attempt; no overwrite of automatic answers. Bound score, validate one affected row.
INSERT INTO quiz_attempts(quiz_id,student_id,marks_awarded,score_source,graded_by,graded_at)
SELECT q.quiz_id,r.student_id,:marks,'mentor',:actor_id,UTC_TIMESTAMP(6) FROM quizzes q JOIN quiz_recipients r USING(quiz_id) JOIN v_quiz_totals t USING(quiz_id)
WHERE q.quiz_id=:quiz_id AND q.mentor_id=:actor_id AND r.student_id=:student_id AND r.withdrawn_at IS NULL AND :marks BETWEEN 0 AND t.max_marks;

-- name: edit_manual_score
-- Manual attempts only; missing mark represented by NULL, not zero.
UPDATE quiz_attempts a JOIN quizzes q USING(quiz_id) JOIN v_quiz_totals t USING(quiz_id)
SET a.marks_awarded=:marks,a.graded_by=:actor_id,a.graded_at=UTC_TIMESTAMP(6) WHERE q.quiz_id=:quiz_id AND q.mentor_id=:actor_id AND a.student_id=:student_id AND a.score_source='mentor' AND (:marks IS NULL OR :marks BETWEEN 0 AND t.max_marks);

-- name: archive_quiz
-- Preserve attempts.
UPDATE quizzes SET status=:status WHERE quiz_id=:quiz_id AND mentor_id=:actor_id AND :status IN ('closed','archived');
