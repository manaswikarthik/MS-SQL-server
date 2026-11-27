
USE RetailDB;

-- ==========================================
-- 1. CORRELATED SUBQUERY
-- Products with stock below category average
-- ==========================================

SELECT
    P.ProductID,
    P.ProductName,
    P.CategoryID,
    P.Stock
FROM Products P
WHERE P.Stock < (
    SELECT AVG(P2.Stock)
    FROM Products P2
    WHERE P2.CategoryID = P.CategoryID
);

-- ==========================================
-- 2. CTE AND ROW_NUMBER
-- Rank products by sales within category
-- ==========================================

WITH ProductSales AS (
    SELECT
        P.ProductID,
        P.ProductName,
        C.CategoryName,
        SUM(OL.Quantity) AS TotalQuantity,
        SUM(OL.Quantity * OL.UnitPrice) AS TotalSales
    FROM Products P
    JOIN Categories C
        ON P.CategoryID = C.CategoryID
    JOIN OrderLines OL
        ON P.ProductID = OL.ProductID
    JOIN Orders O
        ON OL.OrderID = O.OrderID
    GROUP BY
        P.ProductID,
        P.ProductName,
        C.CategoryName
),

RankedProducts AS (
    SELECT
        ProductID,
        ProductName,
        CategoryName,
        TotalQuantity,
        TotalSales,

        ROW_NUMBER() OVER (
            PARTITION BY CategoryName
            ORDER BY TotalSales DESC
        ) AS ProductRank

    FROM ProductSales
)

SELECT *
FROM RankedProducts
WHERE ProductRank <= 3
ORDER BY CategoryName, ProductRank;

-- ==========================================
-- 3. MONTH-ON-MONTH SALES USING LAG AND LEAD
-- ==========================================

WITH MonthlySales AS (
    SELECT
        OL.ProductID,
        P.ProductName,

        DATE_FORMAT(O.OrderDate, '%Y-%m') AS SalesMonth,

        SUM(OL.Quantity * OL.UnitPrice) AS MonthlySales

    FROM OrderLines OL

    JOIN Products P
        ON OL.ProductID = P.ProductID

    JOIN Orders O
        ON OL.OrderID = O.OrderID

    GROUP BY
        OL.ProductID,
        P.ProductName,
        DATE_FORMAT(O.OrderDate, '%Y-%m')
)

SELECT
    ProductID,
    ProductName,
    SalesMonth,
    MonthlySales,

    LAG(MonthlySales) OVER (
        PARTITION BY ProductID
        ORDER BY SalesMonth
    ) AS PreviousMonthSales,

    LEAD(MonthlySales) OVER (
        PARTITION BY ProductID
        ORDER BY SalesMonth
    ) AS NextMonthSales,

    MonthlySales -
    LAG(MonthlySales) OVER (
        PARTITION BY ProductID
        ORDER BY SalesMonth
    ) AS MonthOnMonthChange

FROM MonthlySales

ORDER BY ProductID, SalesMonth;

-- ==========================================
-- 4. VERIFY SALES DATA
-- ==========================================

SELECT
    P.ProductName,
    SUM(OL.Quantity) AS TotalUnitsSold,
    SUM(OL.Quantity * OL.UnitPrice) AS TotalRevenue
FROM Products P
JOIN OrderLines OL
    ON P.ProductID = OL.ProductID
GROUP BY P.ProductID, P.ProductName
ORDER BY TotalRevenue DESC;