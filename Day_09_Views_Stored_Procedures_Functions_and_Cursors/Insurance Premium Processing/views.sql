USE InsuranceDB;

-- View: Policies due for renewal within the next 30 days
CREATE OR REPLACE VIEW vw_policy_due AS
SELECT
    p.PolicyID,
    c.CustomerID,
    c.CustomerName,
    c.City,
    p.PolicyType,
    p.RenewalDate,
    p.Premium,
    p.Status AS PolicyStatus
FROM Policies p
INNER JOIN Customers c
    ON p.CustomerID = c.CustomerID
WHERE p.RenewalDate >= CURRENT_DATE()
  AND p.RenewalDate < DATE_ADD(CURRENT_DATE(), INTERVAL 31 DAY);

-- Display policies due for renewal
SELECT *
FROM vw_policy_due
ORDER BY RenewalDate, PolicyID;