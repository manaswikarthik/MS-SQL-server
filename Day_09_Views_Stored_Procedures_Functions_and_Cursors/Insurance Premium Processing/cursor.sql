-- ==========================================
-- INSURANCE POLICY RENEWAL
-- File: cursor.sql
-- MySQL 8.0
-- ==========================================

USE InsuranceDB;

-- 1. Create Policy Status Audit Table

CREATE TABLE IF NOT EXISTS PolicyStatusAudit (
    AuditID INT PRIMARY KEY AUTO_INCREMENT,
    PolicyID INT NOT NULL,
    OldStatus VARCHAR(20),
    NewStatus VARCHAR(20),
    UpdatedAt DATETIME DEFAULT CURRENT_TIMESTAMP,
    Remarks VARCHAR(255),
    FOREIGN KEY (PolicyID) REFERENCES Policies(PolicyID)
);


-- 2. Cursor-Based Procedure

DELIMITER //

DROP PROCEDURE IF EXISTS sp_LapsePolicies_Cursor//

CREATE PROCEDURE sp_LapsePolicies_Cursor()
BEGIN
    DECLARE v_Done INT DEFAULT 0;
    DECLARE v_PolicyID INT;

    -- Select active policies with overdue renewal dates
    DECLARE policy_cursor CURSOR FOR
        SELECT PolicyID
        FROM Policies
        WHERE RenewalDate < CURRENT_DATE()
          AND Status = 'Active';

    DECLARE CONTINUE HANDLER FOR NOT FOUND
        SET v_Done = 1;

    OPEN policy_cursor;

    policy_loop: LOOP

        FETCH policy_cursor INTO v_PolicyID;

        IF v_Done = 1 THEN
            LEAVE policy_loop;
        END IF;

        -- Update policy status
        UPDATE Policies
        SET Status = 'Lapsed'
        WHERE PolicyID = v_PolicyID
          AND Status = 'Active';

        -- Insert audit record
        IF ROW_COUNT() > 0 THEN
            INSERT INTO PolicyStatusAudit
            (PolicyID, OldStatus, NewStatus, Remarks)
            VALUES
            (
                v_PolicyID,
                'Active',
                'Lapsed',
                'Premium renewal date has passed'
            );
        END IF;

    END LOOP;

    CLOSE policy_cursor;
END//


-- 3. Set-Based Procedure

DROP PROCEDURE IF EXISTS sp_LapsePolicies_SetBased//

CREATE PROCEDURE sp_LapsePolicies_SetBased()
BEGIN

    -- Log policies before updating
    INSERT INTO PolicyStatusAudit
    (PolicyID, OldStatus, NewStatus, Remarks)
    SELECT
        PolicyID,
        Status,
        'Lapsed',
        'Premium renewal date has passed'
    FROM Policies
    WHERE RenewalDate < CURRENT_DATE()
      AND Status = 'Active';

    -- Update all qualifying policies together
    UPDATE Policies
    SET Status = 'Lapsed'
    WHERE RenewalDate < CURRENT_DATE()
      AND Status = 'Active';

END//

DELIMITER ;


-- 4. Create Test Case
-- Make PolicyID 2 overdue for demonstration

SET SQL_SAFE_UPDATES = 0;

UPDATE Policies
SET RenewalDate = DATE_SUB(CURRENT_DATE(), INTERVAL 5 DAY),
    Status = 'Active'
WHERE PolicyID = 2;

SET SQL_SAFE_UPDATES = 1;


-- 5. Execute Cursor Procedure

CALL sp_LapsePolicies_Cursor();


-- 6. Verify Cursor Results

SELECT * FROM Policies
ORDER BY PolicyID;

SELECT * FROM PolicyStatusAudit
ORDER BY AuditID;


-- 7. Reset PolicyID 2 for Set-Based Testing

SET SQL_SAFE_UPDATES = 0;

UPDATE Policies
SET Status = 'Active'
WHERE PolicyID = 2;

SET SQL_SAFE_UPDATES = 1;


-- 8. Execute Set-Based Procedure

SET SQL_SAFE_UPDATES = 0;

CALL sp_LapsePolicies_SetBased();

SET SQL_SAFE_UPDATES = 1;


-- 9. Verify Final Results

SELECT * FROM Policies
ORDER BY PolicyID;

SELECT * FROM PolicyStatusAudit
ORDER BY AuditID;