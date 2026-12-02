CREATE DATABASE IF NOT EXISTS HospitalDB;
USE HospitalDB;

CREATE TABLE IF NOT EXISTS wards (
    ward_id INT PRIMARY KEY,
    ward_name VARCHAR(100),
    capacity INT NOT NULL,
    occupied_beds INT DEFAULT 0
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS admissions (
    admission_id INT PRIMARY KEY,
    patient_name VARCHAR(100),
    ward_id INT,
    admitted_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (ward_id) REFERENCES wards(ward_id)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS admission_audit (
    audit_id INT AUTO_INCREMENT PRIMARY KEY,
    admission_id INT,
    patient_name VARCHAR(100),
    ward_id INT,
    operation_type VARCHAR(10),
    changed_by VARCHAR(100),
    changed_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB;

DROP TRIGGER IF EXISTS trg_check_admission_capacity;
DROP TRIGGER IF EXISTS trg_admission_insert;
DROP TRIGGER IF EXISTS trg_admission_update;
DROP TRIGGER IF EXISTS trg_admission_delete;
DROP TRIGGER IF EXISTS trg_admission_before_update;

DELIMITER $$

-- Block admission when the ward is full
CREATE TRIGGER trg_check_admission_capacity
BEFORE INSERT ON admissions
FOR EACH ROW
BEGIN
    DECLARE current_occupied INT;
    DECLARE ward_capacity INT;

    SELECT occupied_beds, capacity
    INTO current_occupied, ward_capacity
    FROM wards
    WHERE ward_id = NEW.ward_id;

    IF current_occupied >= ward_capacity THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Admission rejected: Ward is full!';
    END IF;
END$$

-- Update occupied beds and audit new admissions
CREATE TRIGGER trg_admission_insert
AFTER INSERT ON admissions
FOR EACH ROW
BEGIN
    UPDATE wards
    SET occupied_beds = occupied_beds + 1
    WHERE ward_id = NEW.ward_id;

    INSERT INTO admission_audit
    (admission_id, patient_name, ward_id, operation_type, changed_by)
    VALUES
    (NEW.admission_id, NEW.patient_name, NEW.ward_id,
     'INSERT', CURRENT_USER());
END$$

-- Check capacity when moving an admission to another ward
CREATE TRIGGER trg_admission_before_update
BEFORE UPDATE ON admissions
FOR EACH ROW
BEGIN
    DECLARE current_occupied INT;
    DECLARE ward_capacity INT;

    IF NEW.ward_id <> OLD.ward_id THEN
        SELECT occupied_beds, capacity
        INTO current_occupied, ward_capacity
        FROM wards
        WHERE ward_id = NEW.ward_id;

        IF current_occupied >= ward_capacity THEN
            SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Update rejected: Destination ward is full!';
        END IF;
    END IF;
END$$

-- Update ward occupancy and record admission updates
CREATE TRIGGER trg_admission_update
AFTER UPDATE ON admissions
FOR EACH ROW
BEGIN
    IF NEW.ward_id <> OLD.ward_id THEN
        UPDATE wards
        SET occupied_beds = occupied_beds - 1
        WHERE ward_id = OLD.ward_id;

        UPDATE wards
        SET occupied_beds = occupied_beds + 1
        WHERE ward_id = NEW.ward_id;
    END IF;

    INSERT INTO admission_audit
    (admission_id, patient_name, ward_id, operation_type, changed_by)
    VALUES
    (NEW.admission_id, NEW.patient_name, NEW.ward_id,
     'UPDATE', CURRENT_USER());
END$$

-- Update occupancy and record deleted admissions
CREATE TRIGGER trg_admission_delete
AFTER DELETE ON admissions
FOR EACH ROW
BEGIN
    UPDATE wards
    SET occupied_beds = occupied_beds - 1
    WHERE ward_id = OLD.ward_id;

    INSERT INTO admission_audit
    (admission_id, patient_name, ward_id, operation_type, changed_by)
    VALUES
    (OLD.admission_id, OLD.patient_name, OLD.ward_id,
     'DELETE', CURRENT_USER());
END$$

DELIMITER ;

SHOW TRIGGERS;