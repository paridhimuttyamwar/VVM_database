-- Apply once to existing v001 installations only; fresh bootstrap already includes district.
-- Existing mentor districts remain NULL until confirmed by admin/mentor.
ALTER TABLE mentors ADD COLUMN district VARCHAR(100) NULL AFTER expertise;
