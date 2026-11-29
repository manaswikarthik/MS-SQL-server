-- ==========================================
-- TELECOM PREPAID SUBSCRIBER NOTIFICATION
-- File: procedures.sql
-- MySQL 8.0
-- ==========================================

USE TelecomDB;

DELIMITER //

-- 1. Function: Calculate Remaining Validity Days

DROP FUNCTION IF EXISTS fn_ValidityDaysLeft//

CREATE FUNCTION fn_ValidityDaysLeft(
    p_SubscriberID INT
)
RETURNS INT
NOT DETERMINISTIC
READS SQL DATA
BEGIN
    DECLARE v_ValidityDate DATE;

    SELECT ValidityEndDate
    INTO v_ValidityDate
    FROM Subscribers
    WHERE SubscriberID = p_SubscriberID;

    IF v_ValidityDate IS NULL THEN
        RETURN 0;
    END IF;

    RETURN GREATEST(
        DATEDIFF(v_ValidityDate, CURRENT_DATE()),
        0
    );
END//


-- 2. Procedure: Recharge Subscriber

DROP PROCEDURE IF EXISTS usp_Recharge//

CREATE PROCEDURE usp_Recharge(
    IN p_SubscriberID INT,
    IN p_PlanID INT,
    IN p_Amount DECIMAL(10,2),
    OUT p_NewBalance DECIMAL(10,2)
)
BEGIN
    DECLARE v_Balance DECIMAL(10,2);
    DECLARE v_PlanAmount DECIMAL(10,2);
    DECLARE v_ValidityDays INT;
    DECLARE v_SubscriberType VARCHAR(20);
    DECLARE v_SubscriberStatus VARCHAR(20);
    DECLARE v_PlanStatus VARCHAR(20);
    DECLARE v_PlanExists INT DEFAULT 0;
    DECLARE v_SubscriberExists INT DEFAULT 0;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SET p_NewBalance = NULL;
        RESIGNAL;
    END;

    SET p_NewBalance = NULL;

    START TRANSACTION;

    -- Validate recharge amount
    IF p_Amount <= 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Recharge amount must be greater than zero';
    END IF;

    -- Check subscriber existence
    SELECT COUNT(*)
    INTO v_SubscriberExists
    FROM Subscribers
    WHERE SubscriberID = p_SubscriberID;

    IF v_SubscriberExists = 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Subscriber does not exist';
    END IF;

    -- Lock subscriber record
    SELECT Balance, SubscriberType, Status
    INTO v_Balance, v_SubscriberType, v_SubscriberStatus
    FROM Subscribers
    WHERE SubscriberID = p_SubscriberID
    FOR UPDATE;

    IF v_SubscriberType <> 'Prepaid'
       OR v_SubscriberStatus <> 'Active' THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Subscriber is not an active prepaid user';
    END IF;

    -- Validate plan existence
    SELECT COUNT(*)
    INTO v_PlanExists
    FROM RechargePlans
    WHERE PlanID = p_PlanID;

    IF v_PlanExists = 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Recharge plan does not exist';
    END IF;

    SELECT Amount, ValidityDays, Status
    INTO v_PlanAmount, v_ValidityDays, v_PlanStatus
    FROM RechargePlans
    WHERE PlanID = p_PlanID
    FOR UPDATE;

    IF v_PlanStatus <> 'Active' THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Recharge plan is inactive';
    END IF;

    -- Validate amount against selected plan
    IF p_Amount <> v_PlanAmount THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Recharge amount does not match plan amount';
    END IF;

    -- Calculate new balance
    SET p_NewBalance = v_Balance + p_Amount;

    -- Update subscriber balance and validity
    UPDATE Subscribers
    SET Balance = p_NewBalance,
        ValidityEndDate = DATE_ADD(
            GREATEST(
                COALESCE(ValidityEndDate, CURRENT_DATE()),
                CURRENT_DATE()
            ),
            INTERVAL v_ValidityDays DAY
        )
    WHERE SubscriberID = p_SubscriberID;

    -- Insert recharge history
    INSERT INTO RechargeHistory
    (
        SubscriberID,
        PlanID,
        RechargeAmount,
        NewBalance
    )
    VALUES
    (
        p_SubscriberID,
        p_PlanID,
        p_Amount,
        p_NewBalance
    );

    COMMIT;

END//


-- 3. Procedure: Last Five Recharges of Subscriber

DROP PROCEDURE IF EXISTS sp_LastFiveRecharges//

CREATE PROCEDURE sp_LastFiveRecharges(
    IN p_SubscriberID INT
)
BEGIN
    SELECT
        RechargeID,
        SubscriberID,
        PlanID,
        RechargeAmount,
        RechargeDate,
        NewBalance
    FROM RechargeHistory
    WHERE SubscriberID = p_SubscriberID
    ORDER BY RechargeDate DESC, RechargeID DESC
    LIMIT 5;
END//

DELIMITER ;


-- 4. Test Validity Function

SELECT
    SubscriberID,
    SubscriberName,
    ValidityEndDate,
    fn_ValidityDaysLeft(SubscriberID) AS ValidityDaysLeft
FROM Subscribers
WHERE SubscriberType = 'Prepaid';


-- 5. Test Recharge Procedure

SET @NewBalance = NULL;

CALL usp_Recharge(
    101,
    1,
    99.00,
    @NewBalance
);

SELECT @NewBalance AS UpdatedBalance;


-- 6. Test Last Five Recharges

CALL sp_LastFiveRecharges(101);


-- 7. Verify Recharge History

SELECT *
FROM RechargeHistory
ORDER BY RechargeDate DESC;