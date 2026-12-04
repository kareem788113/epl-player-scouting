/* =====================================================================
   FILE 04 of 04 - VALIDATION QUERIES  (read-only: nothing is changed or deleted)
   Run : after File 03. Run the whole file, or one block at a time.
   Needs: the staging table dbo.stg_PL_Cleaned must still exist (checks V01, V03,
          V10-V12 compare the database against the original Excel rows).
          V12 and V13 use STRING_AGG -> SQL Server 2017 or later.
   How to read results: PASS / 0 rows = fine.  FAIL / any rows returned in the
   "should be empty" checks = investigate. Nothing here auto-corrects anything.
   ===================================================================== */
USE PL_Analytics_2025_26;
GO
SET NOCOUNT ON;

/* ---- SETUP: two small lookup tables used by several checks (temporary) ---- */
IF OBJECT_ID(N'tempdb..#RoleMap')  IS NOT NULL DROP TABLE #RoleMap;
IF OBJECT_ID(N'tempdb..#RoleRows') IS NOT NULL DROP TABLE #RoleRows;
IF OBJECT_ID(N'tempdb..#Phys')     IS NOT NULL DROP TABLE #Phys;

-- Position label -> the role fact that should hold that player (YOUR approved mapping)
CREATE TABLE #RoleMap (PositionName NVARCHAR(50) NOT NULL PRIMARY KEY, FactTable SYSNAME NOT NULL);
INSERT #RoleMap (PositionName, FactTable) VALUES
        (N'Keeper', N'Fact_GK'),
        (N'Centre-Back', N'Fact_CB'),
        (N'Left-Back', N'Fact_FullBack'),
        (N'Right-Back', N'Fact_FullBack'),
        (N'Defensive Midfielder', N'Fact_DM'),
        (N'Central Midfielder', N'Fact_CM'),
        (N'Attacking Midfielder', N'Fact_AM'),
        (N'Left Winger', N'Fact_FullWing'),
        (N'Right Winger', N'Fact_FullWing'),
        (N'Striker', N'Fact_Striker');

-- Every (PlayerID, role fact) pair that actually exists in the database
CREATE TABLE #RoleRows (PlayerID INT NOT NULL, FactTable SYSNAME NOT NULL);
INSERT #RoleRows (PlayerID, FactTable) SELECT PlayerID, N'Fact_GK' FROM dbo.Fact_GK;
INSERT #RoleRows (PlayerID, FactTable) SELECT PlayerID, N'Fact_CB' FROM dbo.Fact_CB;
INSERT #RoleRows (PlayerID, FactTable) SELECT PlayerID, N'Fact_FullBack' FROM dbo.Fact_FullBack;
INSERT #RoleRows (PlayerID, FactTable) SELECT PlayerID, N'Fact_DM' FROM dbo.Fact_DM;
INSERT #RoleRows (PlayerID, FactTable) SELECT PlayerID, N'Fact_CM' FROM dbo.Fact_CM;
INSERT #RoleRows (PlayerID, FactTable) SELECT PlayerID, N'Fact_AM' FROM dbo.Fact_AM;
INSERT #RoleRows (PlayerID, FactTable) SELECT PlayerID, N'Fact_FullWing' FROM dbo.Fact_FullWing;
INSERT #RoleRows (PlayerID, FactTable) SELECT PlayerID, N'Fact_Striker' FROM dbo.Fact_Striker;

-- TopSpeed / Distance from every fact that has them (used by the range flags)
CREATE TABLE #Phys (PlayerID INT NOT NULL, TopSpeed DECIMAL(5,2) NULL, DistanceCoveredPer90 DECIMAL(6,2) NULL);
INSERT #Phys (PlayerID, TopSpeed, DistanceCoveredPer90) SELECT PlayerID, TopSpeed, NULL FROM dbo.Fact_CB;
INSERT #Phys (PlayerID, TopSpeed, DistanceCoveredPer90) SELECT PlayerID, TopSpeed, DistanceCoveredPer90 FROM dbo.Fact_FullBack;
INSERT #Phys (PlayerID, TopSpeed, DistanceCoveredPer90) SELECT PlayerID, TopSpeed, DistanceCoveredPer90 FROM dbo.Fact_DM;
INSERT #Phys (PlayerID, TopSpeed, DistanceCoveredPer90) SELECT PlayerID, TopSpeed, DistanceCoveredPer90 FROM dbo.Fact_CM;
INSERT #Phys (PlayerID, TopSpeed, DistanceCoveredPer90) SELECT PlayerID, TopSpeed, DistanceCoveredPer90 FROM dbo.Fact_AM;
INSERT #Phys (PlayerID, TopSpeed, DistanceCoveredPer90) SELECT PlayerID, TopSpeed, DistanceCoveredPer90 FROM dbo.Fact_FullWing;
INSERT #Phys (PlayerID, TopSpeed, DistanceCoveredPer90) SELECT PlayerID, TopSpeed, DistanceCoveredPer90 FROM dbo.Fact_Striker;
GO

/* ===== V01  Row-count reconciliation: Excel rows = staging = DimPlayer = Fact_Player =====
   Checks : no player was lost or invented between Excel and the model.
   Concern: any FAIL means rows were dropped by a join or never imported. */
SELECT (SELECT COUNT(*) FROM dbo.stg_PL_Cleaned) AS StagingRows,
       (SELECT COUNT(*) FROM dbo.DimPlayer_EURm)      AS DimPlayerRows,
       (SELECT COUNT(*) FROM dbo.Fact_Player)    AS FactPlayerRows,
       (SELECT COUNT(*) FROM #RoleRows)          AS RoleFactRowsTotal,
       CASE WHEN (SELECT COUNT(*) FROM dbo.stg_PL_Cleaned) = (SELECT COUNT(*) FROM dbo.DimPlayer_EURm)
             AND (SELECT COUNT(*) FROM dbo.DimPlayer_EURm) = (SELECT COUNT(*) FROM dbo.Fact_Player)
             AND (SELECT COUNT(*) FROM dbo.Fact_Player) = (SELECT COUNT(*) FROM #RoleRows)
            THEN 'PASS' ELSE 'FAIL' END AS Status;

/* ===== V02  Dimension row counts =====
   Checks : 10 original positions, 20 Premier League clubs, one row per player.
   Concern: positions <> 10 means a label was misspelt/added; clubs <> 20 means a club name varies. */
SELECT N'DimPosition' AS TableName, COUNT(*) AS ActualRows, 10 AS ExpectedRows,
       CASE WHEN COUNT(*) = 10 THEN 'PASS' ELSE 'FAIL' END AS Status FROM dbo.DimPosition
UNION ALL SELECT N'DimClub',   COUNT(*), 20, CASE WHEN COUNT(*) = 20 THEN 'PASS' ELSE 'FAIL' END FROM dbo.DimClub
UNION ALL SELECT N'DimPlayer_EURm', COUNT(*), (SELECT COUNT(*) FROM dbo.stg_PL_Cleaned),
       CASE WHEN COUNT(*) = (SELECT COUNT(*) FROM dbo.stg_PL_Cleaned) THEN 'PASS' ELSE 'FAIL' END FROM dbo.DimPlayer_EURm;

/* ===== V03  Role-fact counts reconciled with the position mapping =====
   Checks : for each role fact, rows in the fact = players whose position maps to it = Excel rows with those positions.
   Concern: any mismatch = players missing from, or placed in, the wrong role table.
   Expected from the cleaned file: GK 32, CB 83, FullBack 74, DM 64, CM 18, AM 29, FullWing 67, Striker 51 (total 418). */
;WITH Actual AS (
        SELECT N'Fact_GK' AS FactTable, COUNT(*) AS ActualRows FROM dbo.Fact_GK
        UNION ALL SELECT N'Fact_CB' AS FactTable, COUNT(*) AS ActualRows FROM dbo.Fact_CB
        UNION ALL SELECT N'Fact_FullBack' AS FactTable, COUNT(*) AS ActualRows FROM dbo.Fact_FullBack
        UNION ALL SELECT N'Fact_DM' AS FactTable, COUNT(*) AS ActualRows FROM dbo.Fact_DM
        UNION ALL SELECT N'Fact_CM' AS FactTable, COUNT(*) AS ActualRows FROM dbo.Fact_CM
        UNION ALL SELECT N'Fact_AM' AS FactTable, COUNT(*) AS ActualRows FROM dbo.Fact_AM
        UNION ALL SELECT N'Fact_FullWing' AS FactTable, COUNT(*) AS ActualRows FROM dbo.Fact_FullWing
        UNION ALL SELECT N'Fact_Striker' AS FactTable, COUNT(*) AS ActualRows FROM dbo.Fact_Striker
), Expected AS (
    SELECT rm.FactTable, COUNT(*) AS ExpectedRows
    FROM dbo.DimPlayer_EURm dp
    JOIN dbo.DimPosition pos ON pos.PositionID = dp.PositionID
    JOIN #RoleMap rm         ON rm.PositionName = pos.PositionName
    GROUP BY rm.FactTable
), Src AS (
    SELECT rm.FactTable, COUNT(*) AS StagingRows
    FROM dbo.stg_PL_Cleaned s
    JOIN #RoleMap rm ON rm.PositionName = s.[Position]
    GROUP BY rm.FactTable
)
SELECT a.FactTable, e.ExpectedRows, a.ActualRows, s.StagingRows,
       CASE WHEN a.ActualRows = e.ExpectedRows AND a.ActualRows = s.StagingRows THEN 'PASS' ELSE 'FAIL' END AS Status
FROM Actual a
LEFT JOIN Expected e ON e.FactTable = a.FactTable
LEFT JOIN Src s      ON s.FactTable = a.FactTable
ORDER BY a.FactTable;

/* ===== V04  Duplicate players / names (should return 0 rows each) =====
   Checks : (a) same name twice, (b) names equal when case/accents are ignored, (c) stray spaces.
   Concern: (a)/(b) could be a real duplicate (the Tavernier problem) or two genuinely different people with one name - investigate, never auto-delete. */
SELECT N'V04a exact duplicate name' AS Check_, PlayerName, COUNT(*) AS Occurrences
FROM dbo.DimPlayer_EURm GROUP BY PlayerName HAVING COUNT(*) > 1;

SELECT N'V04b near-duplicate name (case/accent-insensitive)' AS Check_, MIN(PlayerName) AS ExampleName, COUNT(*) AS Occurrences
FROM dbo.DimPlayer_EURm GROUP BY PlayerName COLLATE Latin1_General_100_CI_AI HAVING COUNT(*) > 1;

SELECT N'V04c leading/trailing spaces' AS Check_, PlayerID, PlayerName
FROM dbo.DimPlayer_EURm WHERE PlayerName <> LTRIM(RTRIM(PlayerName));

/* ===== V05  Players appearing in MORE THAN ONE role fact (should be 0 rows) =====
   Concern: breaks the one-player-one-role grain; Power BI would double-count that player across role tables. */
SELECT rr.PlayerID, dp.PlayerName, COUNT(*) AS RoleFactsContainingPlayer,
       STRING_AGG(rr.FactTable, N', ') AS Facts
FROM #RoleRows rr JOIN dbo.DimPlayer_EURm dp ON dp.PlayerID = rr.PlayerID
GROUP BY rr.PlayerID, dp.PlayerName HAVING COUNT(*) > 1;

/* ===== V06  Players missing from every role fact (should be 0 rows) =====
   Concern: the player exists in DimPlayer but has no role statistics row (load skipped them). */
SELECT dp.PlayerID, dp.PlayerName, pos.PositionName
FROM dbo.DimPlayer_EURm dp
JOIN dbo.DimPosition pos ON pos.PositionID = dp.PositionID
LEFT JOIN #RoleRows rr   ON rr.PlayerID = dp.PlayerID
WHERE rr.PlayerID IS NULL;

/* ===== V07  Players in the WRONG role fact (should be 0 rows) =====
   Concern: position says one role, but the player's stats row sits in another table. */
SELECT dp.PlayerID, dp.PlayerName, pos.PositionName, rm.FactTable AS ExpectedFact, rr.FactTable AS ActualFact
FROM #RoleRows rr
JOIN dbo.DimPlayer_EURm   dp  ON dp.PlayerID = rr.PlayerID
JOIN dbo.DimPosition pos ON pos.PositionID = dp.PositionID
JOIN #RoleMap        rm  ON rm.PositionName = pos.PositionName
WHERE rr.FactTable <> rm.FactTable;

/* ===== V08  Orphans and FK health (all should return 0 rows) =====
   Checks : (a) fact rows whose PlayerID is not in DimPlayer, (b) DimPlayer rows pointing at a missing club/position,
            (c) foreign keys that are disabled or "not trusted" (e.g. loaded with checks off).
   Concern: orphans make Power BI relationships fail or silently drop rows. */
SELECT N'V08a orphan fact row' AS Check_, rr.FactTable, rr.PlayerID
FROM #RoleRows rr LEFT JOIN dbo.DimPlayer_EURm dp ON dp.PlayerID = rr.PlayerID WHERE dp.PlayerID IS NULL
UNION ALL
SELECT N'V08a orphan fact row', N'Fact_Player', fp.PlayerID
FROM dbo.Fact_Player fp LEFT JOIN dbo.DimPlayer_EURm dp ON dp.PlayerID = fp.PlayerID WHERE dp.PlayerID IS NULL;

SELECT N'V08b DimPlayer with missing club/position' AS Check_, dp.PlayerID, dp.PlayerName
FROM dbo.DimPlayer_EURm dp
LEFT JOIN dbo.DimClub c ON c.ClubID = dp.ClubID
LEFT JOIN dbo.DimPosition p ON p.PositionID = dp.PositionID
WHERE c.ClubID IS NULL OR p.PositionID IS NULL;

SELECT N'V08c FK disabled or not trusted' AS Check_, name AS ForeignKeyName, is_disabled, is_not_trusted
FROM sys.foreign_keys WHERE is_disabled = 1 OR is_not_trusted = 1;

/* ===== V09  Core fact completeness (every row should be 0) =====
   Concern: a player without a core row, or a core row without a player, or impossible minutes. */
SELECT N'Players missing from Fact_Player' AS Check_, COUNT(*) AS Issues
FROM dbo.DimPlayer_EURm dp LEFT JOIN dbo.Fact_Player fp ON fp.PlayerID = dp.PlayerID WHERE fp.PlayerID IS NULL
UNION ALL SELECT N'Fact_Player rows without a DimPlayer', COUNT(*)
FROM dbo.Fact_Player fp LEFT JOIN dbo.DimPlayer_EURm dp ON dp.PlayerID = fp.PlayerID WHERE dp.PlayerID IS NULL
UNION ALL SELECT N'Fact_Player rows with MinutesPlayed <= 0', COUNT(*) FROM dbo.Fact_Player WHERE MinutesPlayed <= 0
UNION ALL SELECT N'Fact_Player GoalContributions <> Goals + Assists', COUNT(*) FROM dbo.Fact_Player WHERE GoalContributions <> Goals + Assists;

/* ===== V10  Core engineered features vs the Excel/notebook values (should be 0 rows) =====
   Checks : SQL-calculated GoalContributions, GPlusAPer90, GoalsAssistsVsXGXA, AttackingContributionsPer90,
            ShotConversionRate equal the notebook's columns (tolerance 0.0001).
   Concern: a formula or rounding difference; or NULL in one source but not the other. */
SELECT dp.PlayerID, dp.PlayerName, v.Feature, v.DbValue, v.ExcelValue
FROM dbo.Fact_Player fp
JOIN dbo.DimPlayer_EURm dp ON dp.PlayerID = fp.PlayerID
JOIN dbo.DimClub   c  ON c.ClubID    = dp.ClubID
JOIN dbo.stg_PL_Cleaned s ON s.[Name] = dp.PlayerName AND s.[Club] = c.ClubName
CROSS APPLY (VALUES
    (N'GoalContributions',          CAST(fp.GoalContributions AS FLOAT),        s.[goal_contributions]),
    (N'GPlusAPer90',                CAST(fp.GPlusAPer90 AS FLOAT),              s.[g_plus_a_per_90]),
    (N'GoalsAssistsVsXGXA',         CAST(fp.GoalsAssistsVsXGXA AS FLOAT),       s.[goals_assists_vs_xg_xa]),
    (N'AttackingContributionsPer90',CAST(fp.AttackingContributionsPer90 AS FLOAT), s.[attacking_contributions_per_90]),
    (N'ShotConversionRate',         CAST(fp.ShotConversionRate AS FLOAT),       s.[shot_conversion_rate])
) AS v (Feature, DbValue, ExcelValue)
WHERE (v.DbValue IS NULL AND v.ExcelValue IS NOT NULL)
   OR (v.DbValue IS NOT NULL AND v.ExcelValue IS NULL)
   OR ABS(v.DbValue - v.ExcelValue) > 0.0001;

/* ===== V11  Role-level engineered features vs Excel (both queries should return 0 rows, except the one noted) =====
   V11a: GKShotsOnTargetFacedPer90, DefensiveActionsPer90 (CB and FullBack only), PhysicalOutputScore = notebook values.
         (DM and CM DefensiveActionsPer90 now = Tackles + Recoveries, so they are checked separately in V11c.)
   V11b: Excel feature values that have NO home column in the role facts (a value that was not carried over).
         EXPECTED: exactly 1 informational row - Marcus Tavernier's Line Breaking Passes (7.3), which came from the
         merged Attacking-Midfielder record and is not part of the approved Fact_FullWing columns. */
SELECT dp.PlayerID, dp.PlayerName, f.Feature, f.DbValue,
       CASE f.Feature WHEN N'GKShotsOnTargetFacedPer90' THEN s.[gk_shots_on_target_faced_per_90]
                      WHEN N'DefensiveActionsPer90'     THEN s.[defensive_actions_per_90]
                      ELSE s.[physical_output_score] END AS ExcelValue
FROM (
        SELECT PlayerID, N'GKShotsOnTargetFacedPer90' AS Feature, CAST(GKShotsOnTargetFacedPer90 AS FLOAT) AS DbValue FROM dbo.Fact_GK
        UNION ALL SELECT PlayerID, N'DefensiveActionsPer90', CAST(DefensiveActionsPer90 AS FLOAT) FROM dbo.Fact_CB
        UNION ALL SELECT PlayerID, N'DefensiveActionsPer90', CAST(DefensiveActionsPer90 AS FLOAT) FROM dbo.Fact_FullBack
        UNION ALL SELECT PlayerID, N'PhysicalOutputScore' AS Feature, CAST(PhysicalOutputScore AS FLOAT) AS DbValue FROM dbo.Fact_FullBack
        UNION ALL SELECT PlayerID, N'PhysicalOutputScore' AS Feature, CAST(PhysicalOutputScore AS FLOAT) AS DbValue FROM dbo.Fact_DM
        UNION ALL SELECT PlayerID, N'PhysicalOutputScore' AS Feature, CAST(PhysicalOutputScore AS FLOAT) AS DbValue FROM dbo.Fact_CM
        UNION ALL SELECT PlayerID, N'PhysicalOutputScore' AS Feature, CAST(PhysicalOutputScore AS FLOAT) AS DbValue FROM dbo.Fact_AM
        UNION ALL SELECT PlayerID, N'PhysicalOutputScore' AS Feature, CAST(PhysicalOutputScore AS FLOAT) AS DbValue FROM dbo.Fact_FullWing
        UNION ALL SELECT PlayerID, N'PhysicalOutputScore' AS Feature, CAST(PhysicalOutputScore AS FLOAT) AS DbValue FROM dbo.Fact_Striker
     ) AS f
JOIN dbo.DimPlayer_EURm dp ON dp.PlayerID = f.PlayerID
JOIN dbo.DimClub   c  ON c.ClubID    = dp.ClubID
JOIN dbo.stg_PL_Cleaned s ON s.[Name] = dp.PlayerName AND s.[Club] = c.ClubName
WHERE (f.DbValue IS NULL AND
        CASE f.Feature WHEN N'GKShotsOnTargetFacedPer90' THEN s.[gk_shots_on_target_faced_per_90]
                       WHEN N'DefensiveActionsPer90'     THEN s.[defensive_actions_per_90]
                       ELSE s.[physical_output_score] END IS NOT NULL)
   OR (f.DbValue IS NOT NULL AND
        CASE f.Feature WHEN N'GKShotsOnTargetFacedPer90' THEN s.[gk_shots_on_target_faced_per_90]
                       WHEN N'DefensiveActionsPer90'     THEN s.[defensive_actions_per_90]
                       ELSE s.[physical_output_score] END IS NULL)
   OR ABS(f.DbValue - CASE f.Feature WHEN N'GKShotsOnTargetFacedPer90' THEN s.[gk_shots_on_target_faced_per_90]
                                     WHEN N'DefensiveActionsPer90'     THEN s.[defensive_actions_per_90]
                                     ELSE s.[physical_output_score] END) > 0.0001;

SELECT s.[Name], s.[Position], N'Excel feature value with no column in the role fact' AS Note, v.Feature, v.ExcelValue
FROM dbo.stg_PL_Cleaned s
CROSS APPLY (VALUES
    (N'defensive_actions_per_90',   s.[defensive_actions_per_90],  CASE WHEN s.[Position] IN (N'Centre-Back',N'Left-Back',N'Right-Back',N'Defensive Midfielder') THEN 1 ELSE 0 END),
    (N'physical_output_score',      s.[physical_output_score],     CASE WHEN s.[Position] IN (N'Left-Back',N'Right-Back',N'Defensive Midfielder',N'Central Midfielder',N'Attacking Midfielder',N'Left Winger',N'Right Winger',N'Striker') THEN 1 ELSE 0 END),
    (N'gk_shots_on_target_faced_per_90', s.[gk_shots_on_target_faced_per_90], CASE WHEN s.[Position] = N'Keeper' THEN 1 ELSE 0 END),
    (N'passing_progression (= Line Breaking Passes per 90)', s.[passing_progression], CASE WHEN s.[Position] IN (N'Defensive Midfielder',N'Central Midfielder',N'Attacking Midfielder') THEN 1 ELSE 0 END)
) AS v (Feature, ExcelValue, HasHome)
WHERE v.ExcelValue IS NOT NULL AND v.HasHome = 0;

/* ===== V11c  DM and CM DefensiveActionsPer90 = Tackles/90 + Recoveries/90 (revision decision 2; should be 0 rows) =====
   Checks : the stored value equals Excel [Tackles per 90] + [Recoveries per 90] for every DM and CM, NULL included.
   Concern: a row means the computed column still has the old 4-input formula or the wrong inputs. */
SELECT dp.PlayerID, dp.PlayerName, f.DefensiveActionsPer90 AS DbValue, s.[Tackles per 90] + s.[Recoveries per 90] AS ExpectedFromExcel
FROM (SELECT PlayerID, CAST(DefensiveActionsPer90 AS FLOAT) AS DefensiveActionsPer90 FROM dbo.Fact_DM
      UNION ALL SELECT PlayerID, CAST(DefensiveActionsPer90 AS FLOAT) FROM dbo.Fact_CM) AS f
JOIN dbo.DimPlayer_EURm dp ON dp.PlayerID = f.PlayerID
JOIN dbo.DimClub c         ON c.ClubID = dp.ClubID
JOIN dbo.stg_PL_Cleaned s  ON s.[Name] = dp.PlayerName AND s.[Club] = c.ClubName
WHERE (f.DefensiveActionsPer90 IS NULL AND s.[Tackles per 90] + s.[Recoveries per 90] IS NOT NULL)
   OR (f.DefensiveActionsPer90 IS NOT NULL AND s.[Tackles per 90] + s.[Recoveries per 90] IS NULL)
   OR ABS(f.DefensiveActionsPer90 - (s.[Tackles per 90] + s.[Recoveries per 90])) > 0.0001;

/* ===== V12  Data preservation: every approved base metric vs the Excel rows =====
   Checks : for each (fact, column): number of non-NULL values and the SUM in the fact table equal those of the
            Excel rows for that role. Catches truncation, rounding, wrong column mapping, lost rows, NULL turned into 0.
   Concern: any FAIL row. (NULL->0 would keep the sum but raise FactNonNull above SrcNonNull.) */
DECLARE @map TABLE (FactTable SYSNAME NOT NULL, FactColumn SYSNAME NOT NULL, SrcColumn NVARCHAR(128) NOT NULL);
INSERT @map (FactTable, FactColumn, SrcColumn) VALUES
        ('Fact_Player','MinutesPlayed',N'Minutes played'), ('Fact_Player','Goals',N'Goals'), ('Fact_Player','Assists',N'Assists'),
        ('Fact_Player','YellowCards',N'Yellow Cards'), ('Fact_Player','RedCards',N'Red Cards'), ('Fact_GK','SavesPer90',N'Saves per 90'),
        ('Fact_GK','SavePct',N'Save Percentage'), ('Fact_GK','GoalsConcededPer90',N'Goals Conceded per 90'), ('Fact_GK','GoalsPreventedPer90',N'Goals Prevented per 90'),
        ('Fact_GK','PenaltySaves',N'Penalty Saves'), ('Fact_GK','ErrorsLeadingToGoal',N'Error Lead to Goal'), ('Fact_GK','SuccessfulPassPct',N'Successful Passes %'),
        ('Fact_GK','AccurateLongBallPct',N'Accurate Long Balls %'), ('Fact_CB','TopSpeed',N'Top Speed'), ('Fact_CB','SuccessfulPassPct',N'Successful Passes %'),
        ('Fact_CB','AccurateLongBallPct',N'Accurate Long Balls %'), ('Fact_CB','AerialDuelsWonPct',N'Aerial Duels Won %'), ('Fact_CB','DefensiveContributionPer90',N'Defensive Contribution per 90'),
        ('Fact_CB','TacklesPer90',N'Tackles per 90'), ('Fact_CB','InterceptionsPer90',N'Interceptions per 90'), ('Fact_CB','BlockedShotsPer90',N'Blocked Shots per 90'),
        ('Fact_CB','RecoveriesPer90',N'Recoveries per 90'), ('Fact_CB','ClearancesPer90',N'Clearances per 90'), ('Fact_FullBack','TopSpeed',N'Top Speed'),
        ('Fact_FullBack','DistanceCoveredPer90',N'Distance Covered per 90'), ('Fact_FullBack','SuccessfulPassPct',N'Successful Passes %'), ('Fact_FullBack','SuccessfulCrossPct',N'Successful Crosses %'),
        ('Fact_FullBack','ChanceCreatedPer90',N'Chance Created per 90'), ('Fact_FullBack','ExpectedAssists',N'Expected Assists'), ('Fact_FullBack','ExpectedGoals',N'Expected Goals'),
        ('Fact_FullBack','SuccessfulDribblePct',N'Successful Dribbles %'), ('Fact_FullBack','DefensiveContributionPer90',N'Defensive Contribution per 90'), ('Fact_FullBack','TacklesPer90',N'Tackles per 90'),
        ('Fact_FullBack','InterceptionsPer90',N'Interceptions per 90'), ('Fact_FullBack','RecoveriesPer90',N'Recoveries per 90'), ('Fact_FullBack','ClearancesPer90',N'Clearances per 90'),
        ('Fact_DM','ExpectedGoals',N'Expected Goals'), ('Fact_DM','ExpectedAssists',N'Expected Assists'), ('Fact_DM','TopSpeed',N'Top Speed'),
        ('Fact_DM','DistanceCoveredPer90',N'Distance Covered per 90'), ('Fact_DM','SuccessfulPassPct',N'Successful Passes %'), ('Fact_DM','AccurateLongBallPct',N'Accurate Long Balls %'),
        ('Fact_DM','AerialDuelsWonPct',N'Aerial Duels Won %'), ('Fact_DM','DefensiveContributionPer90',N'Defensive Contribution per 90'), ('Fact_DM','TacklesPer90',N'Tackles per 90'),
        ('Fact_DM','InterceptionsPer90',N'Interceptions per 90'), ('Fact_DM','BlockedShotsPer90',N'Blocked Shots per 90'), ('Fact_DM','RecoveriesPer90',N'Recoveries per 90'),
        ('Fact_DM','ClearancesPer90',N'Clearances per 90'), ('Fact_DM','LineBreakingPassesPer90',N'Line Breaking Passes per 90'), ('Fact_CM','ExpectedGoals',N'Expected Goals'),
        ('Fact_CM','ExpectedAssists',N'Expected Assists'), ('Fact_CM','TopSpeed',N'Top Speed'), ('Fact_CM','DistanceCoveredPer90',N'Distance Covered per 90'),
        ('Fact_CM','SuccessfulPassPct',N'Successful Passes %'), ('Fact_CM','LineBreakingPassesPer90',N'Line Breaking Passes per 90'), ('Fact_CM','ChanceCreatedPer90',N'Chance Created per 90'),
        ('Fact_CM','SuccessfulDribblePct',N'Successful Dribbles %'), ('Fact_CM','TacklesPer90',N'Tackles per 90'), ('Fact_CM','RecoveriesPer90',N'Recoveries per 90'),
        ('Fact_CM','DefensiveContributionPer90',N'Defensive Contribution per 90'), ('Fact_AM','ExpectedGoals',N'Expected Goals'), ('Fact_AM','ExpectedAssists',N'Expected Assists'),
        ('Fact_AM','ShotsPer90',N'Shots per 90'), ('Fact_AM','ShotsOnTargetPer90',N'Shots on Target per 90'), ('Fact_AM','TopSpeed',N'Top Speed'),
        ('Fact_AM','DistanceCoveredPer90',N'Distance Covered per 90'), ('Fact_AM','SuccessfulPassPct',N'Successful Passes %'), ('Fact_AM','LineBreakingPassesPer90',N'Line Breaking Passes per 90'),
        ('Fact_AM','BigChancesCreatedPer90',N'Big Chances Created per 90'), ('Fact_AM','SuccessfulDribblePct',N'Successful Dribbles %'), ('Fact_AM','DefensiveContributionPer90',N'Defensive Contribution per 90'),
        ('Fact_AM','RecoveriesPer90',N'Recoveries per 90'), ('Fact_FullWing','ExpectedGoals',N'Expected Goals'), ('Fact_FullWing','ExpectedAssists',N'Expected Assists'),
        ('Fact_FullWing','ShotsPer90',N'Shots per 90'), ('Fact_FullWing','ShotsOnTargetPer90',N'Shots on Target per 90'), ('Fact_FullWing','TopSpeed',N'Top Speed'),
        ('Fact_FullWing','DistanceCoveredPer90',N'Distance Covered per 90'), ('Fact_FullWing','SuccessfulPassPct',N'Successful Passes %'), ('Fact_FullWing','BigChancesCreatedPer90',N'Big Chances Created per 90'),
        ('Fact_FullWing','SuccessfulCrossPct',N'Successful Crosses %'), ('Fact_FullWing','SuccessfulDribblePct',N'Successful Dribbles %'), ('Fact_FullWing','DefensiveContributionPer90',N'Defensive Contribution per 90'),
        ('Fact_FullWing','TacklesPer90',N'Tackles per 90'), ('Fact_FullWing','RecoveriesPer90',N'Recoveries per 90'), ('Fact_Striker','ExpectedGoals',N'Expected Goals'),
        ('Fact_Striker','ExpectedAssists',N'Expected Assists'), ('Fact_Striker','ShotsPer90',N'Shots per 90'), ('Fact_Striker','ShotsOnTargetPer90',N'Shots on Target per 90'),
        ('Fact_Striker','HeadedShotsPer90',N'Headed Shots per 90'), ('Fact_Striker','TopSpeed',N'Top Speed'), ('Fact_Striker','DistanceCoveredPer90',N'Distance Covered per 90'),
        ('Fact_Striker','SuccessfulPassPct',N'Successful Passes %'), ('Fact_Striker','ChanceCreatedPer90',N'Chance Created per 90'), ('Fact_Striker','AerialDuelsWonPct',N'Aerial Duels Won %'),
        ('Fact_Striker','SuccessfulDribblePct',N'Successful Dribbles %'), ('Fact_Striker','TouchesInOppositionBoxPer90',N'Touches in Opposition Box per 90'), ('Fact_Striker','DefensiveContributionPer90',N'Defensive Contribution per 90'),
        ('Fact_Striker','TacklesPer90',N'Tackles per 90'), ('Fact_Striker','RecoveriesPer90',N'Recoveries per 90');

DECLARE @sql NVARCHAR(MAX);
SELECT @sql = STRING_AGG(CAST(
      N'SELECT N''' + m.FactTable + N''' AS FactTable, N''' + m.FactColumn + N''' AS FactColumn, '
    + N'(SELECT COUNT(' + QUOTENAME(m.FactColumn) + N') FROM dbo.' + QUOTENAME(m.FactTable) + N') AS FactNonNull, '
    + N'(SELECT COUNT(' + QUOTENAME(m.SrcColumn) + N') FROM dbo.stg_PL_Cleaned AS s WHERE ' + f.RoleFilter + N') AS SrcNonNull, '
    + N'(SELECT SUM(CAST(' + QUOTENAME(m.FactColumn) + N' AS FLOAT)) FROM dbo.' + QUOTENAME(m.FactTable) + N') AS FactSum, '
    + N'(SELECT SUM(CAST(' + QUOTENAME(m.SrcColumn) + N' AS FLOAT)) FROM dbo.stg_PL_Cleaned AS s WHERE ' + f.RoleFilter + N') AS SrcSum'
    AS NVARCHAR(MAX)), N' UNION ALL ')
FROM @map AS m
CROSS APPLY (SELECT CASE WHEN m.FactTable = N'Fact_Player' THEN N'1 = 1'
                    ELSE N's.[Position] IN (' + ISNULL((SELECT STRING_AGG(CAST(N'N''' + rm.PositionName + N'''' AS NVARCHAR(MAX)), N',')
                                                        FROM #RoleMap rm WHERE rm.FactTable = m.FactTable), N'NULL') + N')'
               END AS RoleFilter) AS f;

SET @sql = N'SELECT FactTable, FactColumn, FactNonNull, SrcNonNull, FactSum, SrcSum, '
         + N'CASE WHEN FactNonNull = SrcNonNull AND ABS(ISNULL(FactSum, 0) - ISNULL(SrcSum, 0)) < 0.001 THEN N''PASS'' ELSE N''FAIL'' END AS Status '
         + N'FROM (' + @sql + N') AS t ORDER BY Status, FactTable, FactColumn;';
EXEC sys.sp_executesql @sql;

/* ===== V13  NULL profile of every table (reporting, not pass/fail) =====
   Checks : how many NULLs each column holds. NULL = "not available in source / not applicable" - never 0.
   Concern: a column that is 100% NULL inside its own role fact, or a NOT NULL-by-design column showing NULLs.
   Expected pattern: NULLs inside role facts are small (e.g. FullWing BigChancesCreatedPer90 has 7); the large NULL
   counts live in Fact_Player's role-specific features (AttackingContributionsPer90 is NULL for all non-strikers). */
DECLARE @sql2 NVARCHAR(MAX);
SELECT @sql2 = STRING_AGG(CAST(
      N'SELECT N''' + t.name + N''' AS TableName, N''' + c.name + N''' AS ColumnName, COUNT(*) AS TotalRows, '
    + N'COUNT(*) - COUNT(' + QUOTENAME(c.name) + N') AS NullRows FROM dbo.' + QUOTENAME(t.name)
    AS NVARCHAR(MAX)), N' UNION ALL ') WITHIN GROUP (ORDER BY t.name, c.column_id)
FROM sys.tables t
JOIN sys.columns c ON c.object_id = t.object_id
WHERE t.schema_id = SCHEMA_ID(N'dbo') AND t.name IN (N'DimPlayer_EURm',N'DimClub',N'DimPosition',N'Fact_Player',N'Fact_GK',N'Fact_CB',N'Fact_FullBack',N'Fact_DM',N'Fact_CM',N'Fact_AM',N'Fact_FullWing',N'Fact_Striker');

SET @sql2 = N'SELECT TableName, ColumnName, TotalRows, NullRows, CAST(100.0 * NullRows / NULLIF(TotalRows, 0) AS DECIMAL(5,1)) AS NullPct '
          + N'FROM (' + @sql2 + N') AS t ORDER BY TableName, NullPct DESC, ColumnName;';
EXEC sys.sp_executesql @sql2;

/* ===== V14  Where the Fact_Player derived features are available, by position (reporting) =====
   Expected: GoalsAssistsVsXGXA has no values for Centre-Back / Keeper (no xG/xA in source);
             AttackingContributionsPer90 only for Strikers; ShotConversionRate only for AM, wingers, Strikers.
   Concern: counts that differ from this pattern. Power BI measures must ignore NULL, never treat it as 0. */
SELECT pos.PositionName, COUNT(*) AS Players,
       COUNT(fp.GoalsAssistsVsXGXA)       AS Has_GoalsAssistsVsXGXA,
       COUNT(fp.AttackingContributionsPer90) AS Has_AttackingContributions,
       COUNT(fp.ShotConversionRate)       AS Has_ShotConversion
FROM dbo.Fact_Player fp
JOIN dbo.DimPlayer_EURm dp    ON dp.PlayerID = fp.PlayerID
JOIN dbo.DimPosition pos ON pos.PositionID = dp.PositionID
GROUP BY pos.PositionName ORDER BY pos.PositionName;

/* ===== V15  Out-of-range / suspicious-value FLAGS (flags only - nothing is changed) =====
   Concern: these are candidates to LOOK AT, not errors. Tiny minutes make per-90 and rate stats unstable;
   extreme speed/distance/xG gaps may be genuine, or a data-provider gap (the notebook already flagged some). */
SELECT FlagName, PlayerID, PlayerName, FlagValue
FROM (
    SELECT N'Small sample: MinutesPlayed < 270' AS FlagName, dp.PlayerID, dp.PlayerName, CAST(fp.MinutesPlayed AS FLOAT) AS FlagValue
    FROM dbo.Fact_Player fp JOIN dbo.DimPlayer_EURm dp ON dp.PlayerID = fp.PlayerID WHERE fp.MinutesPlayed < 270
    UNION ALL SELECT N'ShotConversionRate > 0.35', dp.PlayerID, dp.PlayerName, CAST(fp.ShotConversionRate AS FLOAT)
    FROM dbo.Fact_Player fp JOIN dbo.DimPlayer_EURm dp ON dp.PlayerID = fp.PlayerID WHERE fp.ShotConversionRate > 0.35
    UNION ALL SELECT N'|Goals+Assists - (xG+xA)| > 10', dp.PlayerID, dp.PlayerName, CAST(fp.GoalsAssistsVsXGXA AS FLOAT)
    FROM dbo.Fact_Player fp JOIN dbo.DimPlayer_EURm dp ON dp.PlayerID = fp.PlayerID WHERE ABS(fp.GoalsAssistsVsXGXA) > 10
    UNION ALL SELECT N'YellowCards >= 10', dp.PlayerID, dp.PlayerName, CAST(fp.YellowCards AS FLOAT)
    FROM dbo.Fact_Player fp JOIN dbo.DimPlayer_EURm dp ON dp.PlayerID = fp.PlayerID WHERE fp.YellowCards >= 10
    UNION ALL SELECT N'RedCards >= 2', dp.PlayerID, dp.PlayerName, CAST(fp.RedCards AS FLOAT)
    FROM dbo.Fact_Player fp JOIN dbo.DimPlayer_EURm dp ON dp.PlayerID = fp.PlayerID WHERE fp.RedCards >= 2
    UNION ALL SELECT N'Age < 18 or > 38', PlayerID, PlayerName, CAST(Age AS FLOAT) FROM dbo.DimPlayer_EURm WHERE Age < 18 OR Age > 38
    UNION ALL SELECT N'TopSpeed outside 30-37 km/h', dp.PlayerID, dp.PlayerName, CAST(p.TopSpeed AS FLOAT)
    FROM #Phys p JOIN dbo.DimPlayer_EURm dp ON dp.PlayerID = p.PlayerID WHERE p.TopSpeed < 30 OR p.TopSpeed > 37
    UNION ALL SELECT N'DistanceCoveredPer90 outside 10-15 km', dp.PlayerID, dp.PlayerName, CAST(p.DistanceCoveredPer90 AS FLOAT)
    FROM #Phys p JOIN dbo.DimPlayer_EURm dp ON dp.PlayerID = p.PlayerID WHERE p.DistanceCoveredPer90 < 10 OR p.DistanceCoveredPer90 > 15
    UNION ALL SELECT N'GK GoalsPreventedPer90 outside -2..2', dp.PlayerID, dp.PlayerName, CAST(g.GoalsPreventedPer90 AS FLOAT)
    FROM dbo.Fact_GK g JOIN dbo.DimPlayer_EURm dp ON dp.PlayerID = g.PlayerID WHERE g.GoalsPreventedPer90 < -2 OR g.GoalsPreventedPer90 > 2
    UNION ALL SELECT N'GK SavePct < 50', dp.PlayerID, dp.PlayerName, CAST(g.SavePct AS FLOAT)
    FROM dbo.Fact_GK g JOIN dbo.DimPlayer_EURm dp ON dp.PlayerID = g.PlayerID WHERE g.SavePct < 50
) AS flags
ORDER BY FlagName, PlayerName;

/* ===== V16  Star-join test =====
   Checks : every player can be reached from Fact_Player through DimPlayer to BOTH DimClub and DimPosition.
   Concern: result lower than DimPlayer row count = a relationship that Power BI would silently lose. */
SELECT COUNT(*) AS PlayersReachingAllDimensions, (SELECT COUNT(*) FROM dbo.DimPlayer_EURm) AS DimPlayerRows,
       CASE WHEN COUNT(*) = (SELECT COUNT(*) FROM dbo.DimPlayer_EURm) THEN 'PASS' ELSE 'FAIL' END AS Status
FROM dbo.Fact_Player fp
JOIN dbo.DimPlayer_EURm   dp  ON dp.PlayerID  = fp.PlayerID
JOIN dbo.DimClub     c   ON c.ClubID     = dp.ClubID
JOIN dbo.DimPosition pos ON pos.PositionID = dp.PositionID;

/* ===== V17  Squad-size sanity per club (flag only) =====
   Concern: a club with very few/many rows may point to a misspelt club name or missing players. */
SELECT c.ClubName, COUNT(*) AS Players,
       CASE WHEN COUNT(*) < 15 OR COUNT(*) > 30 THEN 'LOOK' ELSE 'ok' END AS Flag
FROM dbo.DimPlayer_EURm dp JOIN dbo.DimClub c ON c.ClubID = dp.ClubID
GROUP BY c.ClubName ORDER BY Players DESC;

/* ===== V18  Market values unchanged and labelled in EUR millions (revision decision 8) =====
   Checks : the table name carries the unit; the stored values equal the Excel values exactly (no conversion).
   Concern: FAIL means a value was altered or a row is missing. */
SELECT (SELECT SUM(CAST(MarketValue AS FLOAT)) FROM dbo.DimPlayer_EURm)                     AS DbSum,
       (SELECT SUM(s.[Market Value (1 June 2026)]) FROM dbo.stg_PL_Cleaned s)           AS ExcelSum,
       (SELECT COUNT(*) FROM dbo.DimPlayer_EURm)                                         AS DbRows,
       CASE WHEN (SELECT SUM(CAST(MarketValue AS FLOAT)) FROM dbo.DimPlayer_EURm)
                 = (SELECT SUM(s.[Market Value (1 June 2026)]) FROM dbo.stg_PL_Cleaned s)
            THEN 'PASS' ELSE 'FAIL' END AS Status;
GO
