CREATE DATABASE IF NOT EXISTS BankDB;
USE BankDB;

-- Create Accounts Table
CREATE TABLE IF NOT EXISTS accounts (
    account_id INT PRIMARY KEY,
    account_type VARCHAR(20),
    balance DECIMAL(12,2)
);

-- Create Account Transaction Table
CREATE TABLE IF NOT EXISTS account_transaction (
    transaction_id INT PRIMARY KEY,
    account_id INT,
    amount DECIMAL(12,2),
    transaction_type VARCHAR(20),
    transaction_date DATETIME
);

-- Create Audit Table
CREATE TABLE IF NOT EXISTS account_transaction_audit (
    audit_id INT AUTO_INCREMENT PRIMARY KEY,
    transaction_id INT,
    account_id INT,
    operation_type VARCHAR(10),
    old_amount DECIMAL(12,2),
    new_amount DECIMAL(12,2),
    changed_by VARCHAR(100),
    changed_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Drop Existing Triggers
DROP TRIGGER IF EXISTS trg_transaction_insert;
DROP TRIGGER IF EXISTS trg_transaction_update;
DROP TRIGGER IF EXISTS trg_transaction_delete;
DROP TRIGGER IF EXISTS trg_prevent_negative_balance;

DELIMITER $$

-- AFTER INSERT TRIGGER
CREATE TRIGGER trg_transaction_insert
AFTER INSERT ON account_transaction
FOR EACH ROW
BEGIN
    INSERT INTO account_transaction_audit
    (transaction_id, account_id, operation_type,
     new_amount, changed_by)
    VALUES
    (NEW.transaction_id, NEW.account_id, 'INSERT',
     NEW.amount, CURRENT_USER());
END$$

-- AFTER UPDATE TRIGGER
CREATE TRIGGER trg_transaction_update
AFTER UPDATE ON account_transaction
FOR EACH ROW
BEGIN
    INSERT INTO account_transaction_audit
    (transaction_id, account_id, operation_type,
     old_amount, new_amount, changed_by)
    VALUES
    (NEW.transaction_id, NEW.account_id, 'UPDATE',
     OLD.amount, NEW.amount, CURRENT_USER());
END$$

-- AFTER DELETE TRIGGER
CREATE TRIGGER trg_transaction_delete
AFTER DELETE ON account_transaction
FOR EACH ROW
BEGIN
    INSERT INTO account_transaction_audit
    (transaction_id, account_id, operation_type,
     old_amount, changed_by)
    VALUES
    (OLD.transaction_id, OLD.account_id, 'DELETE',
     OLD.amount, CURRENT_USER());
END$$

-- BEFORE UPDATE TRIGGER
CREATE TRIGGER trg_prevent_negative_balance
BEFORE UPDATE ON accounts
FOR EACH ROW
BEGIN
    IF NEW.account_type = 'SAVINGS'
       AND NEW.balance < 0 THEN

        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT =
        'Savings balance cannot be negative!';

    END IF;
END$$

DELIMITER ;

-- Verify Triggers
SHOW TRIGGERS;