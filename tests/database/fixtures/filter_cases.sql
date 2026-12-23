-- Synthetic additional fixture, loaded after example.sql in a disposable test DB.
INSERT INTO schools(school_id,name,city) VALUES(9002,'Other School','Other City');
INSERT INTO subjects(subject_id,name) VALUES(9002,'Example Maths');
INSERT INTO users(user_id,public_id,role,first_name,last_name,email,password_hash,status,created_at,updated_at,deactivated_at) VALUES
(9011,'TEST-S3','student','Sample','Three','sample3@example.invalid','NOT_A_LOGIN_HASH','active','2026-01-01','2026-01-01',NULL),
(9012,'TEST-S4','student','Different','Four','different4@example.invalid','NOT_A_LOGIN_HASH','inactive','2026-01-01','2026-01-01','2026-01-02');
INSERT INTO students(student_id,school_id,standard_id,prant_id,section,district,city) VALUES
(9011,9002,7,2,'A','Other District','Other City'),(9012,9001,6,1,'A','Example District','Example City');
UPDATE mentors SET prant_id=1,district='Example District',city='Example City',expertise='Science' WHERE mentor_id=9003;
UPDATE mentors SET prant_id=2,district='Other District',city='Other City',expertise='Maths' WHERE mentor_id=9005;
INSERT INTO mentor_assignments(allocation_id,student_id,mentor_id,assigned_at,assigned_by) VALUES(9011,9011,9003,'2026-01-01',9004);
INSERT INTO assignments(assignment_id,mentor_id,subject_id,standard_id,title,description,due_at,max_marks,status,created_at,updated_at) VALUES
(9011,9003,9002,7,'Maths work','Synthetic only','2099-01-15',10,'closed','2026-01-02','2026-01-02'),
(9012,9003,9002,6,'Maths extra','Synthetic only','2099-01-15',10,'active','2026-01-03','2026-01-03');
INSERT INTO assignment_recipients(assignment_id,student_id,assigned_at) VALUES (9011,9011,'2026-01-01'),(9012,9001,'2026-01-01');
INSERT INTO submissions(submission_id,assignment_id,student_id,answer,submitted_at,first_submitted_at,updated_at) VALUES
(9011,9011,9011,'Synthetic','2026-01-12','2026-01-12','2026-01-12'),(9012,9012,9001,'Synthetic','2026-01-13','2026-01-13','2026-01-13');
INSERT INTO quizzes(quiz_id,mentor_id,subject_id,standard_id,title,due_at,status,created_at) VALUES(9011,9003,9002,7,'Maths quiz','2099-01-01','active','2026-01-02');
INSERT INTO resources(resource_id,title,type,status,created_at,updated_at,uploaded_by,subject_id,standard_id,text_content) VALUES
(9001,'Science notes','notes','published','2026-01-01','2026-01-01',9003,9001,6,'test'),
(9002,'Science hidden','notes','draft','2026-01-01','2026-01-01',9005,9001,6,'test'),
(9003,'Maths video','video','published','2026-01-01','2026-01-01',9003,9002,7,'test'),
(9004,'Science shared','pdf','published','2026-01-01','2026-01-01',9004,9001,NULL,'test'),
(9005,'Science admin draft','notes','draft','2026-01-01','2026-01-01',9004,9001,NULL,'test'),
(9006,'Maths draft','notes','draft','2026-01-01','2026-01-01',9003,9002,6,'test'),
(9007,'Science other','notes','published','2026-01-01','2026-01-01',9005,9001,6,'test'),
(9008,'Science 100%','video','published','2026-01-01','2026-01-01',9003,9001,6,'test');
INSERT INTO achievements(achievement_id,title,type,achievement_date,status,student_id,created_by) VALUES
(9001,'Science award','achievement','2026-01-01','pending',9001,9004),(9002,'Maths certificate','certificate','2026-01-02','pending',9011,9004);
INSERT INTO student_points(student_id,category,points,updated_at) VALUES(9011,'assignments',5,'2026-01-01');
