-- ==========================================
-- INSURANCE POLICY RENEWAL
-- File: procedures.sql
-- MySQL 8.0
-- ==========================================

USE InsuranceDB;

-- 1. Create Claims table
CREATE TABLE IF NOT EXISTS Claims (
    ClaimID INT PRIMARY KEY AUTO_INCREMENT,
    PolicyID INT NOT NULL,
    ClaimStatus VARCHAR(30) NOT NULL,
    ClaimAmount DECIMAL(10,2),
    FOREIGN KEY (PolicyID) REFERENCES Policies(PolicyID)
);

-- 2. Create Policy Renewal Audit table
CREATE TABLE IF NOT EXISTS PolicyRenewalAudit (
    AuditID INT PRIMARY KEY AUTO_INCREMENT,
    PolicyID INT NOT NULL,
    OldPremium DECIMAL(10,2),
    NewPremium DECIMAL(10,2),
    RenewalDate DATETIME DEFAULT CURRENT_TIMESTAMP,
    ActionDetails VARCHAR(255),
    FOREIGN KEY (PolicyID) REFERENCES Policies(PolicyID)
);

-- 3. Create Agent Mapping table
CREATE TABLE IF NOT EXISTS PolicyAgents (
    PolicyID INT PRIMARY KEY,
    AgentID INT NOT NULL,
    FOREIGN KEY (PolicyID) REFERENCES Policies(PolicyID)
);

-- Sample agent mapping
INSERT IGNORE INTO PolicyAgents (PolicyID, AgentID)
SELECT PolicyID, 101
FROM Policies;


-- 4. Scalar Function: No Claim Discount
DELIMITER //

CREATE FUNCTION fn_PremiumWithNoClaimDiscount(
    p_PolicyID INT
)
RETURNS DECIMAL(10,2)
NOT DETERMINISTIC
READS SQL DATA
BEGIN
    DECLARE v_Premium DECIMAL(10,2);
    DECLARE v_ClaimCount INT DEFAULT 0;

    SELECT Premium
    INTO v_Premium
    FROM Policies
    WHERE PolicyID = p_PolicyID;

    SELECT COUNT(*)
    INTO v_ClaimCount
    FROM Claims
    WHERE PolicyID = p_PolicyID;

    IF v_ClaimCount = 0 THEN
        RETURN v_Premium * 0.90;
    ELSE
        RETURN v_Premium;
    END IF;
END//


-- 5. Stored Procedure: Renew Policy
CREATE PROCEDURE usp_RenewPolicy(
    IN p_PolicyID INT
)
BEGIN
    DECLARE v_Status VARCHAR(20);
    DECLARE v_OldPremium DECIMAL(10,2);
    DECLARE v_NewPremium DECIMAL(10,2);
    DECLARE v_PendingClaims INT DEFAULT 0;
    DECLARE v_Exists INT DEFAULT 0;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    -- Check whether policy exists and lock its row
    SELECT COUNT(*)
    INTO v_Exists
    FROM Policies
    WHERE PolicyID = p_PolicyID;

    IF v_Exists = 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Policy does not exist';
    END IF;

    SELECT Status, Premium
    INTO v_Status, v_OldPremium
    FROM Policies
    WHERE PolicyID = p_PolicyID
    FOR UPDATE;

    -- Validate active policy
    IF v_Status <> 'Active' THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Policy is not active';
    END IF;

    -- Check pending claims
    SELECT COUNT(*)
    INTO v_PendingClaims
    FROM Claims
    WHERE PolicyID = p_PolicyID
      AND ClaimStatus = 'Pending';

    IF v_PendingClaims > 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Policy has pending claims';
    END IF;

    -- Calculate renewed premium
    SET v_NewPremium =
        fn_PremiumWithNoClaimDiscount(p_PolicyID);

    -- Update policy
    UPDATE Policies
    SET Premium = v_NewPremium,
        RenewalDate = DATE_ADD(RenewalDate, INTERVAL 1 YEAR)
    WHERE PolicyID = p_PolicyID;

    -- Insert audit record
    INSERT INTO PolicyRenewalAudit
    (PolicyID, OldPremium, NewPremium, ActionDetails)
    VALUES
    (p_PolicyID, v_OldPremium, v_NewPremium,
     'Policy renewed successfully');

    COMMIT;

    SELECT
        p_PolicyID AS PolicyID,
        v_OldPremium AS OldPremium,
        v_NewPremium AS NewPremium,
        'Renewed Successfully' AS Message;
END//


-- 6. Stored Procedure: Renewal Quotes for an Agent
CREATE PROCEDURE sp_AgentRenewalQuotes(
    IN p_AgentID INT
)
BEGIN
    SELECT
        p.PolicyID,
        c.CustomerName,
        p.PolicyType,
        p.Premium AS CurrentPremium,
        fn_PremiumWithNoClaimDiscount(p.PolicyID)
            AS RenewalQuote,
        p.RenewalDate
    FROM Policies p
    INNER JOIN Customers c
        ON p.CustomerID = c.CustomerID
    INNER JOIN PolicyAgents pa
        ON p.PolicyID = pa.PolicyID
    WHERE pa.AgentID = p_AgentID
      AND p.Status = 'Active';
END//

DELIMITER ;


-- 7. Test the scalar function
SELECT
    PolicyID,
    Premium,
    fn_PremiumWithNoClaimDiscount(PolicyID)
        AS DiscountedPremium
FROM Policies;


-- 8. Test policy renewal
CALL usp_RenewPolicy(1);


-- 9. Test agent renewal quotes
CALL sp_AgentRenewalQuotes(101);


-- 10. Verify audit records
SELECT * FROM PolicyRenewalAudit;