/*
Bank Account Audit & Fraud Alert System
SQL Server / T-SQL

Assumed base tables:
  dbo.accounts(account_id INT PRIMARY KEY, account_type VARCHAR(20), balance DECIMAL(18,2))
  dbo.account_transaction(transaction_id INT PRIMARY KEY, account_id INT,
                          amount DECIMAL(18,2), transaction_type VARCHAR(20),
                          transaction_date DATETIME2)

Run in the target SQL Server database. This script creates the audit table,
view, and triggers. Adapt column names if your existing schema differs.
*/

IF OBJECT_ID('dbo.account_transaction_audit', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.account_transaction_audit
    (
        audit_id BIGINT IDENTITY(1,1) PRIMARY KEY,
        transaction_id INT NOT NULL,
        account_id INT NULL,
        operation_type VARCHAR(10) NOT NULL,
        old_amount DECIMAL(18,2) NULL,
        new_amount DECIMAL(18,2) NULL,
        old_transaction_type VARCHAR(20) NULL,
        new_transaction_type VARCHAR(20) NULL,
        changed_by SYSNAME NOT NULL,
        changed_at DATETIME2(3) NOT NULL
            CONSTRAINT DF_account_transaction_audit_changed_at
            DEFAULT SYSUTCDATETIME()
    );
END;
GO

IF OBJECT_ID('dbo.vw_accounts', 'V') IS NOT NULL
    DROP VIEW dbo.vw_accounts;
GO

CREATE VIEW dbo.vw_accounts
AS
    SELECT account_id, account_type, balance
    FROM dbo.accounts;
GO

DROP TRIGGER IF EXISTS dbo.trg_account_transaction_audit;
DROP TRIGGER IF EXISTS dbo.trg_vw_accounts_prevent_negative;
GO

/*
AFTER INSERT, UPDATE, DELETE audit trigger.
FULL OUTER JOIN handles inserted-only, deleted-only, and matched rows.
*/
CREATE TRIGGER dbo.trg_account_transaction_audit
ON dbo.account_transaction
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;

    INSERT INTO dbo.account_transaction_audit
    (
        transaction_id, account_id, operation_type,
        old_amount, new_amount,
        old_transaction_type, new_transaction_type,
        changed_by, changed_at
    )
    SELECT
        COALESCE(i.transaction_id, d.transaction_id),
        COALESCE(i.account_id, d.account_id),
        CASE
            WHEN d.transaction_id IS NULL THEN 'INSERT'
            WHEN i.transaction_id IS NULL THEN 'DELETE'
            ELSE 'UPDATE'
        END,
        d.amount,
        i.amount,
        d.transaction_type,
        i.transaction_type,
        ORIGINAL_LOGIN(),
        SYSUTCDATETIME()
    FROM inserted AS i
    FULL OUTER JOIN deleted AS d
        ON i.transaction_id = d.transaction_id;
END;
GO

/*
INSTEAD OF UPDATE trigger on the view.
If any proposed savings balance is negative, THROW rejects the entire
statement before any account rows are changed.
*/
CREATE TRIGGER dbo.trg_vw_accounts_prevent_negative
ON dbo.vw_accounts
INSTEAD OF UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS
    (
        SELECT 1
        FROM inserted AS i
        WHERE i.account_type = 'SAVINGS'
          AND i.balance < 0
    )
    BEGIN
        THROW 51001, 'Update rejected: savings account balance cannot be negative.', 1;
    END;

    UPDATE a
       SET a.account_type = i.account_type,
           a.balance = i.balance
    FROM dbo.accounts AS a
    INNER JOIN inserted AS i
        ON i.account_id = a.account_id;
END;
GO
