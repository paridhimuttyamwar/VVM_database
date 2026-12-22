-- Student: Own quizzes and one attempt; never return correct flag to client.
-- Named-parameter templates; execute individual named statements with prepared bindings (not SOURCE).
-- Authenticated actor_id comes from server session; role gate and active account check are mandatory.
-- For multi-step operations use ONE connection and transaction; validate every guard/result, rollback on failure.
-- See database/README.md for binding, permissions and transaction contracts.

-- name: list_quizzes
-- Eligible recipient only, nullable score.
SELECT q.quiz_id,q.title,q.due_at,q.status,t.max_marks,a.attempt_id,a.marks_awarded FROM quiz_recipients r JOIN quizzes q USING(quiz_id) JOIN v_quiz_totals t USING(quiz_id) LEFT JOIN quiz_attempts a ON a.quiz_id=r.quiz_id AND a.student_id=r.student_id WHERE r.student_id=:actor_id AND r.withdrawn_at IS NULL;

-- name: questions
-- No answer key.
SELECT x.question_id,x.question_text,x.marks,x.display_order,o.option_id,o.option_text,o.display_order AS option_order FROM quiz_recipients r JOIN quizzes q USING(quiz_id) JOIN quiz_questions x USING(quiz_id) JOIN quiz_options o USING(question_id) WHERE r.student_id=:actor_id AND q.quiz_id=:quiz_id AND r.withdrawn_at IS NULL AND q.status='active' ORDER BY x.display_order,o.display_order;

-- name: lock_quiz
-- Lock header and recipient; reject expired; ensure question set valid; same transaction.
SELECT q.quiz_id FROM quiz_recipients r JOIN quizzes q USING(quiz_id) WHERE r.student_id=:actor_id AND q.quiz_id=:quiz_id AND r.withdrawn_at IS NULL AND q.status='active' AND q.due_at>=UTC_TIMESTAMP(6) FOR UPDATE;

-- name: start_attempt
-- Unique recipient prevents repeat; do not commit until scoring.
INSERT INTO quiz_attempts(quiz_id,student_id,attempted_at,score_source) SELECT q.quiz_id,:actor_id,UTC_TIMESTAMP(6),'auto' FROM quizzes q JOIN quiz_recipients r USING(quiz_id) WHERE q.quiz_id=:quiz_id AND r.student_id=:actor_id AND r.withdrawn_at IS NULL AND q.status='active' AND q.due_at>=UTC_TIMESTAMP(6);

-- name: record_answer
-- For each answered question, backend uses inserted attempt ID; composite FKs validate option.
INSERT INTO quiz_answers(attempt_id,question_id,quiz_id,option_id) SELECT attempt_id,:question_id,quiz_id,:option_id FROM quiz_attempts WHERE attempt_id=:attempt_id AND student_id=:actor_id AND score_source='auto' AND marks_awarded IS NULL;

-- name: score_attempt
-- Server calculates; blanks zero. Finalize in same transaction; fail if no row.
UPDATE quiz_attempts a SET a.marks_awarded=(SELECT COALESCE(SUM(IF(o.is_correct=1,x.marks,0)),0) FROM quiz_answers b JOIN quiz_questions x ON x.question_id=b.question_id JOIN quiz_options o ON o.option_id=b.option_id AND o.question_id=b.question_id WHERE b.attempt_id=a.attempt_id),a.graded_at=UTC_TIMESTAMP(6) WHERE a.attempt_id=:attempt_id AND a.student_id=:actor_id AND a.score_source='auto' AND a.marks_awarded IS NULL;
