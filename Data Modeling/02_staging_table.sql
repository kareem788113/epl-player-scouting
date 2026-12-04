/* =====================================================================
   FILE 02 of 04 - STAGING TABLE (landing area for the Excel import)
   Why : the Excel file has names ("Arsenal"), not IDs. SQL Server must first
         SEE the raw rows, then translate names -> ClubID / PositionID / PlayerID.
         The staging table has NO keys and NO constraints, so the import can
         never fail because of a rule - rules are enforced later by the model.
   Run : after File 01, BEFORE the Import Wizard.
   Note: columns use the EXACT Excel header names (48 columns, same order as the
         cleaned workbook). All numbers are FLOAT so the wizard never rejects a
         value; the load script (File 03) converts to the final precise types.
   ===================================================================== */
USE PL_Analytics_2025_26;
GO
IF OBJECT_ID(N'dbo.stg_PL_Cleaned') IS NULL
BEGIN
    CREATE TABLE dbo.stg_PL_Cleaned
    (
    [Name]                                    NVARCHAR(255) NULL,
    [Age]                                     FLOAT NULL,
    [Club]                                    NVARCHAR(255) NULL,
    [Position]                                NVARCHAR(255) NULL,
    [Market Value (1 June 2026)]              FLOAT NULL,
    [Minutes played]                          FLOAT NULL,
    [Goals]                                   FLOAT NULL,
    [Assists]                                 FLOAT NULL,
    [Yellow Cards]                            FLOAT NULL,
    [Red Cards]                               FLOAT NULL,
    [Saves per 90]                            FLOAT NULL,
    [Save Percentage]                         FLOAT NULL,
    [Goals Conceded per 90]                   FLOAT NULL,
    [Goals Prevented per 90]                  FLOAT NULL,
    [Penalty Saves]                           FLOAT NULL,
    [Error Lead to Goal]                      FLOAT NULL,
    [Successful Passes %]                     FLOAT NULL,
    [Accurate Long Balls %]                   FLOAT NULL,
    [Top Speed]                               FLOAT NULL,
    [Distance Covered per 90]                 FLOAT NULL,
    [Aerial Duels Won %]                      FLOAT NULL,
    [Defensive Contribution per 90]           FLOAT NULL,
    [Tackles per 90]                          FLOAT NULL,
    [Interceptions per 90]                    FLOAT NULL,
    [Blocked Shots per 90]                    FLOAT NULL,
    [Recoveries per 90]                       FLOAT NULL,
    [Clearances per 90]                       FLOAT NULL,
    [Successful Crosses %]                    FLOAT NULL,
    [Chance Created per 90]                   FLOAT NULL,
    [Expected Goals]                          FLOAT NULL,
    [Expected Assists]                        FLOAT NULL,
    [Successful Dribbles %]                   FLOAT NULL,
    [Line Breaking Passes per 90]             FLOAT NULL,
    [Shots per 90]                            FLOAT NULL,
    [Shots on Target per 90]                  FLOAT NULL,
    [Big Chances Created per 90]              FLOAT NULL,
    [Headed Shots per 90]                     FLOAT NULL,
    [Touches in Opposition Box per 90]        FLOAT NULL,
    [goal_contributions]                      FLOAT NULL,
    [g_plus_a_per_90]                         FLOAT NULL,
    [goals_assists_vs_xg_xa]                  FLOAT NULL,
    [attacking_contributions_per_90]          FLOAT NULL,
    [shot_conversion_rate]                    FLOAT NULL,
    [defensive_actions_per_90]                FLOAT NULL,
    [physical_output_score]                   FLOAT NULL,
    [passing_progression]                     FLOAT NULL,
    [gk_shots_on_target_faced_per_90]         FLOAT NULL,
    [position_group]                          NVARCHAR(255) NULL
    );
END
ELSE
    PRINT 'stg_PL_Cleaned already exists - left untouched (not dropped).';
GO
-- After the wizard finishes, this must return the number of data rows in Excel (418 expected):
SELECT COUNT(*) AS StagingRows FROM dbo.stg_PL_Cleaned;
GO
