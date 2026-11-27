USE BankDB;

-- Monthly Bank Statement using CTE

WITH MonthlyStatement AS
(
    SELECT
        TransactionID,
        AccountID,
        TransactionType,
        Amount,
        TransactionDate,
        BalanceAfter,
        Description
    FROM Transactions
    WHERE AccountID = 101
      AND MONTH(TransactionDate) = MONTH(CURRENT_DATE())
      AND YEAR(TransactionDate) = YEAR(CURRENT_DATE())
),

StatementDetails AS
(
    SELECT
        ROW_NUMBER() OVER (
            ORDER BY TransactionDate, TransactionID
        ) AS RowNumber,

        TransactionID,
        AccountID,
        TransactionType,
        Amount,
        TransactionDate,

        LAG(BalanceAfter) OVER (
            ORDER BY TransactionDate, TransactionID
        ) AS PreviousBalance,

        BalanceAfter AS CurrentBalance,

        Description

    FROM MonthlyStatement
)

SELECT *
FROM StatementDetails
ORDER BY RowNumber;