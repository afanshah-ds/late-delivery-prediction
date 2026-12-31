-- ============================================================
-- Big Data Analytics Project: BigQuery queries
-- Student: Afan Shah (roll no. 17), BS Data Science, IMSciences Peshawar
-- Project: bda-afan   Datasets: sales_dw, survey (US)
-- ============================================================

-- ------------------------------------------------------------
-- Step 3.4: read back the loaded tables (client.query,
-- client.list_rows and pandas_gbq.read_gbq all read these)
-- ------------------------------------------------------------
SELECT * FROM `bda-afan.sales_dw.fact_orders` LIMIT 5;
SELECT * FROM `bda-afan.sales_dw.dim_product` LIMIT 5;
SELECT * FROM `bda-afan.sales_dw.dim_location` LIMIT 5;

-- ------------------------------------------------------------
-- Step 3.7: row counts of the two exploded survey tables
-- (one loaded with the BigQuery client, one with to_gbq)
-- ------------------------------------------------------------
SELECT 'exploded_client' AS tbl, COUNT(*) AS row_count
FROM `bda-afan.survey.exploded_client`
UNION ALL
SELECT 'exploded_gbq' AS tbl, COUNT(*) AS row_count
FROM `bda-afan.survey.exploded_gbq`;

-- ------------------------------------------------------------
-- Steps 3.8 and 3.9: NYC taxi, 2018, one month
-- No month was assigned, so the month is chosen by me.
-- Month used: 1 (January).
-- ------------------------------------------------------------

-- Q1: trips in the month
SELECT COUNT(*) AS trip_count
FROM `bigquery-public-data.new_york_taxi_trips.tlc_yellow_trips_2018`
WHERE EXTRACT(MONTH FROM pickup_datetime) = 1;

-- Q2: fare summary
SELECT
  COUNT(*) AS trips,
  ROUND(AVG(fare_amount), 2) AS avg_fare,
  ROUND(MIN(fare_amount), 2) AS min_fare,
  ROUND(MAX(fare_amount), 2) AS max_fare
FROM `bigquery-public-data.new_york_taxi_trips.tlc_yellow_trips_2018`
WHERE EXTRACT(MONTH FROM pickup_datetime) = 1;

-- Q3: trips and average total by passenger count
SELECT passenger_count, COUNT(*) AS trips, ROUND(AVG(total_amount), 2) AS avg_total
FROM `bigquery-public-data.new_york_taxi_trips.tlc_yellow_trips_2018`
WHERE EXTRACT(MONTH FROM pickup_datetime) = 1
GROUP BY passenger_count
ORDER BY passenger_count;

-- Q4: trips and revenue by payment type
SELECT payment_type, COUNT(*) AS trips, ROUND(SUM(total_amount), 2) AS total_revenue
FROM `bigquery-public-data.new_york_taxi_trips.tlc_yellow_trips_2018`
WHERE EXTRACT(MONTH FROM pickup_datetime) = 1
GROUP BY payment_type
ORDER BY trips DESC;

-- Q5: ten busiest pickup zones
SELECT pickup_location_id, COUNT(*) AS trips, ROUND(AVG(fare_amount), 2) AS avg_fare
FROM `bigquery-public-data.new_york_taxi_trips.tlc_yellow_trips_2018`
WHERE EXTRACT(MONTH FROM pickup_datetime) = 1
GROUP BY pickup_location_id
ORDER BY trips DESC
LIMIT 10;

-- Q6: fare and tip by distance bucket
SELECT
  CASE
    WHEN trip_distance < 1 THEN 'under_1_mi'
    WHEN trip_distance < 3 THEN '1_to_3_mi'
    WHEN trip_distance < 10 THEN '3_to_10_mi'
    ELSE '10_plus_mi'
  END AS dist_bucket,
  COUNT(*) AS trips,
  ROUND(AVG(fare_amount), 2) AS avg_fare,
  ROUND(AVG(tip_amount), 2) AS avg_tip
FROM `bigquery-public-data.new_york_taxi_trips.tlc_yellow_trips_2018`
WHERE EXTRACT(MONTH FROM pickup_datetime) = 1
  AND fare_amount > 0
GROUP BY dist_bucket
ORDER BY trips DESC;

-- Q7: ten busiest pickup/dropoff corridors
SELECT
  pickup_location_id,
  dropoff_location_id,
  COUNT(*) AS trips,
  ROUND(AVG(total_amount), 2) AS avg_total
FROM `bigquery-public-data.new_york_taxi_trips.tlc_yellow_trips_2018`
WHERE EXTRACT(MONTH FROM pickup_datetime) = 1
GROUP BY pickup_location_id, dropoff_location_id
ORDER BY trips DESC
LIMIT 10;

-- Q8: daily running total and 7-day average revenue
WITH daily AS (
  SELECT DATE(pickup_datetime) AS d, COUNT(*) AS trips, ROUND(SUM(total_amount),2) AS revenue
  FROM `bigquery-public-data.new_york_taxi_trips.tlc_yellow_trips_2018`
  WHERE EXTRACT(MONTH FROM pickup_datetime) = 1
  GROUP BY d)
SELECT d, trips, revenue,
  SUM(trips) OVER (ORDER BY d) AS running_trips,
  ROUND(AVG(revenue) OVER (ORDER BY d ROWS BETWEEN 6 PRECEDING AND CURRENT ROW),2) AS rev_7day_avg
FROM daily ORDER BY d;

-- Q9: busiest hour per day
WITH hourly AS (
  SELECT DATE(pickup_datetime) AS d, EXTRACT(HOUR FROM pickup_datetime) AS h, COUNT(*) AS trips
  FROM `bigquery-public-data.new_york_taxi_trips.tlc_yellow_trips_2018`
  WHERE EXTRACT(MONTH FROM pickup_datetime) = 1
  GROUP BY d, h)
SELECT d, h, trips
FROM (SELECT *, ROW_NUMBER() OVER (PARTITION BY d ORDER BY trips DESC) AS rn FROM hourly)
WHERE rn = 1 ORDER BY d;

-- Q10: fare anomalies, z-score above 3
WITH s AS (
  SELECT AVG(fare_amount) AS mu, STDDEV(fare_amount) AS sd
  FROM `bigquery-public-data.new_york_taxi_trips.tlc_yellow_trips_2018`
  WHERE EXTRACT(MONTH FROM pickup_datetime) = 1 AND fare_amount > 0)
SELECT t.pickup_datetime, t.trip_distance, t.fare_amount,
  ROUND((t.fare_amount - s.mu)/s.sd,1) AS z_score
FROM `bigquery-public-data.new_york_taxi_trips.tlc_yellow_trips_2018` t, s
WHERE EXTRACT(MONTH FROM t.pickup_datetime) = 1
  AND t.fare_amount > s.mu + 3*s.sd
ORDER BY t.fare_amount DESC LIMIT 15;


-- ------------------------------------------------------------
-- Step 3.10: my own query on my own data
-- Late-delivery rate by shipping mode (sales_dw.fact_orders)
-- ------------------------------------------------------------
SELECT
  shipping_mode,
  COUNT(*) AS orders,
  ROUND(AVG(late_delivery_risk), 3) AS late_rate
FROM `bda-afan.sales_dw.fact_orders`
GROUP BY shipping_mode
ORDER BY late_rate DESC;
