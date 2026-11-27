USE AirlineDB;

-- 1. Passenger ranking using RANK and DENSE_RANK

SELECT
    PassengerName,
    FlightID,
    Fare,
    RANK() OVER (
        PARTITION BY FlightID
        ORDER BY Fare DESC
    ) AS FareRank,
    DENSE_RANK() OVER (
        PARTITION BY FlightID
        ORDER BY Fare DESC
    ) AS DenseRank
FROM PassengerFares;


-- 2. CTE with running total revenue

WITH FareReport AS (
    SELECT
        PassengerName,
        FlightID,
        Fare,

        RANK() OVER (
            PARTITION BY FlightID
            ORDER BY Fare DESC
        ) AS FareRank,

        DENSE_RANK() OVER (
            PARTITION BY FlightID
            ORDER BY Fare DESC
        ) AS DenseRank,

        SUM(Fare) OVER (
            PARTITION BY FlightID
            ORDER BY Fare DESC
            ROWS BETWEEN UNBOUNDED PRECEDING
            AND CURRENT ROW
        ) AS RunningRevenue

    FROM PassengerFares
)

SELECT *
FROM FareReport
ORDER BY FlightID, Fare DESC;


-- 3. Total revenue per flight

SELECT
    FlightID,
    SUM(Fare) AS TotalRevenue
FROM PassengerFares
GROUP BY FlightID;