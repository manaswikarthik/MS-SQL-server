USE BankDB;

-- Insert Five Sample Accounts
INSERT INTO accounts VALUES
(98001, 'SAVINGS', 1000),
(98002, 'SAVINGS', 1000),
(98003, 'SAVINGS', 1000),
(98004, 'SAVINGS', 1000),
(98005, 'SAVINGS', 1000);

-- TEST 1: INSERT Transaction
INSERT INTO account_transaction VALUES
(98101, 98001, 500, 'DEPOSIT', NOW());

-- TEST 2: UPDATE Transaction
UPDATE account_transaction
SET amount = 600
WHERE transaction_id = 98101;

-- TEST 3: DELETE Transaction
DELETE FROM account_transaction
WHERE transaction_id = 98101;

-- Display Audit Records
SELECT * FROM account_transaction_audit;

-- TEST 4: Batch Update Five Accounts
-- One account has a negative balance.

UPDATE accounts
SET balance = CASE account_id
    WHEN 98001 THEN 1100
    WHEN 98002 THEN 1200
    WHEN 98003 THEN -50
    WHEN 98004 THEN 1300
    WHEN 98005 THEN 1400
END
WHERE account_id BETWEEN 98001 AND 98005;

-- TEST 5: Verify Account Balances
SELECT * FROM accounts;

-- TEST 6: Verify Audit History
SELECT * FROM account_transaction_audit;

-- TEST 7: Display All Triggers
SHOW TRIGGERS;