CREATE   PROCEDURE gold.etl_build_gold_mart_timesheet_breakdown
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

    DELETE FROM gold.mart_timesheet_breakdown;

    -- =============================================
    -- CTE 1: categorised_hours
    -- Aggregate fact_timesheet_entry to the full
    -- mart grain and derive time_category from
    -- project_type_code and billable_flag.
    -- =============================================
    ;WITH categorised_hours AS
    (
        SELECT
            te.project_sk,
            te.department_sk,
            te.user_sk,
            ddm.year_month_sk,
            ddm.year_number,
            ddm.month_number,
            ddm.month_name,
            ddm.uk_financial_month,
            ddm.working_days_qty        AS month_working_days_qty,

            -- Derive time category from project attributes
            CASE
                WHEN dp.project_type_code = 'Billable'
                AND  dp.billable_flag     = 1
                THEN 'Billable'
                WHEN dp.project_type_code = 'Admin'
                THEN 'Admin'
                WHEN dp.project_type_code = 'Training'
                THEN 'Training'
                WHEN dp.project_type_code = 'Pro Bono'
                THEN 'Pro Bono'
                WHEN dp.project_type_code IN ('Awards', 'Pro Active')
                THEN 'Investment'
                WHEN dp.project_type_code = 'Internal Projects'
                THEN 'Internal'
                ELSE 'Other'
            END                         AS time_category,

            SUM(te.hours_qty)           AS hours_qty,
            SUM(te.burnt_fee_amt)       AS burnt_fee_amt,
            COUNT(te.fact_timesheet_entry_sk) AS timesheet_entries_qty

        FROM gold.fact_timesheet_entry te

        -- Get project attributes for category derivation
        INNER JOIN gold.dim_project dp
            ON dp.project_sk = te.project_sk

        -- Get month attributes
        INNER JOIN gold.dim_date_month ddm
            ON  ddm.year_number  = YEAR(te.reported_dt)
            AND ddm.month_number = MONTH(te.reported_dt)

        -- Only resolved rows
        WHERE te.project_sk    IS NOT NULL
        AND   te.department_sk IS NOT NULL
        AND   te.user_sk       IS NOT NULL

        GROUP BY
            te.project_sk,
            te.department_sk,
            te.user_sk,
            ddm.year_month_sk,
            ddm.year_number,
            ddm.month_number,
            ddm.month_name,
            ddm.uk_financial_month,
            ddm.working_days_qty,
            CASE
                WHEN dp.project_type_code = 'Billable'
                AND  dp.billable_flag     = 1
                THEN 'Billable'
                WHEN dp.project_type_code = 'Admin'
                THEN 'Admin'
                WHEN dp.project_type_code = 'Training'
                THEN 'Training'
                WHEN dp.project_type_code = 'Pro Bono'
                THEN 'Pro Bono'
                WHEN dp.project_type_code IN ('Awards', 'Pro Active')
                THEN 'Investment'
                WHEN dp.project_type_code = 'Internal Projects'
                THEN 'Internal'
                ELSE 'Other'
            END
    ),

    -- =============================================
    -- CTE 2: user_month_totals
    -- Total hours per user per month across ALL
    -- projects and categories.
    -- Used as the denominator for pct calculation.
    -- =============================================
    user_month_totals AS
    (
        SELECT
            user_sk,
            year_month_sk,
            SUM(hours_qty) AS total_hours
        FROM categorised_hours
        GROUP BY
            user_sk,
            year_month_sk
    )

    INSERT INTO gold.mart_timesheet_breakdown
    (
        project_sk,
        department_sk,
        user_sk,
        year_month_sk,
        time_category,
        year_number,
        month_number,
        month_name,
        uk_financial_month,
        hours_qty,
        burnt_fee_amt,
        timesheet_entries_qty,
        month_working_days_qty,
        pct_of_user_month_hours,
        mart_built_ts
    )
    SELECT
        ch.project_sk,
        ch.department_sk,
        ch.user_sk,
        ch.year_month_sk,
        ch.time_category,
        ch.year_number,
        ch.month_number,
        ch.month_name,
        ch.uk_financial_month,
        ch.hours_qty,
        ch.burnt_fee_amt,
        ch.timesheet_entries_qty,
        ch.month_working_days_qty,

        -- Percentage of this user's total hours in this month
        CASE
            WHEN umt.total_hours > 0
            THEN ROUND(ch.hours_qty / umt.total_hours * 100, 2)
            ELSE NULL
        END                         AS pct_of_user_month_hours,

        GETUTCDATE()

    FROM categorised_hours ch
    INNER JOIN user_month_totals umt
        ON  umt.user_sk       = ch.user_sk
        AND umt.year_month_sk = ch.year_month_sk;

    DECLARE @rows_inserted INT = @@ROWCOUNT;

    INSERT INTO audit.row_count_log
    (pipeline_run_id, schema_name, table_name, load_stage, row_count, logged_ts)
    VALUES
    (@pipeline_run_id, 'gold', 'mart_timesheet_breakdown',
     'gold_load', @rows_inserted, GETUTCDATE());

END;
GO

