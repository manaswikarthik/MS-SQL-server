
-- ==========================================
-- ONLINE RETAIL STOCK RESERVATION SYSTEM
-- ==========================================

CREATE DATABASE IF NOT EXISTS RetailDB;
USE RetailDB;

-- ==========================================
-- 1. CREATE TABLES
-- ==========================================

DROP TABLE IF EXISTS OrderLines;
DROP TABLE IF EXISTS Orders;
DROP TABLE IF EXISTS Products;
DROP TABLE IF EXISTS Categories;

CREATE TABLE Categories (
    CategoryID INT PRIMARY KEY,
    CategoryName VARCHAR(100)
) ENGINE=InnoDB;

CREATE TABLE Products (
    ProductID INT PRIMARY KEY,
    ProductName VARCHAR(100),
    CategoryID INT,
    Stock INT NOT NULL,
    Price DECIMAL(10,2),
    FOREIGN KEY (CategoryID) REFERENCES Categories(CategoryID)
) ENGINE=InnoDB;

CREATE TABLE Orders (
    OrderID INT AUTO_INCREMENT PRIMARY KEY,
    CustomerName VARCHAR(100),
    OrderDate DATETIME DEFAULT CURRENT_TIMESTAMP,
    OrderStatus VARCHAR(30)
) ENGINE=InnoDB;

CREATE TABLE OrderLines (
    OrderLineID INT AUTO_INCREMENT PRIMARY KEY,
    OrderID INT,
    ProductID INT,
    Quantity INT,
    UnitPrice DECIMAL(10,2),
    FOREIGN KEY (OrderID) REFERENCES Orders(OrderID),
    FOREIGN KEY (ProductID) REFERENCES Products(ProductID)
) ENGINE=InnoDB;

-- ==========================================
-- 2. INSERT SAMPLE DATA
-- ==========================================

INSERT INTO Categories VALUES
(1, 'Electronics'),
(2, 'Clothing'),
(3, 'Accessories');

INSERT INTO Products VALUES
(101, 'Laptop', 1, 20, 50000),
(102, 'Mobile', 1, 30, 20000),
(103, 'Headphones', 1, 10, 2000),
(104, 'Shirt', 2, 50, 1000),
(105, 'Jeans', 2, 25, 1500),
(106, 'Watch', 3, 15, 3000),
(107, 'Bag', 3, 40, 1200);

SELECT * FROM Categories;
SELECT * FROM Products;

-- ==========================================
-- 3. STOCK RESERVATION TRANSACTION
-- ==========================================

DELIMITER //

CREATE PROCEDURE ReserveStock(
    IN p_CustomerName VARCHAR(100),
    IN p_ProductID INT,
    IN p_Quantity INT
)
BEGIN
    DECLARE v_Stock INT;
    DECLARE v_Price DECIMAL(10,2);
    DECLARE v_OrderID INT;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    -- Lock product row
    SELECT Stock, Price
    INTO v_Stock, v_Price
    FROM Products
    WHERE ProductID = p_ProductID
    FOR UPDATE;

    -- Validate quantity
    IF p_Quantity <= 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Quantity must be greater than zero';
    END IF;

    -- Check stock availability
    IF v_Stock < p_Quantity THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Insufficient stock. Transaction rolled back';
    END IF;

    -- Decrement stock
    UPDATE Products
    SET Stock = Stock - p_Quantity
    WHERE ProductID = p_ProductID;

    -- Insert order
    INSERT INTO Orders
    (CustomerName, OrderStatus)
    VALUES
    (p_CustomerName, 'CONFIRMED');

    SET v_OrderID = LAST_INSERT_ID();

    -- Insert order line
    INSERT INTO OrderLines
    (OrderID, ProductID, Quantity, UnitPrice)
    VALUES
    (v_OrderID, p_ProductID, p_Quantity, v_Price);

    COMMIT;

    SELECT 'Order placed successfully' AS Result,
           v_OrderID AS OrderID;

END //

DELIMITER ;

-- ==========================================
-- 4. SUCCESSFUL TRANSACTION
-- ==========================================

CALL ReserveStock('Asha', 101, 2);

-- ==========================================
-- 5. INSUFFICIENT STOCK ROLLBACK TEST
-- ==========================================

-- Product 103 has only 10 units.
-- Requesting 100 units should fail.

CALL ReserveStock('Ravi', 103, 100);

-- ==========================================
-- 6. VERIFY TRANSACTION RESULTS
-- ==========================================

SELECT * FROM Products;

SELECT * FROM Orders;

SELECT * FROM OrderLines;

-- Expected:
-- Asha's order should exist.
-- Ravi's order should not exist.
-- Product 103 stock should remain 10.
