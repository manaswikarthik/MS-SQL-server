USE RetailDB;

-- ==========================================
-- TASK 1: CREATE ORDER FOLLOW-UP TABLE
-- ==========================================

CREATE TABLE IF NOT EXISTS OrderFollowUp (
    FollowUpID INT AUTO_INCREMENT PRIMARY KEY,
    OrderID INT NOT NULL,
    FollowUpDate DATETIME DEFAULT CURRENT_TIMESTAMP,
    Note VARCHAR(250),
    FOREIGN KEY (OrderID) REFERENCES Orders(OrderID)
);


-- ==========================================
-- TASK 2: CURSOR-BASED PROCEDURE
-- Find pending orders older than 3 days
-- ==========================================

DROP PROCEDURE IF EXISTS sp_CreateFollowUps_Cursor;

DELIMITER //

CREATE PROCEDURE sp_CreateFollowUps_Cursor()
BEGIN
    DECLARE v_OrderID INT;
    DECLARE done INT DEFAULT 0;

    -- Declare cursor
    DECLARE order_cursor CURSOR FOR
        SELECT OrderID
        FROM Orders
        WHERE OrderStatus = 'Pending'
          AND OrderDate < NOW() - INTERVAL 3 DAY;

    -- Handler when no more records exist
    DECLARE CONTINUE HANDLER FOR NOT FOUND
        SET done = 1;

    OPEN order_cursor;

    read_loop: LOOP

        FETCH order_cursor INTO v_OrderID;

        IF done = 1 THEN
            LEAVE read_loop;
        END IF;

        -- Insert follow-up if not already present
        IF NOT EXISTS (
            SELECT 1
            FROM OrderFollowUp
            WHERE OrderID = v_OrderID
              AND Note = 'Pending for more than three days'
        ) THEN

            INSERT INTO OrderFollowUp(OrderID, Note)
            VALUES (
                v_OrderID,
                'Pending for more than three days'
            );

        END IF;

    END LOOP;

    CLOSE order_cursor;

END //

DELIMITER ;


-- ==========================================
-- TASK 3: SET-BASED APPROACH
-- Without using cursor
-- ==========================================

DROP PROCEDURE IF EXISTS sp_CreateFollowUps_SetBased;

DELIMITER //

CREATE PROCEDURE sp_CreateFollowUps_SetBased()
BEGIN

    INSERT INTO OrderFollowUp(OrderID, Note)

    SELECT
        o.OrderID,
        'Pending for more than three days'

    FROM Orders o

    WHERE o.OrderStatus = 'Pending'

      AND o.OrderDate < NOW() - INTERVAL 3 DAY

      AND NOT EXISTS (
          SELECT 1
          FROM OrderFollowUp f
          WHERE f.OrderID = o.OrderID
            AND f.Note = 'Pending for more than three days'
      );

END //

DELIMITER ;


-- ==========================================
-- TASK 4: EXECUTE CURSOR PROCEDURE
-- ==========================================

CALL sp_CreateFollowUps_Cursor();


-- ==========================================
-- TASK 5: VIEW FOLLOW-UP RECORDS
-- ==========================================

SELECT * FROM OrderFollowUp;


-- ==========================================
-- TASK 6: EXECUTE SET-BASED PROCEDURE
-- ==========================================

CALL sp_CreateFollowUps_SetBased();


-- ==========================================
-- TASK 7: VERIFY FINAL RESULTS
-- ==========================================

SELECT * FROM OrderFollowUp;