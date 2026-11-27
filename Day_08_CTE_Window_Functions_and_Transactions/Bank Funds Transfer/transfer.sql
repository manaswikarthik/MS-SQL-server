/* ==========================================
   BANK TRANSACTION MANAGEMENT
   ========================================== */

CREATE DATABASE BankDB;
GO

USE BankDB;
GO

/* ==========================================
   1. CREATE TABLES AND INSERT SAMPLE DATA
   ========================================== */

CREATE TABLE Accounts (
    AccountID INT PRIMARY KEY,
    AccountName VARCHAR(50),
    Balance DECIMAL(12,2),
    AccountStatus VARCHAR(20)
);

CREATE TABLE Transactions (
    TransactionID INT IDENTITY(1,1) PRIMARY KEY,
    AccountID INT,
    TransactionType VARCHAR(20),
    Amount DECIMAL(12,2),
    TransactionDate DATETIME DEFAULT GETDATE(),
    BalanceAfter DECIMAL(12,2),
    Description VARCHAR(100),
    FOREIGN KEY (AccountID) REFERENCES Accounts(AccountID)
);

INSERT INTO Accounts VALUES
(101, 'Asha', 10000, 'ACTIVE'),
(102, 'Ravi', 5000, 'ACTIVE'),
(103, 'Kumar', 2000, 'BLOCKED');

SELECT * FROM Accounts;
GO

/* ==========================================
   2. FUNDS TRANSFER WITH ROLLBACK
   ========================================== */

DECLARE @FromAccount INT = 101;
DECLARE @ToAccount INT = 102;
DECLARE @Amount DECIMAL(12,2) = 500;
DECLARE @Balance DECIMAL(12,2);

BEGIN TRY

    BEGIN TRAN;

    SELECT @Balance = Balance
    FROM Accounts WITH (UPDLOCK, HOLDLOCK)
    WHERE AccountID = @FromAccount
      AND AccountStatus = 'ACTIVE';

    IF @Balance IS NULL
        THROW 50001, 'Source account inactive or unavailable', 1;

    IF NOT EXISTS (
        SELECT 1 FROM Accounts
        WHERE AccountID = @ToAccount
          AND AccountStatus = 'ACTIVE'
    )
        THROW 50002, 'Destination account inactive or unavailable', 1;

    IF @Amount <= 0
        THROW 50003, 'Invalid transfer amount', 1;

    IF @Balance < @Amount
        THROW 50004, 'Insufficient balance', 1;

    -- Debit
    UPDATE Accounts
    SET Balance = Balance - @Amount
    WHERE AccountID = @FromAccount;

    -- Deliberate failure after debit
    THROW 50005, 'Intentional failure for rollback demonstration', 1;

    -- Credit
    UPDATE Accounts
    SET Balance = Balance + @Amount
    WHERE AccountID = @ToAccount;

    COMMIT TRAN;

END TRY

BEGIN CATCH

    IF XACT_STATE() <> 0
        ROLLBACK TRAN;

    PRINT 'ERROR: ' + ERROR_MESSAGE();
    PRINT 'TRANSACTION ROLLED BACK';

END CATCH;
GO

-- Verify rollback
SELECT * FROM Accounts;
GO

/* ==========================================
   3. SUCCESSFUL TRANSFER WITH SAVEPOINT
   ========================================== */

DECLARE @From INT = 101;
DECLARE @To INT = 102;
DECLARE @TransferAmount DECIMAL(12,2) = 200;
DECLARE @Fee DECIMAL(12,2) = 10;
DECLARE @Available DECIMAL(12,2);

BEGIN TRY

    BEGIN TRAN;

    SELECT @Available = Balance
    FROM Accounts WITH (UPDLOCK, HOLDLOCK)
    WHERE AccountID = @From
      AND AccountStatus = 'ACTIVE';

    IF @Available IS NULL
        THROW 50010, 'Invalid source account', 1;

    IF NOT EXISTS (
        SELECT 1 FROM Accounts
        WHERE AccountID = @To
          AND AccountStatus = 'ACTIVE'
    )
        THROW 50011, 'Invalid destination account', 1;

    IF @Available < @TransferAmount
        THROW 50012, 'Insufficient balance', 1;

    -- Debit
    UPDATE Accounts
    SET Balance = Balance - @TransferAmount
    WHERE AccountID = @From;

    -- Credit
    UPDATE Accounts
    SET Balance = Balance + @TransferAmount
    WHERE AccountID = @To;

    -- Savepoint
    SAVE TRANSACTION FeeSavepoint;

    BEGIN TRY

        -- Deliberate fee failure
        THROW 50013, 'Fee posting failed', 1;

        UPDATE Accounts
        SET Balance = Balance - @Fee
        WHERE AccountID = @From;

    END TRY

    BEGIN CATCH

        IF XACT_STATE() = 1
            ROLLBACK TRANSACTION FeeSavepoint;

        PRINT 'Fee rolled back; transfer retained';

    END CATCH;

    COMMIT TRAN;

    PRINT 'TRANSFER SUCCESSFUL';

END TRY

BEGIN CATCH

    IF XACT_STATE() <> 0
        ROLLBACK TRAN;

    PRINT ERROR_MESSAGE();

END CATCH;
GO

-- Verify balances
SELECT * FROM Accounts;
GO

/* ==========================================
   4. INSERT SAMPLE TRANSACTIONS
   ========================================== */

INSERT INTO Transactions
(AccountID, TransactionType, Amount, BalanceAfter, Description)
SELECT 101, 'DEBIT', 200, Balance, 'Transfer to Ravi'
FROM Accounts WHERE AccountID = 101;

INSERT INTO Transactions
(AccountID, TransactionType, Amount, BalanceAfter, Description)
SELECT 102, 'CREDIT', 200, Balance, 'Transfer from Asha'
FROM Accounts WHERE AccountID = 102;

INSERT INTO Transactions
(AccountID, TransactionType, Amount, BalanceAfter, Description)
SELECT 101, 'DEBIT', 100, Balance, 'ATM Withdrawal'
FROM Accounts WHERE AccountID = 101;

INSERT INTO Transactions
(AccountID, TransactionType, Amount, BalanceAfter, Description)
SELECT 101, 'CREDIT', 1000, Balance, 'Salary Credit'
FROM Accounts WHERE AccountID = 101;

SELECT * FROM Transactions;
GO

/* ==========================================
   5. MONTHLY STATEMENT USING CTE
      ROW_NUMBER AND LAG
   ========================================== */

DECLARE @AccountID INT = 101;

;WITH MonthlyStatement AS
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
    WHERE AccountID = @AccountID
      AND MONTH(TransactionDate) = MONTH(GETDATE())
      AND YEAR(TransactionDate) = YEAR(GETDATE())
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
GO

/* ==========================================
   6. FINAL ACCOUNT BALANCES
   ========================================== */

SELECT
    AccountID,
    AccountName,
    Balance,
    AccountStatus
FROM Accounts;
GO