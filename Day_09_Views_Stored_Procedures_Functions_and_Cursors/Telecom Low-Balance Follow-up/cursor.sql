-- ==========================================
-- TELECOM PREPAID SUBSCRIBER NOTIFICATION
-- File: cursor.sql
-- MySQL 8.0
-- ==========================================

USE TelecomDB;

-- 1. Create Notification Log Table

CREATE TABLE IF NOT EXISTS NotificationLog (
    NotificationID INT PRIMARY KEY AUTO_INCREMENT,
    SubscriberID INT NOT NULL,
    Message VARCHAR(255),
    NotificationDate DATETIME DEFAULT CURRENT_TIMESTAMP,
    IsRead BOOLEAN DEFAULT FALSE,
    FOREIGN KEY (SubscriberID)
        REFERENCES Subscribers(SubscriberID)
);


-- 2. Create Execution Time Comparison Table

CREATE TABLE IF NOT EXISTS ExecutionTimeComparison (
    TestID INT PRIMARY KEY AUTO_INCREMENT,
    MethodName VARCHAR(50),
    ExecutionTimeMs DECIMAL(12,3),
    ExecutionDate DATETIME DEFAULT CURRENT_TIMESTAMP
);


DELIMITER //

-- 3. Cursor-Based Notification Procedure

DROP PROCEDURE IF EXISTS sp_NotifyLowBalance_Cursor//

CREATE PROCEDURE sp_NotifyLowBalance_Cursor()
BEGIN
    DECLARE v_Done INT DEFAULT 0;
    DECLARE v_SubscriberID INT;
    DECLARE v_Balance DECIMAL(10,2);

    DECLARE start_time DATETIME(6);
    DECLARE end_time DATETIME(6);

    DECLARE subscriber_cursor CURSOR FOR
        SELECT SubscriberID, Balance
        FROM Subscribers
        WHERE SubscriberType = 'Prepaid'
          AND Status = 'Active'
          AND Balance < 50;

    DECLARE CONTINUE HANDLER FOR NOT FOUND
        SET v_Done = 1;

    SET start_time = NOW(6);

    OPEN subscriber_cursor;

    notification_loop: LOOP

        FETCH subscriber_cursor
        INTO v_SubscriberID, v_Balance;

        IF v_Done = 1 THEN
            LEAVE notification_loop;
        END IF;

        INSERT INTO NotificationLog
        (SubscriberID, Message, IsRead)
        VALUES
        (
            v_SubscriberID,
            CONCAT(
                'Your prepaid balance is low: ',
                v_Balance,
                '. Please recharge soon.'
            ),
            FALSE
        );

    END LOOP;

    CLOSE subscriber_cursor;

    SET end_time = NOW(6);

    INSERT INTO ExecutionTimeComparison
    (MethodName, ExecutionTimeMs)
    VALUES
    (
        'Cursor-Based',
        TIMESTAMPDIFF(MICROSECOND, start_time, end_time) / 1000
    );

END//


-- 4. Set-Based Notification Procedure

DROP PROCEDURE IF EXISTS sp_NotifyLowBalance_SetBased//

CREATE PROCEDURE sp_NotifyLowBalance_SetBased()
BEGIN
    DECLARE start_time DATETIME(6);
    DECLARE end_time DATETIME(6);

    SET start_time = NOW(6);

    INSERT INTO NotificationLog
    (SubscriberID, Message, IsRead)
    SELECT
        SubscriberID,
        CONCAT(
            'Your prepaid balance is low: ',
            Balance,
            '. Please recharge soon.'
        ),
        FALSE
    FROM Subscribers
    WHERE SubscriberType = 'Prepaid'
      AND Status = 'Active'
      AND Balance < 50;

    SET end_time = NOW(6);

    INSERT INTO ExecutionTimeComparison
    (MethodName, ExecutionTimeMs)
    VALUES
    (
        'Set-Based',
        TIMESTAMPDIFF(MICROSECOND, start_time, end_time) / 1000
    );

END//

DELIMITER ;


-- 5. Execute Cursor-Based Approach

CALL sp_NotifyLowBalance_Cursor();


-- 6. Execute Set-Based Approach

CALL sp_NotifyLowBalance_SetBased();


-- 7. Display Notification Records

SELECT
    n.NotificationID,
    s.SubscriberName,
    s.MobileNumber,
    s.Balance,
    n.Message,
    n.NotificationDate,
    n.IsRead
FROM NotificationLog n
JOIN Subscribers s
    ON n.SubscriberID = s.SubscriberID
ORDER BY n.NotificationID;


-- 8. Compare Execution Times

SELECT
    MethodName,
    ExecutionTimeMs,
    ExecutionDate
FROM ExecutionTimeComparison
ORDER BY TestID;


-- 9. Display Average Execution Time

SELECT
    MethodName,
    ROUND(AVG(ExecutionTimeMs), 3) AS AverageTimeMs
FROM ExecutionTimeComparison
GROUP BY MethodName;