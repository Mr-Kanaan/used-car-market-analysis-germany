USE UsedCarMarketGermany;
GO

-- 1. Create vehicle listings table

IF OBJECT_ID('dbo.vehicle_listings', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.vehicle_listings (
        id NVARCHAR(50) COLLATE Latin1_General_100_BIN2 PRIMARY KEY,
        source_portal NVARCHAR(30) NOT NULL,
        make NVARCHAR(50),
        model NVARCHAR(100),
        version NVARCHAR(250),
        price_eur DECIMAL(12,2),
        mileage_km INT,
        first_registration_year SMALLINT,
        power_hp SMALLINT,
        power_kw SMALLINT,
        fuel_type NVARCHAR(50),
        transmission NVARCHAR(50),
        body_type NVARCHAR(50),
        color NVARCHAR(30),
        seller_type NVARCHAR(50),
        seller_name NVARCHAR(200),
        seller_country NVARCHAR(10),
        seller_city NVARCHAR(100),
        seller_zip NVARCHAR(20),
        vat_deductible NVARCHAR(10),
        price_evaluation NVARCHAR(50),
        equipment NVARCHAR(MAX),
        main_image_url NVARCHAR(500),
        fuel_type_raw NVARCHAR(150),
        transmission_raw NVARCHAR(50),
        body_type_raw NVARCHAR(50),
        color_raw NVARCHAR(50),
        paint_finish NVARCHAR(50),
        make_raw NVARCHAR(50),
        model_raw NVARCHAR(100),
        model_family NVARCHAR(100),
        seller_type_raw NVARCHAR(50),
        price_evaluation_raw NVARCHAR(50),
        country_name NVARCHAR(50),
        seller_country_raw NVARCHAR(10),
        geo_quality NVARCHAR(50),
        seller_zip_raw NVARCHAR(20),
        seller_city_raw NVARCHAR(100),
        geo_completeness NVARCHAR(30),
        regional_analysis_eligible BIT,
        german_market_eligible BIT,
        equipment_raw NVARCHAR(MAX),
        equipment_parsed NVARCHAR(MAX),
        equipment_list NVARCHAR(MAX),
        equipment_quality NVARCHAR(30),
        equipment_analysis_eligible BIT,
        equipment_normalized NVARCHAR(MAX),
        equipment_standardized NVARCHAR(MAX),
        wheel_sizes_inches NVARCHAR(MAX),
        first_registration_year_raw SMALLINT,
        power_hp_raw SMALLINT,
        power_kw_raw SMALLINT
    );
END;
GO
-- 2. KBA ownership transfers by brand

IF OBJECT_ID('dbo.kba_fz91', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.kba_fz91 (
        reporting_period DATE NOT NULL,
        brand NVARCHAR(50) COLLATE Latin1_General_100_BIN2 NOT NULL,
        monthly_transfers INT NOT NULL,
        monthly_share_pct DECIMAL(5,2),
        cumulative_transfers INT NOT NULL,
        cumulative_share_pct DECIMAL(5,2),
        source_file NVARCHAR(100),
        PRIMARY KEY (reporting_period, brand)
    );
END;
GO

-- 3. KBA transfers by engine displacement

IF OBJECT_ID('dbo.kba_fz92_engine', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.kba_fz92_engine (
        fuel_type NVARCHAR(50) COLLATE Latin1_General_100_BIN2 NOT NULL,
        engine_displacement NVARCHAR(50) COLLATE Latin1_General_100_BIN2 NOT NULL,
        total_transfers INT NOT NULL,
        reporting_period DATE NOT NULL,
        source_file NVARCHAR(100),
        PRIMARY KEY (
            reporting_period,
            fuel_type,
            engine_displacement
        )
    );
END;
GO

-- 4. KBA transfers by fuel type

IF OBJECT_ID('dbo.kba_fz92_fuel', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.kba_fz92_fuel (
        fuel_type NVARCHAR(100) COLLATE Latin1_General_100_BIN2 NOT NULL,
        total_transfers INT NOT NULL,
        reporting_period DATE NOT NULL,
        source_file NVARCHAR(100),
        PRIMARY KEY (reporting_period, fuel_type)
    );
END;
GO

-- 5. KBA regional and emission statistics

IF OBJECT_ID('dbo.kba_fz93', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.kba_fz93 (
        reporting_period DATE NOT NULL,
        region NVARCHAR(100) COLLATE Latin1_General_100_BIN2 NOT NULL,
        category NVARCHAR(100) COLLATE Latin1_General_100_BIN2 NOT NULL,
        category_type NVARCHAR(50) COLLATE Latin1_General_100_BIN2 NOT NULL,
        parent_category NVARCHAR(100) COLLATE Latin1_General_100_BIN2 NOT NULL,
        total_transfers INT NOT NULL,
        source_file NVARCHAR(100),
        PRIMARY KEY (
            reporting_period,
            region,
            category,
            category_type,
            parent_category
        )
    );
END;
GO
-- 6. Equipment dimension table

IF OBJECT_ID('dbo.dim_equipment', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.dim_equipment (
        equipment_id INT PRIMARY KEY,
        equipment_name NVARCHAR(100)
            COLLATE Latin1_General_100_BIN2 NOT NULL UNIQUE
    );
END;
GO

-- 7. Vehicle-equipment bridge table

IF OBJECT_ID('dbo.bridge_vehicle_equipment', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.bridge_vehicle_equipment (
        vehicle_id NVARCHAR(50)
            COLLATE Latin1_General_100_BIN2 NOT NULL,
        equipment_id INT NOT NULL,

        PRIMARY KEY (vehicle_id, equipment_id),

        FOREIGN KEY (vehicle_id)
            REFERENCES dbo.vehicle_listings(id),

        FOREIGN KEY (equipment_id)
            REFERENCES dbo.dim_equipment(equipment_id)
    );
END;
GO

-- 8. Vehicle wheel size table

IF OBJECT_ID('dbo.vehicle_wheel_sizes', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.vehicle_wheel_sizes (
        vehicle_id NVARCHAR(50)
            COLLATE Latin1_General_100_BIN2 NOT NULL,
        wheel_size_inches SMALLINT NOT NULL,

        PRIMARY KEY (vehicle_id, wheel_size_inches),

        FOREIGN KEY (vehicle_id)
            REFERENCES dbo.vehicle_listings(id)
    );
END;
GO

-- Verify created tables

SELECT
    TABLE_SCHEMA,
    TABLE_NAME
FROM INFORMATION_SCHEMA.TABLES
WHERE TABLE_TYPE = 'BASE TABLE'
ORDER BY TABLE_NAME;
GO