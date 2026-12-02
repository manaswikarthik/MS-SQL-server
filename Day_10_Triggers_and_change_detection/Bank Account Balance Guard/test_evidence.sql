/*
Test evidence script - SQL Server / T-SQL
Assumes dbo.accounts and dbo.account_transaction match the schema in triggers.sql.
Uses a transaction so sample data and audit rows are rolled back at the end.
Change final ROLLBACK to COMMIT only if you want to retain test data/evidence.
*/

-- Ensure five test accounts exist.
IF NOT EXISTS (SELECT 1 FROM dbo.accounts WHERE account_id = 98001)
    INSERT INTO dbo.accounts(account_id, account_type, balance) VALUES (98001, 'SAVINGS', 1000.00);
IF NOT EXISTS (SELECT 1 FROM dbo.accounts WHERE account_id = 98002)
    INSERT INTO dbo.accounts(account_id, account_type, balance) VALUES (98002, 'SAVINGS', 1000.00);
IF NOT EXISTS (SELECT 1 FROM dbo.accounts WHERE account_id = 98003)
    INSERT INTO dbo.accounts(account_id, account_type, balance) VALUES (98003, 'SAVINGS', 1000.00);
IF NOT EXISTS (SELECT 1 FROM dbo.accounts WHERE account_id = 98004)
    INSERT INTO dbo.accounts(account_id, account_type, balance) VALUES (98004, 'SAVINGS', 1000.00);
IF NOT EXISTS (SELECT 1 FROM dbo.accounts WHERE account_id = 98005)
    INSERT INTO dbo.accounts(account_id, account_type, balance) VALUES (98005, 'SAVINGS', 1000.00);
GO

BEGIN TRANSACTION;

PRINT 'TEST 1: Insert transaction - should create INSERT audit row';
INSERT INTO dbo.account_transaction
    (transaction_id, account_id, amount, transaction_type, transaction_date)
VALUES
    (98101, 98001, 100.00, 'DEPOSIT', SYSUTCDATETIME());

PRINT 'TEST 2: Update transaction - should create UPDATE audit row';
UPDATE dbo.account_transaction
SET amount = 125.00
WHERE transaction_id = 98101;

PRINT 'TEST 3: Delete transaction - should create DELETE audit row';
DELETE FROM dbo.account_transaction
WHERE transaction_id = 98101;

SELECT *
FROM dbo.account_transaction_audit
WHERE transaction_id = 98101
ORDER BY audit_id;

PRINT 'TEST 4: Batch update five savings accounts; one proposed balance is negative.';
BEGIN TRY
    UPDATE dbo.vw_accounts
    SET balance = CASE account_id
        WHEN 98001 THEN 1100.00
        WHEN 98002 THEN 1200.00
        WHEN 98003 THEN -50.00  -- violating row
        WHEN 98004 THEN 1300.00
        WHEN 98005 THEN 1400.00
    END
    WHERE account_id BETWEEN 98001 AND 98005;

    PRINT 'Unexpected: batch update succeeded.';
END TRY
BEGIN CATCH
    SELECT ERROR_NUMBER() AS error_number,
           ERROR_MESSAGE() AS error_message;
END CATCH;

PRINT 'TEST 5: Verify all five balances remain unchanged (1000.00).';
SELECT account_id, account_type, balance
FROM dbo.accounts
WHERE account_id BETWEEN 98001 AND 98005
ORDER BY account_id;

PRINT 'TEST 6: Show audit events for insert/update/delete.';
SELECT *
FROM dbo.account_transaction_audit
ORDER BY audit_id DESC;

ROLLBACK TRANSACTION;
-- Use COMMIT instead of ROLLBACK if you want to retain the test data and evidence.
