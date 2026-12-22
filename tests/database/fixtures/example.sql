-- Entirely fictional records; test-only. Never import in production.
SET time_zone='+00:00';
INSERT INTO schools(school_id,name,city) VALUES(9001,'Example School','Example City');
INSERT INTO subjects(subject_id,name) VALUES(9001,'Example Science');
INSERT INTO users(user_id,public_id,role,first_name,last_name,email,password_hash,status,created_at,updated_at) VALUES
(9001,'TEST-S1','student','Sample','One','sample1@example.invalid','NOT_A_LOGIN_HASH','active','2026-01-01','2026-01-01'),
(9002,'TEST-S2','student','Sample','Two','sample2@example.invalid','NOT_A_LOGIN_HASH','active','2026-01-01','2026-01-01'),
(9003,'TEST-M1','mentor','Mentor','One','mentor1@example.invalid','NOT_A_LOGIN_HASH','active','2026-01-01','2026-01-01'),
(9004,'TEST-ADMIN','admin','Admin','Test','admin@example.invalid','NOT_A_LOGIN_HASH','active','2026-01-01','2026-01-01'),
(9005,'TEST-M2','mentor','Mentor','Two','mentor2@example.invalid','NOT_A_LOGIN_HASH','active','2026-01-01','2026-01-01');
INSERT INTO students(student_id,school_id,standard_id,prant_id,section,district,city) VALUES(9001,9001,6,1,'A','Example District','Example City'),(9002,9001,6,1,'B','Example District','Example City');
INSERT INTO mentors(mentor_id) VALUES(9003),(9005);
INSERT INTO mentor_assignments(allocation_id,student_id,mentor_id,assigned_at,assigned_by) VALUES(9001,9001,9003,'2026-01-01',9004),(9002,9002,9005,'2026-01-01',9004);
INSERT INTO login_logs(user_id,attempted_at,outcome,requested_role) VALUES (9001,'2026-01-01','success','student'),(9001,'2026-02-01','failure','student');
INSERT INTO assignments(assignment_id,mentor_id,subject_id,standard_id,title,description,due_at,max_marks,status,created_at,updated_at,mandatory_for_scholarship) VALUES
(9001,9003,9001,6,'Example work','Synthetic only','2026-01-15',10,'active','2026-01-01','2026-01-01',1),
(9002,9005,9001,6,'Other work','Synthetic only','2026-01-15',10,'active','2026-01-01','2026-01-01',1),
(9003,9003,9001,6,'Missing work','Synthetic only','2026-01-20',10,'active','2026-01-01','2026-01-01',1);
INSERT INTO assignment_recipients(assignment_id,student_id,assigned_at) VALUES (9001,9001,'2026-01-01'),(9002,9002,'2026-01-01'),(9003,9001,'2026-01-01');
INSERT INTO submissions(submission_id,assignment_id,student_id,answer,submitted_at,first_submitted_at,updated_at) VALUES
(9001,9001,9001,'Synthetic answer','2026-01-10','2026-01-10','2026-01-10'),
(9002,9002,9002,'Synthetic answer','2026-01-16','2026-01-16','2026-01-16');
INSERT INTO evaluations(evaluation_id,submission_id,evaluator_id,marks,graded_at,updated_at) VALUES (9001,9001,9003,0,'2026-01-11','2026-01-11');
INSERT INTO quizzes(quiz_id,mentor_id,subject_id,standard_id,title,due_at,status,created_at) VALUES(9001,9003,9001,6,'Example quiz','2099-01-01','active','2026-01-01'),(9002,9005,9001,6,'Other quiz','2099-01-01','active','2026-01-01');
INSERT INTO quiz_recipients(quiz_id,student_id,assigned_at) VALUES(9001,9001,'2026-01-01'),(9002,9002,'2026-01-01');
INSERT INTO quiz_questions(question_id,quiz_id,question_text,marks,display_order) VALUES(9001,9001,'Example?',5,1),(9002,9002,'Other?',5,1);
INSERT INTO quiz_options(option_id,question_id,option_text,display_order,is_correct) VALUES(9001,9001,'A',1,1),(9002,9001,'B',2,0),(9003,9001,'C',3,0),(9004,9001,'D',4,0),(9005,9002,'A',1,1);
INSERT INTO quiz_attempts(attempt_id,quiz_id,student_id,attempted_at,marks_awarded,score_source,graded_at) VALUES(9001,9001,9001,'2026-01-10',5,'auto','2026-01-10');
INSERT INTO quiz_answers(attempt_id,question_id,quiz_id,option_id) VALUES(9001,9001,9001,9001);
INSERT INTO student_points(student_id,category,points,updated_at) VALUES(9001,'assignments',10,'2026-01-10'),(9002,'assignments',10,'2026-01-10');
INSERT INTO notifications(notification_id,event_key,title,message,type,created_at) VALUES(9001,'test-event','Test notice','Synthetic notice','assignment','2026-01-01');
INSERT INTO notification_recipients(notification_id,user_id,delivered_at) VALUES(9001,9001,'2026-01-01');
INSERT INTO vvm_cycles(cycle_id,year_label) VALUES(9001,'TEST-2026');
INSERT INTO vvm_participations(participation_id,student_id,cycle_id,standard_id,official_reference,is_national_participant,verification_status,verified_by,verified_at) VALUES
(9001,9001,9001,6,'TEST-REF-A',1,'verified',9004,'2026-01-01'),
(9002,9002,9001,6,'TEST-REF-B',0,'verified',9004,'2026-01-01');
INSERT INTO national_winners(participation_id,cycle_id,standard_id,national_rank,declared_on) VALUES(9001,9001,6,1,'2026-01-01');
INSERT INTO zonal_winners(participation_id,zone_code,zonal_rank,declared_on) VALUES(9002,'EXAMPLE-ZONE',1,'2026-01-01');
INSERT INTO scholarship_programs(program_id,cycle_id,program_code,title,eligibility_text,monthly_amount,currency,status,eligibility_type,created_at) VALUES(9001,9001,'TEST','Fictional scheme','Test only',2000,'INR','open','national_winner','2026-01-01');
INSERT INTO scholarship_awards(award_id,program_id,winner_participation_id,authorized_by,monthly_amount,starts_on,status,authorized_at) VALUES(9001,9001,9001,9004,2000,'2026-01-01','active','2026-01-01');
INSERT INTO scholarship_months(month_id,award_id,period_start,amount_due,status) VALUES(9001,9001,'2026-01-01',2000,'pending'),(9002,9001,'2026-02-01',2000,'approved');
INSERT INTO scholarship_month_assignments(month_id,assignment_id,submission_id,deadline_snapshot,submitted_at_snapshot,met_requirement,checked_at) VALUES(9001,9001,9001,'2026-01-15','2026-01-10',1,'2026-02-01'),(9001,9003,NULL,'2026-01-20',NULL,0,'2026-02-01');
INSERT INTO bank_details(bank_detail_id,student_id,payment_profile_ref,bank_name,account_last4,verification_status,created_at,verified_by,verified_at) VALUES(9001,9001,'TEST-OPAQUE-A','Example only','0000','verified','2026-01-01',9004,'2026-01-01'),(9002,9002,'TEST-OPAQUE-B','Example only','0000','verified','2026-01-01',9004,'2026-01-01');
