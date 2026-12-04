/* =====================================================================
   FILE 05 - REVISION 1 MIGRATION (run on the database you ALREADY built)
   Applies only the changes the eight decisions require:
     A. DimPlayer  -> DimPlayer_EURm   (decision 8: unit in the table name)
     B. Fact_DM.DefensiveActionsPer90  = TacklesPer90 + RecoveriesPer90   (decision 2)
     C. Fact_CM.DefensiveActionsPer90  = TacklesPer90 + RecoveriesPer90   (decision 2, new column)
   Safe: no DROP TABLE, no data loaded or deleted, no value changed.
         Each step checks first and is harmless if run twice.
   Not touched: PlayerID, primary keys, foreign keys, relationships, the other
         tables and columns, staging table, all NULLs.
   ===================================================================== */
USE PL_Analytics_2025_26;
GO

/* ---- A. Rename DimPlayer -> DimPlayer_EURm ---------------------------------
   sp_rename changes the label only. The data, the PlayerID values, the primary
   key and all 9 foreign keys that point at it keep working (SQL Server tracks
   them by internal id, not by name). Constraint/index names that contain
   "DimPlayer" are left as they are - they are just labels.                   */
IF OBJECT_ID(N'dbo.DimPlayer') IS NOT NULL AND OBJECT_ID(N'dbo.DimPlayer_EURm') IS NULL
BEGIN
    EXEC sp_rename N'dbo.DimPlayer', N'DimPlayer_EURm';
    PRINT 'A: DimPlayer renamed to DimPlayer_EURm.';
END
ELSE IF OBJECT_ID(N'dbo.DimPlayer_EURm') IS NOT NULL
    PRINT 'A: already applied - DimPlayer_EURm exists. Nothing to do.';
ELSE
    PRINT 'A: neither DimPlayer nor DimPlayer_EURm found - check you are in the right database.';
GO

/* ---- B. Fact_DM: change the computed column's formula -----------------------
   A computed column's formula cannot be edited in place, so the column is
   dropped and re-added. It holds no source data (SQL Server derives it from
   TacklesPer90 and RecoveriesPer90), so nothing is lost. Safety net: the old
   values are first copied into a backup table you can delete later.           */
IF EXISTS (SELECT 1 FROM sys.computed_columns
           WHERE object_id = OBJECT_ID(N'dbo.Fact_DM')
             AND name = N'DefensiveActionsPer90'
             AND definition LIKE N'%InterceptionsPer90%')
BEGIN
    BEGIN TRY
        BEGIN TRANSACTION;
        IF OBJECT_ID(N'dbo.bak_Fact_DM_DefensiveActions_old') IS NULL
            SELECT PlayerID, DefensiveActionsPer90 AS DefensiveActionsPer90_OldFourInput
            INTO dbo.bak_Fact_DM_DefensiveActions_old
            FROM dbo.Fact_DM;
        ALTER TABLE dbo.Fact_DM DROP COLUMN DefensiveActionsPer90;
        ALTER TABLE dbo.Fact_DM ADD DefensiveActionsPer90
            AS (CONVERT(DECIMAL(7,2), TacklesPer90 + RecoveriesPer90)) PERSISTED;
        COMMIT TRANSACTION;
        PRINT 'B: Fact_DM.DefensiveActionsPer90 now = TacklesPer90 + RecoveriesPer90 (old values backed up).';
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END
ELSE
    PRINT 'B: Fact_DM already uses the new formula (or the column is missing). Nothing to do.';
GO

/* ---- C. Fact_CM: add the same defensive metric -------------------------------
   Purely additive: a new computed column. Existing CM columns and rows are untouched. */
IF COL_LENGTH(N'dbo.Fact_CM', N'DefensiveActionsPer90') IS NULL
BEGIN
    ALTER TABLE dbo.Fact_CM ADD DefensiveActionsPer90
        AS (CONVERT(DECIMAL(7,2), TacklesPer90 + RecoveriesPer90)) PERSISTED;
    PRINT 'C: Fact_CM.DefensiveActionsPer90 added.';
END
ELSE
    PRINT 'C: Fact_CM.DefensiveActionsPer90 already exists. Nothing to do.';
GO

/* ---- VERIFY (read-only) ----------------------------------------------------- */
-- 1. Formulas of the four DefensiveActionsPer90 columns
--    expect: CB and FullBack contain Interceptions and Clearances; DM and CM contain only Tackles and Recoveries
SELECT OBJECT_NAME(object_id) AS TableName, name AS ColumnName, definition
FROM sys.computed_columns
WHERE name = N'DefensiveActionsPer90'
ORDER BY TableName;

-- 2. All foreign keys still point at the renamed dimension. Expect 9 rows
--    (Fact_Player + 8 role facts).
SELECT fk.name AS ForeignKey, OBJECT_NAME(fk.parent_object_id) AS FromTable,
       OBJECT_NAME(fk.referenced_object_id) AS ToTable, fk.is_disabled, fk.is_not_trusted
FROM sys.foreign_keys fk
WHERE fk.referenced_object_id = OBJECT_ID(N'dbo.DimPlayer_EURm');

-- 3. Row counts must be unchanged (418 players; DM 64; CM 18) and the new
--    metric is filled where both inputs exist (DM 64, CM 18 - these two roles have no NULL tackles/recoveries).
SELECT (SELECT COUNT(*) FROM dbo.DimPlayer_EURm) AS Players,
       (SELECT COUNT(*) FROM dbo.Fact_DM) AS DM_Rows,
       (SELECT COUNT(DefensiveActionsPer90) FROM dbo.Fact_DM) AS DM_WithMetric,
       (SELECT COUNT(*) FROM dbo.Fact_CM) AS CM_Rows,
       (SELECT COUNT(DefensiveActionsPer90) FROM dbo.Fact_CM) AS CM_WithMetric;
GO
