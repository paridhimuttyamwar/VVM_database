-- Internal event persistence, called by authorized service after source operation succeeds.
-- Named parameters are bound by server; never expose arbitrary notification creation to browser.
-- name: event_create
-- Server constructs deterministic event key and safe internal route; same transaction as business operation.
INSERT INTO notifications(created_by,event_key,title,message,type,route,created_at)
VALUES(:actor_id,:event_key,:title,:message,:type,:route,UTC_TIMESTAMP(6));
-- name: event_recipient
-- Backend derives authorized recipient from the source event and checks active status; repeat for each recipient.
INSERT INTO notification_recipients(notification_id,user_id,delivered_at)
SELECT :notification_id,user_id,UTC_TIMESTAMP(6) FROM users WHERE user_id=:recipient_id AND status='active';
-- name: acknowledgement_from_submission
-- Internal workflow only; source submission determines student, no arbitrary student ID.
INSERT INTO acknowledgements(student_id,submission_id,title,description,details,status,recorded_at)
SELECT student_id,submission_id,:title,:description,:details,'acknowledged',UTC_TIMESTAMP(6) FROM submissions WHERE submission_id=:submission_id;
-- name: acknowledgement_from_query
-- Internal workflow only; answered query determines student.
INSERT INTO acknowledgements(student_id,query_id,title,description,details,status,recorded_at)
SELECT student_id,query_id,:title,:description,:details,'acknowledged',UTC_TIMESTAMP(6) FROM student_queries WHERE query_id=:query_id AND response IS NOT NULL;
