IF DB_ID('UsedCarMarketGermany') IS NULL
    CREATE DATABASE UsedCarMarketGermany;
GO

USE UsedCarMarketGermany;
GO

SELECT DB_NAME() AS current_database;