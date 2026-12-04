
USE PL_Analytics_2025_26;
GO
SET NOCOUNT ON;

-- Make sure the imported table exists
IF OBJECT_ID('dbo.premier_league_cleaned', 'U') IS NULL
BEGIN
    THROW 50001, 'premier_league_cleaned does not exist.', 1;
END;

-- Make sure staging exists
IF OBJECT_ID('dbo.stg_PL_Cleaned', 'U') IS NULL
BEGIN
    THROW 50002, 'stg_PL_Cleaned does not exist.', 1;
END;

-- Prevent accidental duplicate loading
IF (SELECT COUNT(*) FROM dbo.stg_PL_Cleaned) > 0
BEGIN
    THROW 50003, 'Staging is not empty. Loading cancelled to prevent duplicates.', 1;
END;

-- Make sure the imported table contains data
IF (SELECT COUNT(*) FROM dbo.premier_league_cleaned) = 0
BEGIN
    THROW 50004, 'Import table is empty.', 1;
END;

BEGIN TRY
    BEGIN TRANSACTION;

    INSERT INTO dbo.stg_PL_Cleaned
    (
        [Name],
        [Age],
        [Club],
        [Position],
        [Market Value (1 June 2026)],
        [Minutes played],
        [Goals],
        [Assists],
        [Yellow Cards],
        [Red Cards],
        [Saves per 90],
        [Save Percentage],
        [Goals Conceded per 90],
        [Goals Prevented per 90],
        [Penalty Saves],
        [Error Lead to Goal],
        [Successful Passes %],
        [Accurate Long Balls %],
        [Top Speed],
        [Distance Covered per 90],
        [Aerial Duels Won %],
        [Defensive Contribution per 90],
        [Tackles per 90],
        [Interceptions per 90],
        [Blocked Shots per 90],
        [Recoveries per 90],
        [Clearances per 90],
        [Successful Crosses %],
        [Chance Created per 90],
        [Expected Goals],
        [Expected Assists],
        [Successful Dribbles %],
        [Line Breaking Passes per 90],
        [Shots per 90],
        [Shots on Target per 90],
        [Big Chances Created per 90],
        [Headed Shots per 90],
        [Touches in Opposition Box per 90],
        [goal_contributions],
        [g_plus_a_per_90],
        [goals_assists_vs_xg_xa],
        [attacking_contributions_per_90],
        [shot_conversion_rate],
        [defensive_actions_per_90],
        [physical_output_score],
        [passing_progression],
        [gk_shots_on_target_faced_per_90],
        [position_group]
    )
    SELECT
        [Name],
        [Age],
        [Club],
        [Position],
        [Market_Value_1_June_2026],
        [Minutes_played],
        [Goals],
        [Assists],
        [Yellow_Cards],
        [Red_Cards],
        [Saves_per_90],
        [Save_Percentage],
        [Goals_Conceded_per_90],
        [Goals_Prevented_per_90],
        [Penalty_Saves],
        [Error_Lead_to_Goal],
        [Successful_Passes],
        [Accurate_Long_Balls],
        [Top_Speed],
        [Distance_Covered_per_90],
        [Aerial_Duels_Won],
        [Defensive_Contribution_per_90],
        [Tackles_per_90],
        [Interceptions_per_90],
        [Blocked_Shots_per_90],
        [Recoveries_per_90],
        [Clearances_per_90],
        [Successful_Crosses],
        [Chance_Created_per_90],
        [Expected_Goals],
        [Expected_Assists],
        [Successful_Dribbles],
        [Line_Breaking_Passes_per_90],
        [Shots_per_90],
        [Shots_on_Target_per_90],
        [Big_Chances_Created_per_90],
        [Headed_Shots_per_90],
        [Touches_in_Opposition_Box_per_90],
        [goal_contributions],
        [g_plus_a_per_90],
        [goals_assists_vs_xg_xa],
        [attacking_contributions_per_90],
        [shot_conversion_rate],
        [defensive_actions_per_90],
        [physical_output_score],
        [passing_progression],
        [gk_shots_on_target_faced_per_90],
        [position_group]
    FROM dbo.premier_league_cleaned;

    DECLARE @RowsInserted INT = @@ROWCOUNT;

    COMMIT TRANSACTION;

    SELECT @RowsInserted AS Rows_Inserted,
           (SELECT COUNT(*) FROM dbo.stg_PL_Cleaned) AS Total_Staging_Rows;

END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0
        ROLLBACK TRANSACTION;

    THROW;
END CATCH;
GO



USE PL_Analytics_2025_26;
GO

SELECT
    [Name],
    [Club],
    COUNT(*) AS Duplicate_Count
FROM dbo.stg_PL_Cleaned
GROUP BY [Name], [Club]
HAVING COUNT(*) > 1
ORDER BY Duplicate_Count DESC, [Name];
