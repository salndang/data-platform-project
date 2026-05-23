-- =============================================
-- Object:      gold.etl_build_gold_mart_actuals
-- Description: Builds gold.mart_actuals.
--              Grain: one row per project +
--              department + month.
--
--              Aggregates fact_timesheet_entry
--              to project + department + month.
--              Department comes from
--              fact_timesheet_entry.department_sk
--              which is already resolved including
--              leavers via most recent SCD2 row.
--
--              actual_fte calculated as:
--              timesheet_hours_qty /
--              (working_days x 8)
--              Assumes 8 contracted hours per day.
--
--              Pattern: delete-before-insert.
-- =============================================

CREATE   PROCEDURE gold.etl_build_gold_mart_actuals
    @pipeline_run_id INT

AS
BEGIN

    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM gold.fact_timesheet_entry)
    BEGIN
        PRINT 'No rows found in gold.fact_timesheet_entry. Exiting.';
        RETURN;
    END;

    IF NOT EXISTS (SELECT 1 FROM gold.dim_date_month)
    BEGIN
        RAISERROR('dim_date_month is empty. Aborting mart build.', 16, 1);
        RETURN;
    END;

    -- Current year-month as YYYYMM integer
    DECLARE @current_year_month_sk INT =
        (YEAR(GETUTCDATE()) * 100) + MONTH(GETUTCDATE());

    DELETE FROM gold.mart_actuals;

    -- =============================================
    -- Aggregate fact_timesheet_entry to
    -- project + department + month grain.
    -- Join to dim_date_month to get year_month_sk
    -- and working_days_qty.
    -- Only include rows where project and department
    -- are both resolved.
    -- =============================================

    INSERT INTO gold.mart_actuals
    (
        project_sk,
        department_sk,
        year_month_sk,
        year_number,
        month_number,
        month_name,
        uk_financial_month,
        timesheet_hours_qty,
        timesheet_burnt_fee_amt,
        timesheet_entries_qty,
        active_user_count,
        month_working_days_qty,
        actual_fte,
        is_future_month_flag,
        mart_built_ts
    )
    SELECT
        te.project_sk,
        te.department_sk,

        -- Year-month surrogate key
        ddm.year_month_sk,
        ddm.year_number,
        ddm.month_number,
        ddm.month_name,
        ddm.uk_financial_month,

        -- Core measures
        SUM(te.hours_qty)               AS timesheet_hours_qty,
        SUM(te.burnt_fee_amt)           AS timesheet_burnt_fee_amt,

        -- Context counts
        COUNT(te.fact_timesheet_entry_sk) AS timesheet_entries_qty,
        COUNT(DISTINCT te.user_sk)        AS active_user_count,

        -- Working days from dim_date_month
        ddm.working_days_qty            AS month_working_days_qty,

        -- actual_fte: hours divided by available hours in month
        -- 8 contracted hours per working day
        -- NULL when working days or hours are zero
        CASE
            WHEN ddm.working_days_qty > 0
            AND  SUM(te.hours_qty)    > 0
            THEN ROUND(
                    SUM(te.hours_qty) /
                    (CAST(ddm.working_days_qty AS DECIMAL(12, 4)) * 8),
                 4)
            ELSE NULL
        END                             AS actual_fte,

        -- Future month flag
        -- Almost always 0 for actuals since you
        -- cannot log time in the future
        CASE
            WHEN ddm.year_month_sk > @current_year_month_sk
            THEN 1
            ELSE 0
        END                             AS is_future_month_flag,

        GETUTCDATE()

    FROM gold.fact_timesheet_entry te

    -- Join to dim_date_month to get month attributes
    -- Inner join so entries outside dim_date_month
    -- coverage are excluded rather than producing NULLs
    INNER JOIN gold.dim_date_month ddm
        ON  ddm.year_number  = YEAR(te.reported_dt)
        AND ddm.month_number = MONTH(te.reported_dt)

    -- Only include rows with resolved project and department
    WHERE te.project_sk    IS NOT NULL
    AND   te.department_sk IS NOT NULL

    GROUP BY
        te.project_sk,
        te.department_sk,
        ddm.year_month_sk,
        ddm.year_number,
        ddm.month_number,
        ddm.month_name,
        ddm.uk_financial_month,
        ddm.working_days_qty,
        -- future flag needs to be in GROUP BY since
        -- it references the aggregate scope variable
        CASE
            WHEN ddm.year_month_sk > @current_year_month_sk
            THEN 1
            ELSE 0
        END;

    DECLARE @rows_inserted INT = @@ROWCOUNT;

    INSERT INTO audit.row_count_log
    (pipeline_run_id, schema_name, table_name, load_stage, row_count, logged_ts)
    VALUES
    (@pipeline_run_id, 'gold', 'mart_actuals',
     'gold_load', @rows_inserted, GETUTCDATE());

END;
GO

