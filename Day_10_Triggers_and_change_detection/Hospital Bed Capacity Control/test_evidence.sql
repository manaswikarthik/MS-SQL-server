USE HospitalDB;

-- Create wards
INSERT INTO wards VALUES
(1, 'General Ward', 3, 0),
(2, 'ICU Ward', 2, 0);

-- Insert admissions
INSERT INTO admissions (admission_id, patient_name, ward_id)
VALUES
(101, 'Patient A', 1),
(102, 'Patient B', 1);

-- Update an admission
UPDATE admissions
SET patient_name = 'Patient A Updated'
WHERE admission_id = 101;

-- Delete an admission
DELETE FROM admissions
WHERE admission_id = 102;

-- Check admission audit history
SELECT * FROM admission_audit;

-- Check current ward occupancy
SELECT * FROM wards;

-- Successful multi-row insert: two available beds in ICU
INSERT INTO admissions (admission_id, patient_name, ward_id)
VALUES
(103, 'Patient C', 2),
(104, 'Patient D', 2);

-- Check ICU occupancy
SELECT * FROM wards;

-- TEST CAPACITY LIMIT:
-- Run this statement separately.
-- Both rows should be rejected because ICU is already full.
INSERT INTO admissions (admission_id, patient_name, ward_id)
VALUES
(105, 'Patient E', 2),
(106, 'Patient F', 2);

-- Run these SELECT statements after the rejected insert
SELECT * FROM admissions;
SELECT * FROM wards;
SELECT * FROM admission_audit;

SHOW TRIGGERS;