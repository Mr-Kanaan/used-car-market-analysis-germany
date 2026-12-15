-- 03. Validate KBA Data Import
-- Verify imported row counts against expected records.

USE UsedCarMarketGermany;
GO

SELECT 'kba_fz91' AS table_name,
       COUNT(*) AS imported_rows,
       832 AS expected_rows
FROM dbo.kba_fz91

UNION ALL

SELECT 'kba_fz92_engine', COUNT(*), 80
FROM dbo.kba_fz92_engine

UNION ALL

SELECT 'kba_fz92_fuel', COUNT(*), 70
FROM dbo.kba_fz92_fuel

UNION ALL

SELECT 'kba_fz93', COUNT(*), 10134
FROM dbo.kba_fz93;

-- Expected total: 11,116 records.
-- Reporting period: January to October 2026.