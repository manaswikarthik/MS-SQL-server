USE RetailDB;
GO

/* ==========================================
   TASK 1: CREATE ORDER SUMMARY VIEW
   Hides CostPrice and SupplierID columns
   ========================================== */

CREATE OR ALTER VIEW dbo.vw_order_summary
AS
SELECT
    o.OrderID,
    o.CustomerName,
    o.OrderDate,
    o.OrderStatus,
    COUNT(ol.OrderLineID) AS LineCount,
    SUM(ol.Quantity) AS TotalUnits,
    SUM(ol.Quantity * ol.UnitPrice) AS OrderSubtotal
FROM dbo.Orders AS o
LEFT JOIN dbo.OrderLines AS ol
    ON ol.OrderID = o.OrderID
GROUP BY
    o.OrderID,
    o.CustomerName,
    o.OrderDate,
    o.OrderStatus;
GO


/* ==========================================
   TASK 2: CREATE LOW STOCK VIEW
   Displays products with stock <= 10
   ========================================== */

CREATE OR ALTER VIEW dbo.vw_low_stock
AS
SELECT
    ProductID,
    ProductName,
    Stock,
    Price
FROM dbo.Products
WHERE Stock <= 10;
GO


/* ==========================================
   TASK 3: UPDATABLE VIEW WITH CHECK OPTION
   ========================================== */

CREATE OR ALTER VIEW dbo.vw_low_stock_editable
AS
SELECT
    ProductID,
    ProductName,
    Stock,
    Price
FROM dbo.Products
WHERE Stock <= 10
WITH CHECK OPTION;
GO


/* ==========================================
   TASK 4: DISPLAY VIEW RESULTS
   ========================================== */

SELECT * FROM dbo.vw_order_summary;

SELECT * FROM dbo.vw_low_stock;

SELECT * FROM dbo.vw_low_stock_editable;
GO


/* ==========================================
   TASK 5: DEMONSTRATE UPDATABLE VIEW
   ========================================== */

-- Update stock through the view
UPDATE dbo.vw_low_stock_editable
SET Stock = 8
WHERE ProductID = 1;
GO

-- This update will fail if it changes stock above 10
-- because of WITH CHECK OPTION.

-- UPDATE dbo.vw_low_stock_editable
-- SET Stock = 20
-- WHERE ProductID = 1;
GO