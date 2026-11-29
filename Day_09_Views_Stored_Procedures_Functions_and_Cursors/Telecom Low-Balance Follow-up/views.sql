-- ==========================================
-- TELECOM PREPAID SUBSCRIBER NOTIFICATION
-- File: views.sql
-- MySQL 8.0
-- ==========================================

-- 1. Create Database

CREATE DATABASE IF NOT EXISTS TelecomDB;

USE TelecomDB;


-- 2. Create Subscribers Table

CREATE TABLE IF NOT EXISTS Subscribers (
    SubscriberID INT PRIMARY KEY,
    SubscriberName VARCHAR(100) NOT NULL,
    MobileNumber VARCHAR(15) NOT NULL UNIQUE,
    SubscriberType VARCHAR(20) NOT NULL,
    Balance DECIMAL(10,2) DEFAULT 0,
    ValidityEndDate DATE,
    Status VARCHAR(20) DEFAULT 'Active'
);


-- 3. Create Recharge Plans Table

CREATE TABLE IF NOT EXISTS RechargePlans (
    PlanID INT PRIMARY KEY,
    PlanName VARCHAR(100),
    Amount DECIMAL(10,2) NOT NULL,
    ValidityDays INT NOT NULL,
    Status VARCHAR(20) DEFAULT 'Active'
);


-- 4. Create Recharge History Table

CREATE TABLE IF NOT EXISTS RechargeHistory (
    RechargeID INT PRIMARY KEY AUTO_INCREMENT,
    SubscriberID INT NOT NULL,
    PlanID INT NOT NULL,
    RechargeAmount DECIMAL(10,2),
    RechargeDate DATETIME DEFAULT CURRENT_TIMESTAMP,
    NewBalance DECIMAL(10,2),
    FOREIGN KEY (SubscriberID)
        REFERENCES Subscribers(SubscriberID),
    FOREIGN KEY (PlanID)
        REFERENCES RechargePlans(PlanID)
);


-- 5. Insert Sample Subscribers

INSERT IGNORE INTO Subscribers
(SubscriberID, SubscriberName, MobileNumber,
 SubscriberType, Balance, ValidityEndDate, Status)
VALUES
(101, 'Ananya', '9876543210', 'Prepaid', 30.00,
 DATE_ADD(CURRENT_DATE(), INTERVAL 10 DAY), 'Active'),

(102, 'Rahul', '9876543211', 'Prepaid', 150.00,
 DATE_ADD(CURRENT_DATE(), INTERVAL 20 DAY), 'Active'),

(103, 'Priya', '9876543212', 'Prepaid', 45.00,
 DATE_ADD(CURRENT_DATE(), INTERVAL 5 DAY), 'Active'),

(104, 'Arun', '9876543213', 'Postpaid', 500.00,
 DATE_ADD(CURRENT_DATE(), INTERVAL 30 DAY), 'Active'),

(105, 'Divya', '9876543214', 'Prepaid', 20.00,
 DATE_ADD(CURRENT_DATE(), INTERVAL 15 DAY), 'Active'),

(106, 'Karthik', '9876543215', 'Postpaid', 700.00,
 DATE_ADD(CURRENT_DATE(), INTERVAL 25 DAY), 'Active'),

(107, 'Vijay', '9876543216', 'Prepaid', 80.00,
 DATE_ADD(CURRENT_DATE(), INTERVAL 12 DAY), 'Active');


-- 6. Insert Sample Recharge Plans

INSERT IGNORE INTO RechargePlans
(PlanID, PlanName, Amount, ValidityDays, Status)
VALUES
(1, 'Basic Plan', 99.00, 28, 'Active'),
(2, 'Smart Plan', 199.00, 56, 'Active'),
(3, 'Premium Plan', 299.00, 84, 'Active'),
(4, 'Annual Plan', 999.00, 365, 'Active');


-- 7. Insert Sample Recharge History

INSERT INTO RechargeHistory
(SubscriberID, PlanID, RechargeAmount, NewBalance)
SELECT 101, 1, 99.00, 129.00
WHERE NOT EXISTS (
    SELECT 1 FROM RechargeHistory
    WHERE SubscriberID = 101 AND PlanID = 1
);

INSERT INTO RechargeHistory
(SubscriberID, PlanID, RechargeAmount, NewBalance)
SELECT 102, 2, 199.00, 349.00
WHERE NOT EXISTS (
    SELECT 1 FROM RechargeHistory
    WHERE SubscriberID = 102 AND PlanID = 2
);

INSERT INTO RechargeHistory
(SubscriberID, PlanID, RechargeAmount, NewBalance)
SELECT 103, 1, 99.00, 144.00
WHERE NOT EXISTS (
    SELECT 1 FROM RechargeHistory
    WHERE SubscriberID = 103 AND PlanID = 1
);


-- 8. Create Prepaid Subscribers View
-- Postpaid subscribers are hidden by the WHERE condition.

CREATE OR REPLACE VIEW vw_prepaid_subscribers AS
SELECT
    SubscriberID,
    SubscriberName,
    MobileNumber,
    Balance,
    ValidityEndDate,
    Status
FROM Subscribers
WHERE SubscriberType = 'Prepaid';


-- 9. Create Recharge Summary View

CREATE OR REPLACE VIEW vw_recharge_summary AS
SELECT
    s.SubscriberID,
    s.SubscriberName,
    s.MobileNumber,
    COUNT(r.RechargeID) AS TotalRecharges,
    COALESCE(SUM(r.RechargeAmount), 0) AS TotalRechargeAmount,
    MAX(r.RechargeDate) AS LastRechargeDate
FROM Subscribers s
LEFT JOIN RechargeHistory r
    ON s.SubscriberID = r.SubscriberID
WHERE s.SubscriberType = 'Prepaid'
GROUP BY
    s.SubscriberID,
    s.SubscriberName,
    s.MobileNumber;


-- 10. Display Prepaid Subscribers

SELECT *
FROM vw_prepaid_subscribers;


-- 11. Display Recharge Summary

SELECT *
FROM vw_recharge_summary;


-- 12. Verify Views

SHOW FULL TABLES
WHERE Table_type = 'VIEW';