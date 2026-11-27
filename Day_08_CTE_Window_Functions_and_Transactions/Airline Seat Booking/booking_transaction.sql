-- =====================================================
-- AIRLINE BOOKING SYSTEM
-- TRANSACTIONS, ISOLATION LEVELS, RANKING, CTE & REVENUE
-- =====================================================

CREATE DATABASE IF NOT EXISTS AirlineDB;
USE AirlineDB;

-- =====================================================
-- 1. CREATE TABLES
-- =====================================================

DROP TABLE IF EXISTS Bookings;
DROP TABLE IF EXISTS Seats;

CREATE TABLE Seats (
    SeatID INT PRIMARY KEY,
    FlightID INT NOT NULL,
    SeatNumber VARCHAR(10) NOT NULL,
    SeatStatus VARCHAR(20) DEFAULT 'AVAILABLE'
) ENGINE=InnoDB;

CREATE TABLE Bookings (
    BookingID INT AUTO_INCREMENT PRIMARY KEY,
    PassengerName VARCHAR(100) NOT NULL,
    FlightID INT NOT NULL,
    SeatID INT NOT NULL,
    Fare DECIMAL(10,2) NOT NULL,
    BookingDate TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    UNIQUE KEY unique_seat_booking (SeatID)
) ENGINE=InnoDB;

-- =====================================================
-- 2. INSERT SAMPLE SEATS
-- =====================================================

INSERT INTO Seats VALUES
(101, 1001, 'A1', 'AVAILABLE'),
(102, 1001, 'A2', 'AVAILABLE'),
(103, 1001, 'A3', 'AVAILABLE'),
(104, 1002, 'B1', 'AVAILABLE'),
(105, 1002, 'B2', 'AVAILABLE'),
(106, 1002, 'B3', 'AVAILABLE');

SELECT * FROM Seats;

-- =====================================================
-- 3. BOOKING TRANSACTION WITH ERROR HANDLING
-- =====================================================

DELIMITER //

CREATE PROCEDURE BookSeat(
    IN p_PassengerName VARCHAR(100),
    IN p_FlightID INT,
    IN p_SeatID INT,
    IN p_Fare DECIMAL(10,2)
)
BEGIN
    DECLARE v_Status VARCHAR(20) DEFAULT NULL;

    DECLARE CONTINUE HANDLER FOR NOT FOUND
        SET v_Status = NULL;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    SELECT SeatStatus
    INTO v_Status
    FROM Seats
    WHERE SeatID = p_SeatID
      AND FlightID = p_FlightID
    FOR UPDATE;

    IF v_Status IS NULL THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Seat does not exist';

    ELSEIF v_Status <> 'AVAILABLE' THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Seat is already booked';

    ELSE
        INSERT INTO Bookings
        (PassengerName, FlightID, SeatID, Fare)
        VALUES
        (p_PassengerName, p_FlightID, p_SeatID, p_Fare);

        UPDATE Seats
        SET SeatStatus = 'BOOKED'
        WHERE SeatID = p_SeatID;

        COMMIT;
    END IF;
END //

DELIMITER ;

-- Successful booking
CALL BookSeat('Asha', 1001, 101, 5000);

-- Try booking the same seat again (should fail)
CALL BookSeat('Ravi', 1001, 101, 5000);

SELECT * FROM Seats;
SELECT * FROM Bookings;

-- =====================================================
-- 4. CONCURRENCY TEST
-- RUN THE FOLLOWING IN TWO SEPARATE SQL CONNECTIONS
-- =====================================================

-- SESSION 1:
-- Run these commands first.

-- SET SESSION TRANSACTION ISOLATION LEVEL READ COMMITTED;
-- START TRANSACTION;
-- SELECT * FROM Seats WHERE SeatID = 102 FOR UPDATE;
-- UPDATE Seats SET SeatStatus = 'BOOKED' WHERE SeatID = 102;
-- INSERT INTO Bookings (PassengerName, FlightID, SeatID, Fare)
-- VALUES ('Kumar', 1001, 102, 4500);
-- COMMIT;


-- SESSION 2:
-- Start these commands while Session 1 is still running.

-- SET SESSION TRANSACTION ISOLATION LEVEL READ COMMITTED;
-- START TRANSACTION;
-- SELECT * FROM Seats WHERE SeatID = 102 FOR UPDATE;
-- COMMIT;

-- Session 2 waits until Session 1 commits.
-- After that, it sees the seat as BOOKED.


-- =====================================================
-- 5. SERIALIZABLE ISOLATION TEST
-- RESET SEAT 103 BEFORE TESTING
-- =====================================================

-- Run in Session 1:

-- SET SESSION TRANSACTION ISOLATION LEVEL SERIALIZABLE;
-- START TRANSACTION;
-- SELECT * FROM Seats WHERE SeatID = 103;
-- UPDATE Seats SET SeatStatus = 'BOOKED' WHERE SeatID = 103;
-- INSERT INTO Bookings (PassengerName, FlightID, SeatID, Fare)
-- VALUES ('Priya', 1001, 103, 4800);
-- COMMIT;


-- Run in Session 2 while Session 1 is active:

-- SET SESSION TRANSACTION ISOLATION LEVEL SERIALIZABLE;
-- START TRANSACTION;
-- SELECT * FROM Seats WHERE SeatID = 103;
-- COMMIT;


-- =====================================================
-- 6. INSERT SAMPLE FARE DATA FOR RANKING REPORT
-- =====================================================

CREATE TABLE PassengerFares (
    FareID INT AUTO_INCREMENT PRIMARY KEY,
    PassengerName VARCHAR(100),
    FlightID INT,
    Fare DECIMAL(10,2)
);

INSERT INTO PassengerFares
(PassengerName, FlightID, Fare)
VALUES
('Asha', 1001, 5000),
('Ravi', 1001, 4500),
('Kumar', 1001, 4500),
('Priya', 1001, 4000),
('Arun', 1002, 6000),
('Meena', 1002, 5500),
('Divya', 1002, 5500),
('Rahul', 1002, 5000);

SELECT * FROM PassengerFares;

-- =====================================================
-- 7. RANK AND DENSE_RANK REPORT
-- =====================================================

SELECT
    PassengerName,
    FlightID,
    Fare,

    RANK() OVER (
        PARTITION BY FlightID
        ORDER BY Fare DESC
    ) AS FareRank,

    DENSE_RANK() OVER (
        PARTITION BY FlightID
        ORDER BY Fare DESC
    ) AS DenseFareRank

FROM PassengerFares;

-- =====================================================
-- 8. CTE WITH RUNNING TOTAL REVENUE
-- =====================================================

WITH FareReport AS (
    SELECT
        PassengerName,
        FlightID,
        Fare,

        RANK() OVER (
            PARTITION BY FlightID
            ORDER BY Fare DESC
        ) AS FareRank,

        DENSE_RANK() OVER (
            PARTITION BY FlightID
            ORDER BY Fare DESC
        ) AS DenseFareRank,

        SUM(Fare) OVER (
            PARTITION BY FlightID
            ORDER BY Fare DESC
            ROWS BETWEEN UNBOUNDED PRECEDING
            AND CURRENT ROW
        ) AS RunningRevenue

    FROM PassengerFares
)

SELECT *
FROM FareReport
ORDER BY FlightID, FareRank;

-- =====================================================
-- 9. TOTAL REVENUE PER FLIGHT
-- =====================================================

SELECT
    FlightID,
    SUM(Fare) AS TotalRevenue
FROM PassengerFares
GROUP BY FlightID
ORDER BY FlightID;

-- =====================================================
-- 10. FINAL TABLE VERIFICATION
-- =====================================================

SELECT * FROM Seats;
SELECT * FROM Bookings;
SELECT * FROM PassengerFares;