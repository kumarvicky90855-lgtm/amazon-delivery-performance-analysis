select * from [dbo].[amazon_delivery]

SELECT COUNT(*) AS total_rows, COUNT(DISTINCT Order_ID) AS distinct_orders FROM amazon_delivery;


SELECT TOP 20 * FROM amazon_delivery;

-- For every column, count (a) real NULLs and (b) blank or 'NaN' text, to decide what to clean
            
SELECT v.col AS column_name,
       SUM(CASE WHEN v.val IS NULL THEN 1 ELSE 0 END) AS real_nulls,
       SUM(CASE WHEN LTRIM(RTRIM(v.val)) IN ('', 'NaN', 'nan', 'NULL', 'null') THEN 1 ELSE 0 END) AS blank_or_nan_text
FROM amazon_delivery
CROSS APPLY (VALUES
  ('Order_ID',        CAST(Order_ID AS NVARCHAR(100))),
  ('Agent_Age',       CAST(Agent_Age AS NVARCHAR(100))),
  ('Agent_Rating',    CAST(Agent_Rating AS NVARCHAR(100))),
  ('Store_Latitude',  CAST(Store_Latitude AS NVARCHAR(100))),
  ('Store_Longitude', CAST(Store_Longitude AS NVARCHAR(100))),
  ('Drop_Latitude',   CAST(Drop_Latitude AS NVARCHAR(100))),
  ('Drop_Longitude',  CAST(Drop_Longitude AS NVARCHAR(100))),
  ('Order_Date',      CAST(Order_Date AS NVARCHAR(100))),
  ('Order_Time',      CAST(Order_Time AS NVARCHAR(100))),
  ('Pickup_Time',     CAST(Pickup_Time AS NVARCHAR(100))),
  ('Weather',         CAST(Weather AS NVARCHAR(100))),
  ('Traffic',         CAST(Traffic AS NVARCHAR(100))),
  ('Vehicle',         CAST(Vehicle AS NVARCHAR(100))),
  ('Area',            CAST(Area AS NVARCHAR(100))),
  ('Delivery_Time',   CAST(Delivery_Time AS NVARCHAR(100))),
  ('Category',        CAST(Category AS NVARCHAR(100)))
) v(col, val)
GROUP BY v.col
ORDER BY real_nulls DESC, blank_or_nan_text DESC;

-- Convert 'NaN' / blank text to NULL0
UPDATE amazon_delivery SET Traffic = NULL WHERE LTRIM(RTRIM(Traffic)) IN ('', 'NaN', 'nan');
UPDATE amazon_delivery SET Weather = NULL WHERE LTRIM(RTRIM(Weather)) IN ('', 'NaN', 'nan');


SELECT COUNT(*) AS rows_with_all_three_missing
FROM amazon_delivery
WHERE Order_Time IS NULL AND Traffic IS NULL AND Weather IS NULL;

-------------------------- DATA PROFILING ----------------------------------    

-- nulls in every column
SELECT
  COUNT(*) AS total_rows,
  SUM(CASE WHEN Order_ID      IS NULL THEN 1 ELSE 0 END) AS null_order_id,
  SUM(CASE WHEN Agent_Age     IS NULL THEN 1 ELSE 0 END) AS null_age,
  SUM(CASE WHEN Agent_Rating  IS NULL THEN 1 ELSE 0 END) AS null_rating,
  SUM(CASE WHEN Store_Latitude IS NULL OR Store_Longitude IS NULL OR Drop_Latitude IS NULL OR Drop_Longitude IS NULL THEN 1 ELSE 0 END) AS null_coords,
  SUM(CASE WHEN Order_Date    IS NULL THEN 1 ELSE 0 END) AS null_order_date,
  SUM(CASE WHEN Order_Time    IS NULL THEN 1 ELSE 0 END) AS null_order_time,
  SUM(CASE WHEN Pickup_Time   IS NULL THEN 1 ELSE 0 END) AS null_pickup,
  SUM(CASE WHEN Weather       IS NULL THEN 1 ELSE 0 END) AS null_weather,
  SUM(CASE WHEN Traffic       IS NULL THEN 1 ELSE 0 END) AS null_traffic,
  SUM(CASE WHEN Vehicle       IS NULL THEN 1 ELSE 0 END) AS null_vehicle,
  SUM(CASE WHEN Area          IS NULL THEN 1 ELSE 0 END) AS null_area,
  SUM(CASE WHEN Delivery_Time IS NULL THEN 1 ELSE 0 END) AS null_delivery_time,
  SUM(CASE WHEN Category      IS NULL THEN 1 ELSE 0 END) AS null_category
FROM amazon_delivery;


-- Labels in text columns: [ ] shows extra spaces, e.g. [High ]

SELECT 'Weather' AS col, '[' + Weather + ']' AS val, COUNT(*) AS n FROM amazon_delivery GROUP BY Weather
UNION ALL SELECT 'Traffic', '[' + Traffic + ']', COUNT(*) FROM amazon_delivery GROUP BY Traffic
UNION ALL SELECT 'Vehicle', '[' + Vehicle + ']', COUNT(*) FROM amazon_delivery GROUP BY Vehicle
UNION ALL SELECT 'Area',    '[' + Area    + ']', COUNT(*) FROM amazon_delivery GROUP BY Area
UNION ALL SELECT 'Category','[' + Category+ ']', COUNT(*) FROM amazon_delivery GROUP BY Category
ORDER BY col, n DESC;

-- Duplicate orders: zero (43,739 rows = 43,739 distinct orders)

SELECT Order_ID, COUNT(*) AS n FROM amazon_delivery GROUP BY Order_ID HAVING COUNT(*) > 1;

-- Smallest and largest values, to spot impossible data
SELECT MIN(Agent_Age) AS min_age, MAX(Agent_Age) AS max_age,
       MIN(Agent_Rating) AS min_rating, MAX(Agent_Rating) AS max_rating,
       MIN(Delivery_Time) AS min_minutes, MAX(Delivery_Time) AS max_minutes,
       MIN(Order_Date) AS first_date, MAX(Order_Date) AS last_date
FROM amazon_delivery;

-- Ratings above 5 (not possible on a 1-5 scale)
SELECT COUNT(*) AS rating_above_5 FROM amazon_delivery WHERE Agent_Rating > 5;

-- Store coordinates equal to 0 (wrong location)
SELECT COUNT(*) AS zero_store_coords
FROM amazon_delivery
WHERE Store_Latitude = 0 OR Store_Longitude = 0;

-- Pickup earlier than order time (usually an order near midnight)
SELECT COUNT(*) AS pickup_before_order
FROM amazon_delivery
WHERE Pickup_Time < Order_Time;

-- Same 91 orders missing order time, traffic and weather?
SELECT COUNT(*) AS rows_with_all_three_missing
FROM amazon_delivery
WHERE Order_Time IS NULL AND Traffic IS NULL AND Weather IS NULL;


--------------------- DATA CLEANING AND TRANSFORMATION ---------------------------

-- Copy the data into a new table with correct data types. TRY_CAST / TRY_CONVERT gives NULL (not an error) if a value is bad

SELECT
  LTRIM(RTRIM(Order_ID))                  AS Order_ID,
  TRY_CAST(Agent_Age AS INT)              AS Agent_Age,
  TRY_CAST(Agent_Rating AS DECIMAL(3,1))  AS Agent_Rating,
  TRY_CAST(Store_Latitude  AS FLOAT)      AS Store_Lat,
  TRY_CAST(Store_Longitude AS FLOAT)      AS Store_Lon,
  TRY_CAST(Drop_Latitude   AS FLOAT)      AS Drop_Lat,
  TRY_CAST(Drop_Longitude  AS FLOAT)      AS Drop_Lon,
  TRY_CONVERT(date,    Order_Date)        AS Order_Date,
  TRY_CONVERT(time(0), Order_Time)        AS Order_Time,
  TRY_CONVERT(time(0), Pickup_Time)       AS Pickup_Time,
  LTRIM(RTRIM(Weather))                   AS Weather,     -- trim extra spaces
  LTRIM(RTRIM(Traffic))                   AS Traffic,
  LTRIM(RTRIM(Vehicle))                   AS Vehicle,
  LTRIM(RTRIM(Area))                      AS Area,
  TRY_CAST(Delivery_Time AS INT)          AS Delivery_Time,
  LTRIM(RTRIM(Category))                  AS Category
INTO clean_delivery
FROM amazon_delivery;

-- Fix the problems found in profiling
UPDATE clean_delivery SET Weather = 'Unknown' WHERE Weather IS NULL;   -- 91 missing weather
UPDATE clean_delivery SET Traffic = 'Unknown' WHERE Traffic IS NULL;   -- 91 missing traffic
UPDATE clean_delivery SET Area = 'Metropolitan' WHERE Area = 'Metropolitian';  -- fix spelling
UPDATE clean_delivery SET Agent_Rating = NULL
WHERE Agent_Rating < 1 OR Agent_Rating > 5;

-- Add new columns we will use in charts
ALTER TABLE clean_delivery ADD
  Order_Hour INT, Order_Day NVARCHAR(20), Day_Part NVARCHAR(20),
  Pickup_Wait_Min INT, Distance_KM DECIMAL(8,2),
  Distance_Band NVARCHAR(20), Delivery_Band NVARCHAR(20);

-- Fill the new column
UPDATE clean_delivery SET
  Order_Hour = DATEPART(HOUR, Order_Time),            -- hour of the order (0-23)
  Order_Day  = DATENAME(WEEKDAY, Order_Date),         -- Monday, Tuesday...
                                                                                
  Pickup_Wait_Min = (DATEDIFF(MINUTE, Order_Time, Pickup_Time) + 1440) % 1440;  -- minutes from order to pickup; +1440 fixes orders that pass midnight
UPDATE clean_delivery SET Day_Part =                  -- time of day group
  CASE WHEN Order_Hour IS NULL THEN 'Unknown'         
       WHEN Order_Hour BETWEEN 5  AND 11 THEN 'Morning'
       WHEN Order_Hour BETWEEN 12 AND 16 THEN 'Afternoon'
       WHEN Order_Hour BETWEEN 17 AND 21 THEN 'Evening'
       ELSE 'Night' END;

-- Distance in km between store and drop point (haversine formula)
UPDATE clean_delivery SET Distance_KM =
  CASE WHEN Store_Lat IS NULL OR Store_Lon IS NULL OR Drop_Lat IS NULL OR Drop_Lon IS NULL
            OR Store_Lat = 0 OR Store_Lon = 0 THEN NULL   -- bad location: no distance
       ELSE CAST(6371 * 2 * ASIN(SQRT(
              POWER(SIN(RADIANS(Drop_Lat - Store_Lat) / 2), 2) +
              COS(RADIANS(Store_Lat)) * COS(RADIANS(Drop_Lat)) *
              POWER(SIN(RADIANS(Drop_Lon - Store_Lon) / 2), 2))) AS DECIMAL(8,2)) END;

UPDATE clean_delivery SET
  Distance_Band = CASE WHEN Distance_KM IS NULL THEN 'Unknown'
                       WHEN Distance_KM < 5  THEN '1) Under 5 km'
                       WHEN Distance_KM < 10 THEN '2) 5-10 km'
                       WHEN Distance_KM < 20 THEN '3) 10-20 km'
                       ELSE '4) 20+ km' END,
  Delivery_Band = CASE WHEN Delivery_Time <= 90  THEN '1) Up to 90 min'
                       WHEN Delivery_Time <= 120 THEN '2) 91-120 min'
                       WHEN Delivery_Time <= 150 THEN '3) 121-150 min'
                       ELSE '4) Over 150 min' END;

-- Check the result
SELECT COUNT(*) AS total_rows, COUNT(DISTINCT Order_ID) AS distinct_orders
FROM clean_delivery;                                   -- both must be 43739

SELECT MIN(Distance_KM) AS min_km, MAX(Distance_KM) AS max_km,
       MIN(Pickup_Wait_Min) AS min_wait, MAX(Pickup_Wait_Min) AS max_wait
FROM clean_delivery;                                   -- look for absurd values

SELECT TOP 10 * FROM clean_delivery


--------------------- KPI and chart queries on clean_delivery.------------------------------


DECLARE @sla INT = 120;          -- change to 90 or 150 to test other SLAs

-- A. Headline KPIs 
SELECT
  COUNT(DISTINCT Order_ID)                                             AS total_orders,
  CAST(AVG(1.0 * Delivery_Time) AS DECIMAL(6,2))                       AS avg_delivery_min,
  CAST(100.0 * SUM(CASE WHEN Delivery_Time <= @sla THEN 1 ELSE 0 END)
        / COUNT(*) AS DECIMAL(5,2))                                    AS on_time_pct,
  SUM(CASE WHEN Delivery_Time > @sla THEN 1 ELSE 0 END)                AS late_orders,
  CAST(AVG(Agent_Rating) AS DECIMAL(4,2))                              AS avg_rating,        -- NULLs ignored
  CAST(AVG(1.0 * Pickup_Wait_Min) AS DECIMAL(6,2))                     AS avg_pickup_wait_min,
  CAST(AVG(Distance_KM) AS DECIMAL(6,2))                               AS avg_distance_km
FROM clean_delivery;

-- B.  Rating: on time vs late
DECLARE @sla INT = 120; 
SELECT CASE WHEN Delivery_Time <= @sla THEN 'On time' ELSE 'Late' END AS delivery,
       COUNT(*) AS orders,
       CAST(AVG(Agent_Rating) AS DECIMAL(4,2)) AS avg_rating
FROM clean_delivery
WHERE Agent_Rating IS NOT NULL
GROUP BY CASE WHEN Delivery_Time <= @sla THEN 'On time' ELSE 'Late' END;


-- C. Rating by delivery time band
SELECT Delivery_Band, COUNT(*) AS orders,
       CAST(AVG(Agent_Rating) AS DECIMAL(4,2)) AS avg_rating
FROM clean_delivery
WHERE Agent_Rating IS NOT NULL
GROUP BY Delivery_Band
ORDER BY Delivery_Band;


-- D. Breakdown by Area 

SELECT Area,
       COUNT(*) AS orders,
       CAST(AVG(1.0 * Delivery_Time) AS DECIMAL(6,2)) AS avg_delivery_min,
       CAST(100.0 * SUM(CASE WHEN Delivery_Time <= @sla THEN 1 ELSE 0 END) / COUNT(*) AS DECIMAL(5,2)) AS on_time_pct,
       CAST(AVG(Agent_Rating) AS DECIMAL(4,2)) AS avg_rating
FROM clean_delivery
GROUP BY Area
ORDER BY on_time_pct ASC;        -- worst first


-- E. Orders and average delivery time by hour of the day
SELECT Order_Hour, COUNT(*) AS orders,
       CAST(AVG(1.0 * Delivery_Time) AS DECIMAL(6,2)) AS avg_delivery_min
FROM clean_delivery
WHERE Order_Hour IS NOT NULL     -- skip the 91 orders with no order time
GROUP BY Order_Hour
ORDER BY Order_Hour;

-- F. Orders per day (daily trend chart)
SELECT Order_Date, COUNT(*) AS orders
FROM clean_delivery
GROUP BY Order_Date
ORDER BY Order_Date;

-- G. Orders and average time by day of the week
SELECT Order_Day, COUNT(*) AS orders,
       CAST(AVG(1.0 * Delivery_Time) AS DECIMAL(6,2)) AS avg_delivery_min
FROM clean_delivery
GROUP BY Order_Day;

-- H. Traffic and weather together: which mix is slowest?
SELECT Traffic, Weather, COUNT(*) AS orders,
       CAST(AVG(1.0 * Delivery_Time) AS DECIMAL(6,2)) AS avg_delivery_min
FROM clean_delivery
GROUP BY Traffic, Weather
ORDER BY avg_delivery_min DESC;

-- I. Slowest 5 categories (100+ orders only, so small groups don't mislead)
SELECT TOP 5 Category, COUNT(*) AS orders,
       CAST(AVG(1.0 * Delivery_Time) AS DECIMAL(6,2)) AS avg_delivery_min
FROM clean_delivery
GROUP BY Category
HAVING COUNT(*) >= 100
ORDER BY avg_delivery_min DESC;

-- J. Fastest 5 categories (same rule)
SELECT TOP 5 Category, COUNT(*) AS orders,
       CAST(AVG(1.0 * Delivery_Time) AS DECIMAL(6,2)) AS avg_delivery_min
FROM clean_delivery
GROUP BY Category
HAVING COUNT(*) >= 100
ORDER BY avg_delivery_min ASC;



-------------Shows the number of orders and the average delivery time (in minutes) by Traffic, Weather, Vehicle, Area and Day_Part,---------
-------------so we can see which factor slows delivery the most (the slowest group appears at the top of each factor).---------

SELECT 'Traffic' AS dim, Traffic AS val, COUNT(*) AS orders, CAST(AVG(1.0*Delivery_Time) AS DECIMAL(6,1)) AS avg_min FROM clean_delivery GROUP BY Traffic
UNION ALL SELECT 'Weather', Weather, COUNT(*), CAST(AVG(1.0*Delivery_Time) AS DECIMAL(6,1)) FROM clean_delivery GROUP BY Weather
UNION ALL SELECT 'Vehicle', Vehicle, COUNT(*), CAST(AVG(1.0*Delivery_Time) AS DECIMAL(6,1)) FROM clean_delivery GROUP BY Vehicle
UNION ALL SELECT 'Area', Area, COUNT(*), CAST(AVG(1.0*Delivery_Time) AS DECIMAL(6,1)) FROM clean_delivery GROUP BY Area
UNION ALL SELECT 'Day_Part', Day_Part, COUNT(*), CAST(AVG(1.0*Delivery_Time) AS DECIMAL(6,1)) FROM clean_delivery GROUP BY Day_Part
ORDER BY dim, avg_min DESC;