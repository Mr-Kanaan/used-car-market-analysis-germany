USE UsedCarMarketGermany;
GO

-- 1. Market Overview

SELECT
    COUNT(*) AS total_listings,
    SUM(CASE
        WHEN german_market_eligible = 1 THEN 1
        ELSE 0
    END) AS german_market_listings,
    SUM(CASE
        WHEN regional_analysis_eligible = 1 THEN 1
        ELSE 0
    END) AS regional_analysis_listings
FROM dbo.vehicle_listings;

-- Key Findings:
-- The dataset contains 100,000 vehicle listings.
-- 76,535 listings are eligible for German market analysis.
-- 27,133 listings are eligible for regional analysis.
-- Regional analysis is limited by missing location data.

SELECT
    source_portal,
    COUNT(*) AS total_listings,
    ROUND(COUNT(*) * 100.0 /
        SUM(COUNT(*)) OVER (), 2) AS percentage
FROM dbo.vehicle_listings
WHERE german_market_eligible = 1
GROUP BY source_portal
ORDER BY total_listings DESC;

-- Key Findings:
-- Mobile.de contributes 65.33% of eligible German listings.
-- AutoScout24 contributes 34.67%.
-- The dataset is not equally distributed across platforms.
-- These percentages represent dataset composition,
-- not actual market shares.

-- 3. Vehicle Distribution by Brand

SELECT TOP 15
    make,
    COUNT(*) AS total_listings,
    CAST(
        COUNT(*) * 100.0 / SUM(COUNT(*)) OVER ()
        AS DECIMAL(5,2)
    ) AS percentage
FROM dbo.vehicle_listings
WHERE german_market_eligible = 1
    AND first_registration_year BETWEEN 2000 AND 2026
GROUP BY make
ORDER BY total_listings DESC;

-- Key Findings:
-- Skoda leads the dataset with 4,298 listings.
-- Kia follows with 4,296 listings.
-- SEAT ranks third with 4,290 listings.
-- BMW accounts for 4,161 listings (5.50%).
-- Brand distribution reflects dataset sampling,
-- not actual German market shares.

-- 4. Price Analysis by Brand

SELECT
    make,
    COUNT(*) AS total_listings,
    CAST(AVG(price_eur) AS DECIMAL(12,2)) AS avg_price,
    MIN(price_eur) AS min_price,
    MAX(price_eur) AS max_price
FROM dbo.vehicle_listings
WHERE german_market_eligible = 1
    AND first_registration_year BETWEEN 2000 AND 2026
    AND price_eur > 0
    AND make NOT IN ('Other', 'Unknown')
GROUP BY make
HAVING COUNT(*) >= 100
ORDER BY avg_price DESC;

-- Key Findings:
-- Ferrari has the highest average asking price.
-- Fiat has the lowest average asking price
-- among the 39 qualifying brands.
-- BMW has an average asking price of EUR 27,998.62.
-- Unusually high prices were identified.
-- Potential price outliers require further investigation.
-- Average prices may be influenced by extreme values.

-- 5. Price Outlier Investigation

SELECT TOP 30
    make,
    model,
    first_registration_year,
    price_eur,
    mileage_km,
    source_portal
FROM dbo.vehicle_listings
WHERE german_market_eligible = 1
    AND first_registration_year BETWEEN 2000 AND 2026
ORDER BY price_eur DESC;

-- Key Findings:
-- Most extreme prices belong to luxury and exotic vehicles.
-- The highest asking price is EUR 10,000,000
-- for a 2019 Ferrari LaFerrari.
-- A 2015 Mazda CX-5 priced at EUR 888,888
-- was identified as a suspicious price outlier.
-- Extreme prices are not automatically considered invalid.
-- Original records are retained for further investigation.

-- 6. Average vs. Median Price by Brand

WITH brand_prices AS (
    SELECT
        make,
        price_eur,
        PERCENTILE_CONT(0.5) WITHIN GROUP (
            ORDER BY price_eur
        ) OVER (PARTITION BY make) AS median_price
    FROM dbo.vehicle_listings
    WHERE german_market_eligible = 1
        AND first_registration_year BETWEEN 2000 AND 2026
        AND price_eur > 0
        AND make NOT IN ('Other', 'Unknown')
)
SELECT
    make,
    COUNT(*) AS total_listings,
    CAST(AVG(price_eur) AS DECIMAL(12,2)) AS avg_price,
    CAST(MAX(median_price) AS DECIMAL(12,2)) AS median_price,
    CAST(
        AVG(price_eur) - MAX(median_price)
        AS DECIMAL(12,2)
    ) AS price_difference
FROM brand_prices
GROUP BY make
HAVING COUNT(*) >= 100
ORDER BY median_price DESC;

-- Key Findings:
-- Ferrari has the highest median asking price.
-- Fiat has the lowest median asking price.
-- BMW's median asking price is EUR 21,990.
-- Land Rover shows a substantial difference
-- between average and median asking prices.
-- Median prices are more resistant to extreme values.
-- Both metrics are retained for further analysis.

-- 7. Vehicle Price Analysis by Registration Year

WITH yearly_prices AS (
    SELECT
        first_registration_year,
        price_eur,
        mileage_km,
        PERCENTILE_CONT(0.5) WITHIN GROUP (
            ORDER BY price_eur
        ) OVER (
            PARTITION BY first_registration_year
        ) AS median_price
    FROM dbo.vehicle_listings
    WHERE german_market_eligible = 1
        AND first_registration_year BETWEEN 2000 AND 2026
        AND price_eur > 0
)
SELECT
    first_registration_year,
    COUNT(*) AS total_listings,
    CAST(AVG(price_eur) AS DECIMAL(12,2)) AS avg_price,
    CAST(MAX(median_price) AS DECIMAL(12,2)) AS median_price,
    CAST(AVG(CAST(mileage_km AS FLOAT))
        AS DECIMAL(12,0)) AS avg_mileage
FROM yearly_prices
GROUP BY first_registration_year
ORDER BY first_registration_year;

-- Key Findings:
-- Newer vehicles generally have higher median asking prices.
-- Average mileage generally decreases for newer vehicles.
-- The median asking price increases from EUR 9,800
-- in 2015 to EUR 32,614 in 2026.
-- Vehicles registered in 2026 have the highest listing count.
-- Older vehicle prices may be influenced by collectible cars.
-- This analysis does not measure individual vehicle depreciation.

-- 8. Price Analysis by Mileage Range

WITH mileage_groups AS (
    SELECT
        price_eur,
        CASE
            WHEN mileage_km < 10000 THEN '01. Under 10,000 km'
            WHEN mileage_km < 50000 THEN '02. 10,000-49,999 km'
            WHEN mileage_km < 100000 THEN '03. 50,000-99,999 km'
            WHEN mileage_km < 150000 THEN '04. 100,000-149,999 km'
            WHEN mileage_km < 200000 THEN '05. 150,000-199,999 km'
            WHEN mileage_km < 250000 THEN '06. 200,000-249,999 km'
            ELSE '07. 250,000+ km'
        END AS mileage_range
    FROM dbo.vehicle_listings
    WHERE german_market_eligible = 1
        AND first_registration_year BETWEEN 2000 AND 2026
        AND price_eur > 0
        AND mileage_km >= 0
),
mileage_prices AS (
    SELECT *,
        PERCENTILE_CONT(0.5) WITHIN GROUP (
            ORDER BY price_eur
        ) OVER (PARTITION BY mileage_range) AS median_price
    FROM mileage_groups
)
SELECT
    mileage_range,
    COUNT(*) AS total_listings,
    CAST(AVG(price_eur) AS DECIMAL(12,2)) AS avg_price,
    CAST(MAX(median_price) AS DECIMAL(12,2)) AS median_price
FROM mileage_prices
GROUP BY mileage_range
ORDER BY mileage_range;

-- Key Findings:
-- Median asking prices decrease across all mileage groups.
-- Vehicles below 10,000 km have a median price of EUR 31,880.
-- Vehicles above or equal to 250,000 km have a median price of EUR 4,950.
-- The difference between these groups is approximately 84.5%.
-- Mileage is associated with vehicle asking prices.
-- Vehicle age, brand and condition may also influence prices.

-- 9. Market and Price Analysis by Fuel Type

WITH fuel_prices AS (
    SELECT
        fuel_type,
        price_eur,
        mileage_km,
        PERCENTILE_CONT(0.5) WITHIN GROUP (
            ORDER BY price_eur
        ) OVER (PARTITION BY fuel_type) AS median_price
    FROM dbo.vehicle_listings
    WHERE german_market_eligible = 1
        AND first_registration_year BETWEEN 2000 AND 2026
        AND price_eur > 0
)
SELECT
    fuel_type,
    COUNT(*) AS total_listings,
    CAST(COUNT(*) * 100.0 /
        SUM(COUNT(*)) OVER () AS DECIMAL(5,2)) AS percentage,
    CAST(AVG(price_eur) AS DECIMAL(12,2)) AS avg_price,
    CAST(MAX(median_price) AS DECIMAL(12,2)) AS median_price,
    CAST(AVG(CAST(mileage_km AS FLOAT))
        AS DECIMAL(12,0)) AS avg_mileage
FROM fuel_prices
GROUP BY fuel_type
ORDER BY total_listings DESC;

-- Key Findings:
-- Petrol is the largest individual fuel category (50.34%).
-- Diesel represents 25.33% of the analyzed listings.
-- Electric vehicles have a median asking price of EUR 33,290.
-- Diesel vehicles have substantially higher average mileage
-- than petrol vehicles.
-- Unknown fuel types account for 4.83% of listings.
-- Fuel type comparisons may be influenced by vehicle age,
-- mileage, brand and model composition.
-- These figures represent listing distribution, not sales.

-- 10. Market and Price Analysis by Transmission

WITH transmission_prices AS (
    SELECT
        transmission,
        price_eur,
        mileage_km,
        PERCENTILE_CONT(0.5) WITHIN GROUP (
            ORDER BY price_eur
        ) OVER (PARTITION BY transmission) AS median_price
    FROM dbo.vehicle_listings
    WHERE german_market_eligible = 1
        AND first_registration_year BETWEEN 2000 AND 2026
        AND price_eur > 0
)
SELECT
    transmission,
    COUNT(*) AS total_listings,
    CAST(COUNT(*) * 100.0 /
        SUM(COUNT(*)) OVER () AS DECIMAL(5,2)) AS percentage,
    CAST(AVG(price_eur) AS DECIMAL(12,2)) AS avg_price,
    CAST(MAX(median_price) AS DECIMAL(12,2)) AS median_price,
    CAST(AVG(CAST(mileage_km AS FLOAT))
        AS DECIMAL(12,0)) AS avg_mileage
FROM transmission_prices
GROUP BY transmission
ORDER BY total_listings DESC;

-- Key Findings:
-- Automatic transmission dominates the analyzed listings (64.07%).
-- Manual transmission represents 33.95%.
-- Automatic vehicles have a median asking price of EUR 27,500,
-- compared with EUR 11,298 for manual vehicles.
-- Automatic vehicles also have lower average mileage.
-- Unknown transmission types represent 1.35% of listings.
-- Price differences may also reflect vehicle age,
-- brand, model and mileage.

-- 11. Vehicle Price Analysis by Brand and Model

WITH model_prices AS (
    SELECT
        make,
        model_family,
        price_eur,
        mileage_km,
        PERCENTILE_CONT(0.5) WITHIN GROUP (
            ORDER BY price_eur
        ) OVER (
            PARTITION BY make, model_family
        ) AS median_price
    FROM dbo.vehicle_listings
    WHERE german_market_eligible = 1
        AND first_registration_year BETWEEN 2000 AND 2026
        AND price_eur > 0
        AND make NOT IN ('Other', 'Unknown')
        AND model_family NOT IN ('Other', 'Unknown')
)
SELECT
    make,
    model_family,
    COUNT(*) AS total_listings,
    CAST(AVG(price_eur) AS DECIMAL(12,2)) AS avg_price,
    CAST(MAX(median_price) AS DECIMAL(12,2)) AS median_price,
    CAST(AVG(CAST(mileage_km AS FLOAT))
        AS DECIMAL(12,0)) AS avg_mileage
FROM model_prices
GROUP BY make, model_family
HAVING COUNT(*) >= 50
ORDER BY total_listings DESC;

-- Key Findings:
-- Nissan Qashqai has the highest listing count (1,668).
-- BMW 3 Series has a median asking price of EUR 16,500.
-- BMW X5 has a median asking price of EUR 43,890.
-- Fiat Grande Punto represents an affordable segment
-- with a median asking price of EUR 2,600.
-- Model-level analysis provides more detailed price insights.
-- Listing counts do not represent actual market demand.
-- Model family standardization varies across brands.

-- 12. Price Analysis by Vehicle Body Type

WITH body_prices AS (
    SELECT
        body_type,
        price_eur,
        mileage_km,
        PERCENTILE_CONT(0.5) WITHIN GROUP (
            ORDER BY price_eur
        ) OVER (PARTITION BY body_type) AS median_price
    FROM dbo.vehicle_listings
    WHERE german_market_eligible = 1
        AND first_registration_year BETWEEN 2000 AND 2026
        AND price_eur > 0
)
SELECT
    body_type,
    COUNT(*) AS total_listings,
    CAST(COUNT(*) * 100.0 /
        SUM(COUNT(*)) OVER () AS DECIMAL(5,2)) AS percentage,
    CAST(AVG(price_eur) AS DECIMAL(12,2)) AS avg_price,
    CAST(MAX(median_price) AS DECIMAL(12,2)) AS median_price,
    CAST(AVG(CAST(mileage_km AS FLOAT))
        AS DECIMAL(12,0)) AS avg_mileage
FROM body_prices
GROUP BY body_type
ORDER BY total_listings DESC;

-- Key Findings:
-- Unknown body types account for 34.83% of listings.
-- SUV / Off-Road is the largest known body type category.
-- SUVs have a median asking price of EUR 25,990.
-- Sports cars have the highest median asking price.
-- Small cars have the lowest median asking price.
-- Missing body type information limits market comparisons.
-- Unknown categories are retained to preserve data transparency.

-- 13. Market and Price Analysis by Seller Type

WITH seller_prices AS (
    SELECT
        seller_type,
        price_eur,
        mileage_km,
        PERCENTILE_CONT(0.5) WITHIN GROUP (
            ORDER BY price_eur
        ) OVER (PARTITION BY seller_type) AS median_price
    FROM dbo.vehicle_listings
    WHERE german_market_eligible = 1
        AND first_registration_year BETWEEN 2000 AND 2026
        AND price_eur > 0
)
SELECT
    seller_type,
    COUNT(*) AS total_listings,
    CAST(COUNT(*) * 100.0 /
        SUM(COUNT(*)) OVER () AS DECIMAL(5,2)) AS percentage,
    CAST(AVG(price_eur) AS DECIMAL(12,2)) AS avg_price,
    CAST(MAX(median_price) AS DECIMAL(12,2)) AS median_price,
    CAST(AVG(CAST(mileage_km AS FLOAT))
        AS DECIMAL(12,0)) AS avg_mileage
FROM seller_prices
GROUP BY seller_type
ORDER BY total_listings DESC;

-- Key Findings:
-- Unknown seller types account for 51.10% of listings.
-- Dealers represent 33.90% of the analyzed listings.
-- Private sellers represent 15.00%.
-- Dealers have a median asking price of EUR 25,750.
-- Private sellers have a median asking price of EUR 9,500.
-- Private seller vehicles have substantially higher mileage.
-- Missing seller information limits direct comparisons.
-- Price differences do not necessarily indicate dealer premiums.

-- 14. Vehicle Distribution by Price Range

WITH price_groups AS (
    SELECT
        price_eur,
        mileage_km,
        CASE
            WHEN price_eur < 3000 THEN '01. Under EUR 3,000'
            WHEN price_eur < 5000 THEN '02. EUR 3,000-4,999'
            WHEN price_eur < 10000 THEN '03. EUR 5,000-9,999'
            WHEN price_eur < 15000 THEN '04. EUR 10,000-14,999'
            WHEN price_eur < 20000 THEN '05. EUR 15,000-19,999'
            WHEN price_eur < 30000 THEN '06. EUR 20,000-29,999'
            WHEN price_eur < 50000 THEN '07. EUR 30,000-49,999'
            WHEN price_eur < 100000 THEN '08. EUR 50,000-99,999'
            ELSE '09. EUR 100,000+'
        END AS price_range
    FROM dbo.vehicle_listings
    WHERE german_market_eligible = 1
        AND first_registration_year BETWEEN 2000 AND 2026
        AND price_eur > 0
)
SELECT
    price_range,
    COUNT(*) AS total_listings,
    CAST(COUNT(*) * 100.0 /
        SUM(COUNT(*)) OVER () AS DECIMAL(5,2)) AS percentage,
    CAST(AVG(price_eur) AS DECIMAL(12,2)) AS avg_price,
    CAST(AVG(CAST(mileage_km AS FLOAT))
        AS DECIMAL(12,0)) AS avg_mileage
FROM price_groups
GROUP BY price_range
ORDER BY price_range;

-- Key Findings:
-- The EUR 20,000-29,999 price range is the largest
-- segment, representing 24.02% of analyzed listings.
-- Approximately 51% of listings are priced below EUR 20,000.
-- Average mileage generally decreases as prices increase.
-- Affordable vehicles represent a substantial segment.
-- Listing distribution does not measure buyer demand.

-- 15. Equipment Frequency Analysis

SELECT TOP 20
    e.equipment_name,
    COUNT(DISTINCT v.id) AS total_listings
FROM dbo.vehicle_listings AS v
INNER JOIN dbo.bridge_vehicle_equipment AS b
    ON v.id = b.vehicle_id
INNER JOIN dbo.dim_equipment AS e
    ON b.equipment_id = e.equipment_id
WHERE v.german_market_eligible = 1
    AND v.first_registration_year BETWEEN 2000 AND 2026
    AND v.equipment_analysis_eligible = 1
    AND v.price_eur > 0
GROUP BY e.equipment_name
ORDER BY total_listings DESC;

-- Key Findings:
-- ABS is the most frequently recorded equipment feature.
-- Power Steering and Electric Windows follow.
-- Heated Seats are recorded in 48,715 listings.
-- Three relational tables were successfully joined.
-- DISTINCT prevents duplicate vehicle counting per feature.
-- Equipment frequencies reflect recorded information,
-- not independently verified vehicle specifications.

-- 16. Equipment Penetration Rate

WITH eligible_vehicles AS (
    SELECT id
    FROM dbo.vehicle_listings
    WHERE german_market_eligible = 1
        AND first_registration_year BETWEEN 2000 AND 2026
        AND equipment_analysis_eligible = 1
        AND price_eur > 0
)
SELECT TOP 20
    e.equipment_name,
    COUNT(DISTINCT v.id) AS total_listings,
    (SELECT COUNT(*) FROM eligible_vehicles)
        AS eligible_listings,
    CAST(
        COUNT(DISTINCT v.id) * 100.0 /
        NULLIF((SELECT COUNT(*) FROM eligible_vehicles), 0)
        AS DECIMAL(5,2)
    ) AS penetration_rate
FROM eligible_vehicles AS v
INNER JOIN dbo.bridge_vehicle_equipment AS b
    ON v.id = b.vehicle_id
INNER JOIN dbo.dim_equipment AS e
    ON b.equipment_id = e.equipment_id
GROUP BY e.equipment_name
ORDER BY total_listings DESC;

-- Key Findings:
-- 70,587 listings are eligible for equipment analysis
-- within the selected German market scope.
-- ABS has the highest recorded penetration rate (90.94%).
-- Bluetooth is recorded in 79.67% of eligible listings.
-- Heated Seats reach a penetration rate of 69.01%.
-- Tire Pressure Monitoring reaches 68.45%.
-- Penetration rates are calculated using eligible listings only.
-- Unreported equipment does not necessarily indicate absence.

-- 17. Equipment Analysis by Brand

WITH brand_equipment AS (
    SELECT
        v.make,
        e.equipment_name,
        COUNT(DISTINCT v.id) AS total_listings
    FROM dbo.vehicle_listings AS v
    INNER JOIN dbo.bridge_vehicle_equipment AS b
        ON v.id = b.vehicle_id
    INNER JOIN dbo.dim_equipment AS e
        ON b.equipment_id = e.equipment_id
    WHERE v.german_market_eligible = 1
        AND v.first_registration_year BETWEEN 2000 AND 2026
        AND v.equipment_analysis_eligible = 1
        AND v.price_eur > 0
        AND v.make IN (
            'BMW', 'Mercedes-Benz', 'Volkswagen',
            'Audi', 'Skoda', 'Toyota'
        )
    GROUP BY v.make, e.equipment_name
),
ranked_equipment AS (
    SELECT *,
        DENSE_RANK() OVER (
            PARTITION BY make
            ORDER BY total_listings DESC
        ) AS equipment_rank
    FROM brand_equipment
)
SELECT
    make,
    equipment_name,
    total_listings,
    equipment_rank
FROM ranked_equipment
WHERE equipment_rank <= 5
ORDER BY make, equipment_rank, equipment_name;

-- Key Findings:
-- The five most frequently recorded equipment features
-- were identified for six selected brands.
-- ABS ranks first for BMW, Skoda, Toyota and Volkswagen.
-- Heated Seats rank fourth for BMW with 2,740 listings.
-- DENSE_RANK enables equipment ranking within each brand.
-- Absolute counts are influenced by brand sample sizes.
-- Equipment reporting may differ across platforms.

-- 18. Wheel Size Distribution Analysis

SELECT
    w.wheel_size_inches,
    COUNT(DISTINCT v.id) AS total_listings,
    CAST(
        AVG(v.price_eur) AS DECIMAL(12,2)
    ) AS avg_price
FROM dbo.vehicle_listings AS v
INNER JOIN dbo.vehicle_wheel_sizes AS w
    ON v.id = w.vehicle_id
WHERE v.german_market_eligible = 1
    AND v.first_registration_year BETWEEN 2000 AND 2026
    AND v.equipment_analysis_eligible = 1
    AND v.price_eur > 0
GROUP BY w.wheel_size_inches
ORDER BY total_listings DESC;

-- Key Findings:
-- 13 different wheel sizes were identified.
-- 18-inch wheels are the most frequently recorded size.
-- Larger wheel sizes are generally associated
-- with higher average vehicle asking prices.
-- Wheel sizes from 23 to 24 inches have very small samples.
-- Wheel size information is available for a limited subset.
-- Price differences do not establish a causal relationship.

-- 19. Equipment and Vehicle Price Analysis

SELECT
    e.equipment_name,
    COUNT(DISTINCT v.id) AS total_listings,
    CAST(AVG(v.price_eur)
        AS DECIMAL(12,2)) AS avg_price,
    CAST(AVG(CAST(v.mileage_km AS FLOAT))
        AS DECIMAL(12,0)) AS avg_mileage
FROM dbo.vehicle_listings AS v
INNER JOIN dbo.bridge_vehicle_equipment AS b
    ON v.id = b.vehicle_id
INNER JOIN dbo.dim_equipment AS e
    ON b.equipment_id = e.equipment_id
WHERE v.german_market_eligible = 1
    AND v.first_registration_year BETWEEN 2000 AND 2026
    AND v.equipment_analysis_eligible = 1
    AND v.price_eur > 0
    AND e.equipment_name IN (
        'Heated Seats',
        'Navigation System',
        'Panoramic Roof',
        'Head-Up Display',
        'Adaptive Cruise Control',
        'Rear View Camera',
        '360-Degree Camera',
        'Leather Seats',
        'Ambient Lighting',
        'Electric Seats'
    )
GROUP BY e.equipment_name
ORDER BY avg_price DESC;

-- Key Findings:
-- Head-Up Display is associated with the highest
-- average asking price among the returned features.
-- Heated Seats are the most frequently recorded
-- feature among the selected equipment.
-- Premium equipment is generally associated
-- with higher vehicle asking prices.
-- Leather Seats did not appear in the query results.
-- Equipment-related price differences do not establish
-- the independent monetary value of each feature.

-- 20. Leather Equipment Label Investigation

SELECT
    equipment_id,
    equipment_name
FROM dbo.dim_equipment
WHERE equipment_name LIKE '%Leather%'
    OR equipment_name LIKE '%Leder%'
    OR equipment_name LIKE '%Cuir%'
    OR equipment_name LIKE '%Pelle%'
    OR equipment_name LIKE '%Cuero%'
ORDER BY equipment_name;

-- Key Findings:
-- Two leather-related equipment labels were identified:
-- Leather Interior (ID 71).
-- Leather Steering Wheel (ID 72).
-- Leather Seats is not an existing equipment label.
-- Leather Interior will be used in the price analysis.

-- 21. Leather Interior Price Analysis

SELECT
    e.equipment_name,
    COUNT(DISTINCT v.id) AS total_listings,
    CAST(AVG(v.price_eur)
        AS DECIMAL(12,2)) AS avg_price,
    CAST(AVG(CAST(v.mileage_km AS FLOAT))
        AS DECIMAL(12,0)) AS avg_mileage
FROM dbo.vehicle_listings AS v
INNER JOIN dbo.bridge_vehicle_equipment AS b
    ON v.id = b.vehicle_id
INNER JOIN dbo.dim_equipment AS e
    ON b.equipment_id = e.equipment_id
WHERE v.german_market_eligible = 1
    AND v.first_registration_year BETWEEN 2000 AND 2026
    AND v.equipment_analysis_eligible = 1
    AND v.price_eur > 0
    AND e.equipment_name = 'Leather Interior'
GROUP BY e.equipment_name;

-- Key Findings:
-- Leather Interior is recorded in 6,291 listings.
-- The average asking price is EUR 64,519.40.
-- The average mileage is 56,414 km.
-- Leather Interior has the highest average asking
-- price among the ten selected equipment features.
-- This association does not establish causation.

-- 22. Official KBA Data - Structure Inspection

SELECT
    TABLE_NAME,
    COLUMN_NAME,
    DATA_TYPE
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_SCHEMA = 'dbo'
    AND TABLE_NAME IN (
        'kba_fz91',
        'kba_fz92_engine',
        'kba_fz92_fuel',
        'kba_fz93'
    )
ORDER BY TABLE_NAME, ORDINAL_POSITION;

-- 23. KBA - Brand Category Inspection

SELECT
    brand,
    COUNT(*) AS total_records
FROM dbo.kba_fz91
GROUP BY brand
ORDER BY brand;

-- 23. KBA - Total Category Identification

SELECT DISTINCT brand
FROM dbo.kba_fz91
WHERE brand LIKE '%gesamt%'
    OR brand LIKE '%total%'
    OR brand LIKE '%summe%'
    OR brand LIKE '%other%'
    OR brand LIKE '%sonstige%'
ORDER BY brand;

-- 24. KBA - Identify Aggregate Categories

SELECT TOP 10
    brand,
    SUM(CAST(monthly_transfers AS BIGINT))
        AS total_transfers
FROM dbo.kba_fz91
GROUP BY brand
ORDER BY total_transfers DESC;

-- Key Findings:
-- Volkswagen leads the recorded ownership transfers
-- with 1,107,033 transactions.
-- Mercedes ranks second with 543,650 transfers.
-- BMW ranks fourth with 423,327 transfers.
-- No overall total category was identified.
-- KBA ownership transfers represent actual registered
-- ownership changes rather than online vehicle listings.

-- 25. KBA - Monthly Ownership Transfer Trends

WITH monthly_totals AS (
    SELECT
        reporting_period,
        SUM(CAST(monthly_transfers AS BIGINT))
            AS total_transfers
    FROM dbo.kba_fz91
    GROUP BY reporting_period
),
monthly_comparison AS (
    SELECT
        reporting_period,
        total_transfers,
        LAG(total_transfers) OVER (
            ORDER BY reporting_period
        ) AS previous_month_transfers
    FROM monthly_totals
)
SELECT
    reporting_period,
    total_transfers,
    previous_month_transfers,
    CAST(
        (total_transfers - previous_month_transfers)
        * 100.0 / NULLIF(previous_month_transfers, 0)
        AS DECIMAL(8,2)
    ) AS monthly_change_pct
FROM monthly_comparison
ORDER BY reporting_period;

-- Key Findings:
-- March recorded the highest number of ownership
-- transfers with 605,378 transactions.
-- May recorded the lowest volume with 480,740.
-- The strongest monthly growth occurred in March (+21.05%).
-- The largest monthly decline occurred in May (-13.40%).
-- October recorded a moderate increase of 1.34%.
-- LAG enables month-over-month comparisons.
-- Totals are based on the available FZ9.1 brand records.
-- Ten months of data are insufficient to establish seasonality.

-- 26. KBA - Brand Market Share Analysis

WITH brand_totals AS (
    SELECT
        brand,
        SUM(CAST(monthly_transfers AS BIGINT))
            AS total_transfers
    FROM dbo.kba_fz91
    GROUP BY brand
)
SELECT TOP 20
    RANK() OVER (
        ORDER BY total_transfers DESC
    ) AS market_rank,
    brand,
    total_transfers,
    CAST(
        total_transfers * 100.0 /
        NULLIF(SUM(total_transfers) OVER (), 0)
        AS DECIMAL(6,2)
    ) AS market_share_pct
FROM brand_totals
ORDER BY total_transfers DESC;

-- Key Findings:
-- Volkswagen leads with a recorded market share of 20.70%.
-- Mercedes ranks second with 10.17%.
-- BMW ranks fourth with 7.92%, followed by Audi at 7.51%.
-- The five leading brands account for approximately
-- 55.45% of recorded ownership transfers.
-- KBA data provides a transaction-based market perspective.
-- Market shares are based on available FZ9.1 records.

-- 27. KBA - Fuel Type Structure Inspection

SELECT TOP 20 *
FROM dbo.kba_fz92_fuel
ORDER BY reporting_period, fuel_type;

-- Key Findings:
-- Seven main fuel categories were identified.
-- Petrol, Diesel, BEV and Hybrid are reported separately.
-- CNG, LPG and Other are also included.
-- January fuel totals match the FZ9.1 brand totals.
-- No overlapping subcategories appear in the inspected records.

-- 28. KBA - Fuel Type Market Share

WITH fuel_totals AS (
    SELECT
        fuel_type,
        SUM(CAST(total_transfers AS BIGINT))
            AS ownership_transfers
    FROM dbo.kba_fz92_fuel
    GROUP BY fuel_type
)
SELECT
    fuel_type,
    ownership_transfers,
    CAST(
        ownership_transfers * 100.0 /
        NULLIF(SUM(ownership_transfers) OVER (), 0)
        AS DECIMAL(6,2)
    ) AS market_share_pct
FROM fuel_totals
ORDER BY ownership_transfers DESC;

-- Key Findings:
-- Petrol dominates ownership transfers with 55.43%.
-- Diesel ranks second with 25.54%.
-- Petrol and Diesel together account for 80.97%.
-- Hybrid vehicles represent 12.79%.
-- Battery electric vehicles represent 5.50%.
-- Hybrid and BEV together account for 18.29%.
-- Conventional petrol and diesel vehicles remain
-- dominant in the recorded ownership transfer market.

-- 29. KBA - Monthly Fuel Type Trends

WITH monthly_fuel AS (
    SELECT
        reporting_period,
        fuel_type,
        total_transfers,
        SUM(CAST(total_transfers AS BIGINT)) OVER (
            PARTITION BY reporting_period
        ) AS monthly_total
    FROM dbo.kba_fz92_fuel
)
SELECT
    reporting_period,
    fuel_type,
    total_transfers,
    CAST(
        total_transfers * 100.0 /
        NULLIF(monthly_total, 0)
        AS DECIMAL(6,2)
    ) AS market_share_pct
FROM monthly_fuel
WHERE fuel_type IN (
    'Benzin',
    'Diesel',
    'Hybrid',
    'Elektro (BEV)'
)
ORDER BY reporting_period, total_transfers DESC;

-- Key Findings:
-- Petrol remains the dominant fuel type throughout 2026.
-- Diesel share decreased by 2.41 percentage points
-- between January and October.
-- Hybrid share increased by 1.28 percentage points.
-- BEV share increased by 1.98 percentage points.
-- BEV reached its highest monthly share in April (7.66%).
-- Electric vehicle shares fluctuate across the period.
-- Ten months of observations do not establish
-- a long-term market trend.

-- 30. KBA - Cross-Table Consistency Validation

WITH brand_totals AS (
    SELECT
        reporting_period,
        SUM(CAST(monthly_transfers AS BIGINT))
            AS brand_transfers
    FROM dbo.kba_fz91
    GROUP BY reporting_period
),
fuel_totals AS (
    SELECT
        reporting_period,
        SUM(CAST(total_transfers AS BIGINT))
            AS fuel_transfers
    FROM dbo.kba_fz92_fuel
    GROUP BY reporting_period
)
SELECT
    COALESCE(b.reporting_period, f.reporting_period)
        AS reporting_period,
    b.brand_transfers,
    f.fuel_transfers,
    b.brand_transfers - f.fuel_transfers AS difference,
    CASE
        WHEN b.brand_transfers = f.fuel_transfers
        THEN 'PASS'
        ELSE 'FAIL'
    END AS validation_status
FROM brand_totals AS b
FULL OUTER JOIN fuel_totals AS f
    ON b.reporting_period = f.reporting_period
ORDER BY reporting_period;

-- Key Findings:
-- All 10 monthly validation checks passed.
-- FZ9.1 brand totals match FZ9.2 fuel totals.
-- No numerical differences were identified.
-- Cross-table consistency was confirmed for
-- January through October 2026.
-- This supports the reliability of the imported data.

-- 31. KBA - Regional Data Structure Inspection

SELECT
    category,
    category_type,
    COUNT(*) AS total_records
FROM dbo.kba_fz93
WHERE category_type IN (
    'comparison_total',
    'emission_total'
)
GROUP BY category, category_type
ORDER BY category_type, category;

-- Key Findings:
-- Two aggregate categories were identified.
-- Each category contains 180 records.
-- The comparison_total category represents
-- total passenger car ownership transfers.
-- Aggregate categories must not be combined,
-- to avoid double counting.

-- 32. KBA - Regional Category Identification

SELECT
    region,
    COUNT(*) AS total_records,
    SUM(CAST(total_transfers AS BIGINT))
        AS ownership_transfers
FROM dbo.kba_fz93
WHERE category_type = 'comparison_total'
GROUP BY region
ORDER BY ownership_transfers DESC;

-- Key Findings:
-- 16 federal states were identified.
-- Germany recorded 5,347,462 ownership transfers.
-- Nordrhein-Westfalen leads the regional ranking.
-- Niedersachsen ranks fourth with 590,070 transfers.
-- Deutschland represents the national aggregate.
-- Sonstige is a separate residual category.
-- National and regional totals must not be added together.

-- 33. KBA - Regional Market Share Analysis

WITH regional_totals AS (
    SELECT
        region,
        SUM(CAST(total_transfers AS BIGINT))
            AS ownership_transfers
    FROM dbo.kba_fz93
    WHERE category_type = 'comparison_total'
    GROUP BY region
),
national_total AS (
    SELECT ownership_transfers AS national_transfers
    FROM regional_totals
    WHERE region = 'Deutschland'
)
SELECT
    RANK() OVER (
        ORDER BY r.ownership_transfers DESC
    ) AS regional_rank,
    r.region,
    r.ownership_transfers,
    CAST(
        r.ownership_transfers * 100.0 /
        NULLIF(n.national_transfers, 0)
        AS DECIMAL(6,2)
    ) AS market_share_pct
FROM regional_totals AS r
CROSS JOIN national_total AS n
WHERE r.region NOT IN ('Deutschland', 'Sonstige')
ORDER BY regional_rank;

-- Key Findings:
-- Nordrhein-Westfalen leads with a market share of 22.78%.
-- Bayern ranks second with 16.11%.
-- Niedersachsen ranks fourth with 590,070 ownership
-- transfers and a national share of 11.03%.
-- The four leading states account for approximately
-- 63.17% of national ownership transfers.
-- Regional shares measure transaction volume,
-- not demand relative to population size.

-- 34. KBA - National and Regional Consistency Validation

WITH monthly_validation AS (
    SELECT
        reporting_period,
        SUM(CASE
            WHEN region = 'Deutschland'
            THEN CAST(total_transfers AS BIGINT)
            ELSE 0
        END) AS national_total,
        SUM(CASE
            WHEN region <> 'Deutschland'
            THEN CAST(total_transfers AS BIGINT)
            ELSE 0
        END) AS regional_total
    FROM dbo.kba_fz93
    WHERE category_type = 'comparison_total'
    GROUP BY reporting_period
)
SELECT
    reporting_period,
    national_total,
    regional_total,
    national_total - regional_total AS difference,
    CASE
        WHEN national_total = regional_total
        THEN 'PASS'
        ELSE 'FAIL'
    END AS validation_status
FROM monthly_validation
ORDER BY reporting_period;

-- Key Findings:
-- All 10 monthly regional validation checks passed.
-- Regional totals match the national totals exactly.
-- No numerical discrepancies were identified.
-- The residual category (Sonstige) was included.
-- Regional data is internally consistent and ready
-- for further analysis and Power BI visualization.

-- 35. KBA - Lower Saxony Monthly Market Trends

WITH monthly_regional AS (
    SELECT
        reporting_period,
        SUM(CASE
            WHEN region = 'Deutschland'
            THEN CAST(total_transfers AS BIGINT)
            ELSE 0
        END) AS national_transfers,
        SUM(CASE
            WHEN region = 'Niedersachsen'
            THEN CAST(total_transfers AS BIGINT)
            ELSE 0
        END) AS lower_saxony_transfers
    FROM dbo.kba_fz93
    WHERE category_type = 'comparison_total'
    GROUP BY reporting_period
)
SELECT
    reporting_period,
    national_transfers,
    lower_saxony_transfers,
    CAST(
        lower_saxony_transfers * 100.0 /
        NULLIF(national_transfers, 0)
        AS DECIMAL(6,2)
    ) AS regional_market_share_pct,
    CAST(
        (lower_saxony_transfers -
        LAG(lower_saxony_transfers) OVER (
            ORDER BY reporting_period
        )) * 100.0 /
        NULLIF(LAG(lower_saxony_transfers) OVER (
            ORDER BY reporting_period
        ), 0)
        AS DECIMAL(8,2)
    ) AS monthly_change_pct
FROM monthly_regional
ORDER BY reporting_period;

-- Key Findings:
-- Lower Saxony accounts for approximately 11%
-- of national ownership transfers.
-- March recorded 67,366 transfers.
-- August recorded a regional market share of 11.45%.
-- October recorded 59,156 transfers,
-- representing 10.94% of the national total.
-- Monthly transaction volumes fluctuate.

-- 36. KBA - Emission Class Analysis

SELECT
    category AS emission_class,
    SUM(CAST(total_transfers AS BIGINT))
        AS ownership_transfers
FROM dbo.kba_fz93
WHERE region = 'Deutschland'
    AND category_type = 'emission_class'
GROUP BY category
ORDER BY ownership_transfers DESC;

-- Key Findings:
-- Euro 6 dominates recorded ownership transfers.
-- Euro 4 ranks second, followed by Euro 5.
-- Older emission classes remain present in the market.
-- Euro 7 recorded zero transfers in the available data.
-- Euro 7 was introduced into the dataset in October,
-- limiting its comparability across the reporting period.

-- 37. KBA - Emission Class Market Share

WITH emission_totals AS (
    SELECT
        category AS emission_class,
        SUM(CAST(total_transfers AS BIGINT))
            AS ownership_transfers
    FROM dbo.kba_fz93
    WHERE region = 'Deutschland'
        AND category_type = 'emission_class'
    GROUP BY category
)
SELECT
    emission_class,
    ownership_transfers,
    CAST(
        ownership_transfers * 100.0 /
        NULLIF(SUM(ownership_transfers) OVER (), 0)
        AS DECIMAL(6,2)
    ) AS market_share_pct
FROM emission_totals
ORDER BY ownership_transfers DESC;

-- Key Findings:
-- Euro 6 dominates with a share of 49.10%.
-- Euro 4 accounts for 21.17%.
-- Euro 5 accounts for 16.46%.
-- These three emission classes represent 86.73%
-- of recorded emission-class ownership transfers.
-- Shares are based on classified emission records,
-- rather than all national ownership transfers.

-- 38. Listing Share vs. Actual Ownership Transfer Share

WITH listing_totals AS (
    SELECT
        CASE
            WHEN make = 'Volkswagen' THEN 'VW'
            WHEN make = 'Mercedes-Benz' THEN 'MERCEDES'
            ELSE UPPER(make)
        END AS brand,
        COUNT(*) AS total_listings
    FROM dbo.vehicle_listings
    WHERE german_market_eligible = 1
        AND first_registration_year BETWEEN 2000 AND 2026
        AND price_eur > 0
    GROUP BY make
),
listing_shares AS (
    SELECT *,
        total_listings * 100.0 /
        SUM(total_listings) OVER () AS listing_share
    FROM listing_totals
),
kba_totals AS (
    SELECT
        brand,
        SUM(CAST(monthly_transfers AS BIGINT))
            AS ownership_transfers
    FROM dbo.kba_fz91
    GROUP BY brand
),
kba_shares AS (
    SELECT *,
        ownership_transfers * 100.0 /
        SUM(ownership_transfers) OVER () AS transfer_share
    FROM kba_totals
)
SELECT TOP 20
    k.brand,
    l.total_listings,
    k.ownership_transfers,
    CAST(l.listing_share AS DECIMAL(6,2))
        AS listing_share_pct,
    CAST(k.transfer_share AS DECIMAL(6,2))
        AS transfer_share_pct,
    CAST(l.listing_share - k.transfer_share
        AS DECIMAL(6,2)) AS difference_pp
FROM kba_shares AS k
INNER JOIN listing_shares AS l
    ON k.brand COLLATE DATABASE_DEFAULT
        = l.brand COLLATE DATABASE_DEFAULT
ORDER BY k.ownership_transfers DESC;

-- Key Findings:
-- Volkswagen is substantially underrepresented
-- in the listing dataset (-15.16 percentage points).
-- Audi and Opel are also underrepresented.
-- MINI, Nissan, Mazda and Kia are overrepresented.
-- The listing dataset is not proportionally
-- representative of official ownership transfers.
-- KBA provides an official transaction benchmark.
-- Listing snapshots and cumulative ownership transfers
-- represent different populations and time periods.
-- Differences must not be interpreted as supply-demand gaps.

-- 39. Mercedes Brand Mapping Validation

SELECT
    make,
    COUNT(*) AS total_listings
FROM dbo.vehicle_listings
WHERE german_market_eligible = 1
    AND first_registration_year BETWEEN 2000 AND 2026
    AND price_eur > 0
    AND make LIKE '%Mercedes%'
GROUP BY make
ORDER BY total_listings DESC;

-- Key Findings:
-- Mercedes-Benz has 787 listings within
-- the selected German market analysis scope.
-- The count matches the cross-source comparison.
-- No additional Mercedes labels were found
-- using the applied search condition.
-- No mapping correction is required.

