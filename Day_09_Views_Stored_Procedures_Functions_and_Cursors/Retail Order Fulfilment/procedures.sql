
USE RetailDB;

-- ==========================================
-- TASK 1: CREATE SCALAR FUNCTION
-- Calculate Order Total Including 18% Tax
-- ==========================================

DELIMITER //

CREATE FUNCTION fn_OrderTotalWithTax(p_OrderID INT)
RETURNS DECIMAL(10,2)
DETERMINISTIC
READS SQL DATA
BEGIN
    DECLARE v_Total DECIMAL(10,2);

    SELECT COALESCE(SUM(Quantity * UnitPrice), 0) * 1.18
    INTO v_Total
    FROM OrderLines
    WHERE OrderID = p_OrderID;

    RETURN v_Total;
END //

DELIMITER ;


-- ==========================================
-- TASK 2: CUSTOMER ORDERS
-- MySQL equivalent of inline TVF
-- ==========================================

DELIMITER //

CREATE PROCEDURE sp_CustomerOrders(
    IN p_CustomerName VARCHAR(100)
)
BEGIN
    SELECT
        o.OrderID,
        o.CustomerName,
        o.OrderDate,
        o.OrderStatus,
        COUNT(ol.OrderLineID) AS LineCount,
        COALESCE(SUM(ol.Quantity * ol.UnitPrice), 0) AS Subtotal
    FROM Orders o
    LEFT JOIN OrderLines ol
        ON o.OrderID = ol.OrderID
    WHERE o.CustomerName = p_CustomerName
    GROUP BY
        o.OrderID,
        o.CustomerName,
        o.OrderDate,
        o.OrderStatus;
END //

DELIMITER ;


-- ==========================================
-- TASK 3: PLACE ORDER PROCEDURE
-- Input Parameters + OUTPUT Parameter
-- ==========================================

DELIMITER //

CREATE PROCEDURE usp_PlaceOrder(
    IN p_CustomerName VARCHAR(100),
    IN p_ProductID INT,
    IN p_Quantity INT,
    OUT p_OrderNumber INT
)
BEGIN
    DECLARE v_Stock INT;
    DECLARE v_Price DECIMAL(10,2);

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SET p_OrderNumber = NULL;
        RESIGNAL;
    END;

    SET p_OrderNumber = NULL;

    START TRANSACTION;

    -- Validate quantity
    IF p_Quantity <= 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Quantity must be greater than zero';
    END IF;

    -- Check product stock and lock row
    SELECT Stock, Price
    INTO v_Stock, v_Price
    FROM Products
    WHERE ProductID = p_ProductID
    FOR UPDATE;

    -- Validate stock
    IF v_Stock < p_Quantity THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Insufficient stock';
    END IF;

    -- Insert order
    INSERT INTO Orders(
        CustomerName,
        OrderDate,
        OrderStatus
    )
    VALUES(
        p_CustomerName,
        NOW(),
        'Pending'
    );

    SET p_OrderNumber = LAST_INSERT_ID();

    -- Insert order line
    INSERT INTO OrderLines(
        OrderID,
        ProductID,
        Quantity,
        UnitPrice
    )
    VALUES(
        p_OrderNumber,
        p_ProductID,
        p_Quantity,
        v_Price
    );

    -- Update stock
    UPDATE Products
    SET Stock = Stock - p_Quantity
    WHERE ProductID = p_ProductID;

    COMMIT;

END //

DELIMITER ;


-- ==========================================
-- TASK 4: TEST FUNCTIONS AND PROCEDURES
-- ==========================================

-- Test scalar function
SELECT fn_OrderTotalWithTax(1) AS TotalWithTax;

-- Test customer orders procedure
CALL sp_CustomerOrders('Ananya');

-- Test place order procedure
SET @NewOrderID = 0;

CALL usp_PlaceOrder(
    'Ananya',
    1,
    2,
    @NewOrderID
);

SELECT @NewOrderID AS GeneratedOrderNumber;
