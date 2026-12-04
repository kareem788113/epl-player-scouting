# Data-Driven Player Scouting

## Identifying Market Value--Performance Gaps Across a Football Season

A data-driven football scouting project that uses English Premier League
player data from the 2025/26 season to examine the relationship between
on-pitch performance and market value. The project combines data
preparation, SQL database design, exploratory analysis, machine-learning
regression, player-gap rankings, and an interactive Power BI report.

The central question is:

> Which players perform at a level that is higher or lower than the
> level suggested by their recorded market value?

The project treats the difference between a model-estimated value and
the recorded market value as a **scouting signal for further
investigation**, not as proof that a player is objectively underpriced
or overpriced.

------------------------------------------------------------------------

## Table of Contents

-   [Project at a Glance](#project-at-a-glance)
-   [Objectives](#objectives)
-   [Dataset and Scope](#dataset-and-scope)
-   [Data Preparation and Validation](#data-preparation-and-validation)
-   [SQL Database Design](#sql-database-design)
-   [Exploratory Analysis and Feature
    Engineering](#exploratory-analysis-and-feature-engineering)
-   [Machine-Learning Methodology](#machine-learning-methodology)
-   [Market Value Gap Method](#market-value-gap-method)
-   [Model Results](#model-results)
-   [Power BI Dashboard](#power-bi-dashboard)
-   [Repository Structure](#repository-structure)
-   [How to Run the Project](#how-to-run-the-project)
-   [Team Responsibilities](#team-responsibilities)
-   [Limitations and Important Notes](#limitations-and-important-notes)
-   [Disclaimer](#disclaimer)

------------------------------------------------------------------------

## Project at a Glance

  -----------------------------------------------------------------------
  Item                                Description
  ----------------------------------- -----------------------------------
  Competition                         English Premier League (EPL)

  Season                              2025/26

  Final player records                417

  Database                            Microsoft SQL Server

  Data preparation and analysis       Python and Jupyter Notebook

  Machine learning                    Scikit-learn

  Reporting                           Power BI

  Main prediction target              Player market value

  Main output                         Player rankings based on
                                      predicted-versus-recorded market
                                      value
  -----------------------------------------------------------------------

### Position-group coverage

The final dataset contains 417 players distributed across eight role
groups:

  Position group                Players
  --------------------------- ---------
  Goalkeeper (GK)                    32
  Centre Back (CB)                   82
  Full Back                          74
  Defensive Midfielder (DM)          64
  Central Midfielder (CM)            18
  Attacking Midfielder (AM)          29
  Winger / Full Wing                 67
  Striker                            51
  **Total**                     **417**

------------------------------------------------------------------------

## Objectives

The project aims to:

1.  Prepare a consistent player-level dataset for the selected Premier
    League season.
2.  assess data quality, completeness, consistency, and validation
    results.
3.  Store player, club, position, and performance information in a
    relational SQL database.
4.  Explore player-performance distributions and relationships with
    market value.
5.  Build position-aware performance features where appropriate.
6.  Train and compare machine-learning regression models to estimate
    player market value.
7.  Compare a global model with position-specific modelling for
    sufficiently represented position groups.
8.  Calculate absolute and percentage market-value gaps.
9.  Produce ranked player shortlists that can support further scouting
    research.
10. Present the analysis through an interactive Power BI dashboard.

------------------------------------------------------------------------

## Dataset and Scope

The project focuses on player records from the **2025/26 English Premier
League season**, using the supplied source dataset and the cleaning and
validation workflow included in the repository.

The main source workbook is:

-   `premier league dataset k.xlsx`

The principal cleaned dataset is:

-   `premier_league_cleaned.csv`

The data includes player identity and profile fields, club and position
information, playing time, market value, and available performance
statistics. The exact availability of statistics differs by position.

### Data-source and collection note

The repository documents data preparation and source-verification work,
including a FotMob verification log. It does not contain a standalone
automated web-scraping program. Therefore, this README does not describe
the project as having a fully automated scraping pipeline.

### Market-value unit

The machine-learning workflow and output files treat market value as
**EUR millions (€m)**. However, the source data dictionary does not
independently establish the original currency and unit with sufficient
certainty. The team should confirm the source currency and valuation
reference date before treating the unit as externally verified in a
final academic submission.

------------------------------------------------------------------------

## Data Preparation and Validation

Data preparation is documented in:

-   `Data Cleaning/PL_Scouting_Analysis_2025_26.ipynb`

The workflow includes reviewing the source data, cleaning and
standardizing player records, checking missing and inconsistent values,
preparing position-related data, and producing validation and audit
outputs.

Important supporting files include:

-   `premier_league_cleaned.csv`
-   `cleaning_log.xlsx`
-   `data_cleaning_audit.xlsx`
-   `data_dictionary.xlsx`
-   `fotmob_verification_log.xlsx`
-   cleaned Excel and CSV outputs
-   position-specific sheets and shortlist outputs

### Final record count

The final SQL and machine-learning dataset contains **417 players**.

There is a record-count discrepancy in the supplied project artifacts:
the cleaning audit and data dictionary refer to 418 records, while the
final cleaned export and SQL/ML validation outputs contain 417 players.
This should be reconciled by identifying the excluded or unmatched
record and updating the audit documentation if necessary. Until that
reconciliation is complete, 417 is the count used for the final
modelling and dashboard dataset.

------------------------------------------------------------------------

## SQL Database Design

The project uses Microsoft SQL Server to store player, club, position,
and performance data in a relational structure.

### Dimension tables

-   `DimClub`
-   `DimPosition`
-   `DimPlayer_EURm`

### Fact tables

-   `Fact_Player`
-   `Fact_GK`
-   `Fact_CB`
-   `Fact_FullBack`
-   `Fact_DM`
-   `Fact_CM`
-   `Fact_AM`
-   `Fact_FullWing`
-   `Fact_Striker`

The design separates shared player and contextual information from
performance facts. Position-specific fact tables allow the database to
store statistics relevant to different player roles.

### SQL scripts

The database implementation files include:

-   `01_create_schema.sql` --- creates the database schema and tables.
-   `02_staging_table.sql` --- prepares staging structures for loading.
-   `03_load_from_staging.sql` --- loads data from staging into the
    target tables.
-   `04_validation_queries.sql` and its revision --- validation queries.
-   `05_revision_migration.sql` --- applies later schema and
    calculated-field revisions.

The final player dimension is named `DimPlayer_EURm`. The project also
includes position-related calculated defensive-action fields. In
particular, the DM and CM `DefensiveActionsPer90` fields use
TacklesPer90 plus RecoveriesPer90. The calculation used for CB and Full
Back is different and should not be assumed to be interchangeable across
all roles.

### Database connection

The notebooks connect to SQL Server from the local development
environment. The project was configured using:

-   SQL Server instance: `<YOUR_SERVER>\SQLEXPRESS`
-   Database: `PL_Analytics_2025_26`
-   Authentication: Windows Authentication

These are the development-machine settings, not universal settings.
Update the server and database configuration for your own machine. Do
not commit passwords, credentials, or private connection details to the
repository.

------------------------------------------------------------------------

## Exploratory Analysis and Feature Engineering

Exploratory data analysis is performed before modelling to understand
the dataset, inspect distributions, identify outliers, and study
relationships between player characteristics, performance statistics,
and market value.

The modelling feature set includes:

-   Age
-   Position, encoded for modelling
-   Available player-performance statistics

Player IDs, player names, club identifiers/names, and the target
market-value field are not used as model input features.

### Position-aware features

Some statistics have different meanings or distributions depending on a
player's role. The project therefore retains position-specific
performance fields and avoids treating every statistic as directly
comparable across all positions.

`DefensiveActionsPer90` is excluded from the global model because its
calculation and interpretation differ between role groups. It may be
used in position-specific modelling where the definition is appropriate.

------------------------------------------------------------------------

## Machine-Learning Methodology

The machine-learning workflow is implemented in:

-   `ML/PL_Market_Value_Gap_ML_FIXED.ipynb`

### Prediction task

The target variable is player market value. The model estimates market
value from Age, Position, and the available performance statistics.

### Models and baselines

The workflow compares a median baseline with regression models,
including:

-   Ridge Regression
-   Random Forest Regressor
-   Histogram Gradient Boosting Regressor

The workflow evaluates both the raw market-value target and a
`log1p`-transformed target where applicable.

### Validation strategy

The modelling process includes:

-   A held-out test set.
-   Five-fold cross-validation.
-   Stratified splitting by position group where applicable.
-   Preprocessing inside model pipelines to reduce data leakage.
-   Evaluation using MAE, RMSE, and R².
-   Comparison of a global model with position-specific models.

Position-specific models are trained only for role groups with at least
50 players:

-   Centre Back (CB)
-   Full Back
-   Defensive Midfielder (DM)
-   Winger / Full Wing
-   Striker

The smaller groups (Goalkeeper, Central Midfielder, and Attacking
Midfielder) use the global-model fallback rather than a separately
trained position model.

The global-versus-position comparison uses the subset of players
belonging to the sufficiently represented groups. Consequently, its
sample size is smaller than the full dataset.

------------------------------------------------------------------------

## Market Value Gap Method

The project calculates the difference between a model's estimated market
value and the player's recorded market value.

Let:

-   (P_i) = predicted market value for player (i)
-   (A_i) = actual recorded market value for player (i)

### Absolute gap

\[ `\text{Absolute Gap}`{=tex}\_i = P_i - A_i \]

Interpretation:

-   Positive gap: the model estimates a higher value than the recorded
    value.
-   Negative gap: the model estimates a lower value than the recorded
    value.
-   Gap near zero: the prediction is close to the recorded value.

### Percentage gap

For players with an actual market value greater than zero:

\[ `\text{Percentage Gap}`{=tex}\_i =
`\frac{P_i-A_i}{A_i}`{=tex}`\times 100`{=tex} \]

The percentage-gap ranking uses a minimum actual market-value threshold
of €5m to reduce extreme percentages caused by very small denominators.

### Out-of-fold rankings and model agreement

The all-player scouting ranking uses out-of-fold predictions so that a
player's ranking is not based on a prediction from a model trained on
that same player's target record in the corresponding validation fold.

The project also records directional agreement across six candidate
model outputs. Agreement can strengthen the case for investigating a
player, but it does not establish that the market value is incorrect.

The gap should always be interpreted alongside prediction error, playing
time, position, age, data quality, and football context.

------------------------------------------------------------------------

## Model Results

The supplied `test_results.csv` reports the following held-out test-set
results for the final global model:

  Metric                                   Final global model
  -------------- --------------------------------------------
  Model            Histogram Gradient Boosting --- raw target
  Test records                                             84
  MAE                                                 13.0233
  RMSE                                                17.1481
  R²                                                   0.4214

Values are expressed in the market-value unit used by the modelling
data, which the project currently treats as EUR millions.

### What does the test MAE mean?

A test MAE of approximately **13.02** means that the average absolute
difference between the model's predicted and recorded market values
across the 84 test records is approximately 13.02 million in the assumed
EUR-million unit. It does not mean that every individual prediction is
wrong by exactly 13.02 million.

### Cross-validation result

In the supplied global model comparison output, Histogram Gradient
Boosting with the raw target achieved the lowest global cross-validation
MAE:

| Model | CV MAE | CV RMSE | CV R² |
|---|---:|---:|---:|
| Histogram Gradient Boosting (raw target) | 13.9908 | 18.4903 | 0.4106 |
| Random Forest (raw target) | 14.0348 | 18.4758 | 0.4115 |

The final model selection follows the project's lowest-MAE selection
rule. Random Forest has a marginally lower CV RMSE and marginally higher
CV R² in this comparison, so the choice of model depends on the stated
selection criterion.

### Reporting consistency

The supplied `test_results.csv` reports a final test MAE of
`13.0232795`, which rounds to **13.02**. Any presentation slide or
report that states **13.34** should be checked against the exact
notebook run and output file used to generate it. Do not mix results
from different runs without documenting the differences.

------------------------------------------------------------------------

## Power BI Dashboard

The Power BI report is included as:

-   `Power BI/power pi final-1 (2).pbix`

The report contains three pages:

### 1. League Overview

Provides a high-level view of the dataset and league-wide player
information through summary cards, charts, and filters.

### 2. Player Scouting

Supports player exploration and comparison using player information,
position, age, and performance-related views.

### 3. Market Value Gap

Focuses on the model-based gap rankings and comparisons between
predicted and recorded market values.

### Machine-learning output files

The ML output CSVs include:

-   `error_by_value_band.csv`
-   `feature_catalog.csv`
-   `feature_importance_permutation.csv`
-   `gap_ranking_all_players_out_of_fold.csv`
-   `gap_ranking_pct_all_players.csv`
-   `gap_ranking_test_set.csv`
-   `global_vs_position_cv.csv`
-   `model_comparison_global_cv.csv`
-   `test_results.csv`
-   `validation_log.csv`

These files support the dashboard, model evaluation, feature
interpretation, and validation documentation. Not every output file
needs to be used as a report slicer or connected directly to every other
table. Relationships should be created only where the key is unique on
the dimension side and the relationship is meaningful.

------------------------------------------------------------------------

## Repository Structure

The main project is organized into the following areas. Exact filenames
may vary slightly by folder or revision.

``` text
Egyptian_Football_Scouting/
├── Data Cleaning/
│   ├── PL_Scouting_Analysis_2025_26.ipynb
│   ├── premier league dataset k.xlsx
│   ├── premier_league_cleaned.csv
│   ├── cleaning_log.xlsx
│   ├── data_cleaning_audit.xlsx
│   ├── data_dictionary.xlsx
│   └── fotmob_verification_log.xlsx
│
├── Data Modeling/
│   ├── 01_create_schema.sql
│   ├── 02_staging_table.sql
│   ├── 03_load_from_staging.sql
│   ├── 04_validation_queries.sql
│   ├── 04_validation_queries_rev1.sql
│   └── 05_revision_migration.sql
│
├── ML/
│   ├── PL_Market_Value_Gap_ML_FIXED.ipynb
│   └── [machine-learning output CSV files]
│
├── Power BI/
│   ├── power pi final-1 (2).pbix
│   └── [machine-learning output CSV files]
│
└── README.md
```

The archive also contains proposal and supporting documentation files.
Keep raw data, processed data, notebooks, SQL scripts, model outputs,
and dashboard files clearly separated when maintaining the repository.

------------------------------------------------------------------------

## How to Run the Project

The following sequence reflects the project's data workflow. Local
paths, SQL Server configuration, and package versions may need to be
adjusted for another computer.

### 1. Prepare the Python environment

Install Python and create a virtual environment:

``` bash
python -m venv .venv
```

Activate it on Windows PowerShell:

``` powershell
.\.venv\Scripts\Activate.ps1
```

Install the libraries required by the notebooks. The exact versions
should be pinned in a `requirements.txt` file when the team freezes the
environment.

Typical packages for this workflow include:

``` bash
pip install pandas numpy scikit-learn matplotlib jupyter openpyxl sqlalchemy pyodbc
```

A compatible Microsoft SQL Server ODBC driver is also required for the
Python-to-SQL Server connection.

### 2. Review and run the data-cleaning workflow

Open:

`Data Cleaning/PL_Scouting_Analysis_2025_26.ipynb`

Review the source paths and run the notebook in order. Confirm that the
cleaned dataset and audit outputs are generated as expected.

### 3. Create and populate the SQL database

Open SQL Server Management Studio (SSMS), connect to your SQL Server
instance, and execute the SQL scripts in the required order:

1.  `01_create_schema.sql`
2.  `02_staging_table.sql`
3.  Load the prepared data into staging using the documented loading
    process.
4.  `03_load_from_staging.sql`
5.  Run the relevant validation queries.
6.  Apply `05_revision_migration.sql` only when setting up a database
    that requires that revision; check the current schema first to avoid
    applying a migration twice.

Use the validation scripts to confirm record counts, relationships, and
position-specific data.

### 4. Run the machine-learning notebook

Open:

`ML/PL_Market_Value_Gap_ML_FIXED.ipynb`

Before running, check the SQL Server connection settings and confirm
that the expected database and tables are available. Run the notebook
cells in order. The workflow should produce model-comparison results,
test metrics, feature-importance outputs, validation logs, and
player-gap ranking CSVs.

### 5. Open the Power BI report

Open the supplied `.pbix` file in Power BI Desktop. If the report
prompts for data sources or local file paths, update them to the
location of the SQL database and ML output CSVs on your machine. Refresh
the data and verify the relationships and visuals before using the
report.

------------------------------------------------------------------------

## Team Responsibilities

The project proposal assigns the following responsibilities:

  Team member           Main responsibility
  --------------------- ------------------------------------------------
  Kareem Abdelrahman    Data Collection & Web Scraping --- Team Leader
  Mohamed Hamed         Data Cleaning & SQL
  Basel Kamel           Data Analysis & Python
  Mohamed Osama         Power BI & Visualization
  Abdelrahman Elbatal   Documentation & Presentation

Responsibilities describe the planned work allocation; all members
should review the integrated project and its final results.

------------------------------------------------------------------------

## Limitations and Important Notes

1.  **Market value is an estimate.** It is not necessarily equal to a
    transfer fee, release clause, or the amount a club would accept.
2.  **Currency and unit require confirmation.** The modelling workflow
    treats values as EUR millions, but the original source currency/unit
    should be verified and documented.
3.  **Record-count mismatch.** The cleaning audit references 418
    records, while the final SQL and ML dataset contains 417 players.
    Reconcile the missing record before final submission.
4.  **Prediction error is material.** A test MAE of approximately 13.02
    in the assumed EUR-million unit means that individual gap values
    should not be interpreted as precise valuations.
5.  **Regression to the mean.** The model can tend to predict lower
    values for the most expensive players and higher values for cheaper
    players. This pattern can influence positive and negative gap
    rankings.
6.  **Position differences matter.** Statistics are not equally
    meaningful across all positions. Position-aware analysis is
    necessary, and some smaller groups use the global-model fallback.
7.  **Percentage gaps can be unstable.** Dividing by a small actual
    market value can produce very large percentages. The percentage
    ranking therefore applies a minimum actual-value threshold.
8.  **A scouting signal is not a verdict.** Positive and negative gaps
    identify players for further investigation; they do not prove that a
    player is underpriced or overpriced.
9.  **Data coverage and source definitions matter.** Differences in
    source coverage, valuation dates, minutes played, and metric
    definitions can affect comparisons.
10. **No fully automated scraper is included in the supplied
    repository.** The available project materials document data
    preparation and verification, but should not be represented as a
    complete automated scraping system.

------------------------------------------------------------------------

## Disclaimer

This project is an academic football-data analysis. It is not affiliated
with, endorsed by, or officially connected to the English Premier League
or any football club. Data accuracy, completeness, usage rights,
statistical definitions, and market-value estimates depend on the
original data providers and the team's documented processing decisions.

The model outputs and player rankings are intended to support
exploratory scouting analysis and should be combined with football
expertise, contextual review, and independent verification before any
recruitment or financial decision.
