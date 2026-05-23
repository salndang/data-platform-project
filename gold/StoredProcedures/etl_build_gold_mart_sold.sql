-- =============================================
-- Object:      gold.etl_build_gold_mart_sold
-- Description: Builds gold.mart_sold.
--              Grain: one row per project +
--              department + month.
--
--              Distributes sold hours and revenue
--              proportionally across months using
--              working days within each project
--              date range.
--
--              sold_fte calculated as:
--              sold_hours_qty / (working_days x 8)
--              Assumes 8 contracted hours per day.
--
--              is_future_month_flag set to 1 where
--              year_month_sk is greater than the
--              current year-month.
--
--              Pattern: delete-before-insert.
-- =============================================

CREATE   PROCEDURE gold.etl_build_gold_mart_sold
    @pipeline_run_id INT

AS
BEGIN

    SET NOCOUNT ON;

    -- Safety checks
    IF NOT EXISTS (SELECT 1 FROM gold.fact_sold_time)
    BEGIN
        PRINT 'No rows found in gold.fact_sold_time. Exiting.';
        RETURN;
    END;

    IF NOT EXISTS (SELECT 1 FROM gold.dim_date WHERE is_working_day_flag = 1)
    BEGIN
        RAISERROR('dim_date has no working days flagged. Aborting mart build.', 16, 1);
        RETURN;
    END;

    -- Current year-month as YYYYMM integer
    -- Used to set is_future_month_flag
    DECLARE @current_year_month_sk INT =
        (YEAR(GETUTCDATE()) * 100) + MONTH(GETUTCDATE());

    DELETE FROM gold.mart_sold;

    -- =============================================
    -- CTE 1: sold_working_days
    -- Expand each sold time record across every
    -- working day within its project date range.
    -- One row per sold time record per working day.
    -- =============================================
    ;WITH sold_working_days AS
    (
        SELECT
            fst.fact_sold_time_sk,
            fst.project_sk,
            fst.department_sk,
            fst.sold_hours_qty,
            fst.sold_revenue_amt,
            dd.year_number,
            dd.month_number,
            dd.month_name,
            dd.uk_financial_month,
            -- year_month_sk derived inline
            (dd.year_number * 100) + dd.month_number AS year_month_sk
        FROM gold.fact_sold_time fst

        -- Get project date range
        INNER JOIN gold.dim_project dp
            ON  dp.project_sk = fst.project_sk
            AND dp.start_dt   IS NOT NULL
            AND dp.due_dt     IS NOT NULL
            AND dp.start_dt   <= dp.due_dt

        -- Expand across every working day in the range
        INNER JOIN gold.dim_date dd
            ON  dd.date_dt            >= dp.start_dt
            AND dd.date_dt            <= dp.due_dt
            AND dd.is_working_day_flag = 1

        -- Only rows with resolved project and department
        WHERE fst.project_sk    IS NOT NULL
        AND   fst.department_sk IS NOT NULL
    ),

    -- =============================================
    -- CTE 2: sold_total_days
    -- Total working days across the full project
    -- date range per sold time record.
    -- This is the denominator in the proportion.
    -- =============================================
    sold_total_days AS
    (
        SELECT
            fact_sold_time_sk,
            COUNT(*) AS total_working_days
        FROM sold_working_days
        GROUP BY fact_sold_time_sk
    ),

    -- =============================================
    -- CTE 3: sold_month_days
    -- Working days per month per sold time record.
    -- This is the numerator in the proportion.
    -- =============================================
    sold_month_days AS
    (
        SELECT
            fact_sold_time_sk,
            project_sk,
            department_sk,
            sold_hours_qty,
            sold_revenue_amt,
            year_number,
            month_number,
            month_name,
            uk_financial_month,
            year_month_sk,
            COUNT(*) AS month_working_days
        FROM sold_working_days
        GROUP BY
            fact_sold_time_sk,
            project_sk,
            department_sk,
            sold_hours_qty,
            sold_revenue_amt,
            year_number,
            month_number,
            month_name,
            uk_financial_month,
            year_month_sk
    ),

    -- =============================================
    -- CTE 4: sold_monthly
    -- Apply the proportion to distribute hours and
    -- revenue. Group to project + department + month.
    -- =============================================
    sold_monthly AS
    (
        SELECT
            smd.project_sk,
            smd.department_sk,
            smd.year_month_sk,
            smd.year_number,
            smd.month_number,
            smd.month_name,
            smd.uk_financial_month,

            -- Distribute hours proportionally
            SUM(
                smd.sold_hours_qty *
                CAST(smd.month_working_days AS DECIMAL(12, 4)) /
                CAST(std.total_working_days AS DECIMAL(12, 4))
            ) AS sold_hours_qty,

            -- Distribute revenue proportionally
            SUM(
                smd.sold_revenue_amt *
                CAST(smd.month_working_days AS DECIMAL(12, 4)) /
                CAST(std.total_working_days AS DECIMAL(12, 4))
            ) AS sold_revenue_amt

        FROM sold_month_days smd
        INNER JOIN sold_total_days std
            ON std.fact_sold_time_sk = smd.fact_sold_time_sk
        GROUP BY
            smd.project_sk,
            smd.department_sk,
            smd.year_month_sk,
            smd.year_number,
            smd.month_number,
            smd.month_name,
            smd.uk_financial_month
    )

    -- =============================================
    -- Final INSERT
    -- Join sold_monthly to dim_date_month to get
    -- working_days_qty for FTE calculation.
    -- Compute sold_fte and is_future_month_flag.
    -- =============================================
    INSERT INTO gold.mart_sold
    (
        project_sk,
        department_sk,
        year_month_sk,
        year_number,
        month_number,
        month_name,
        uk_financial_month,
        sold_hours_qty,
        sold_revenue_amt,
        month_working_days_qty,
        sold_fte,
        is_future_month_flag,
        mart_built_ts
    )
    SELECT
        sm.project_sk,
        sm.department_sk,
        sm.year_month_sk,
        sm.year_number,
        sm.month_number,
        sm.month_name,
        sm.uk_financial_month,
        sm.sold_hours_qty,
        sm.sold_revenue_amt,

        -- Working days from dim_date_month
        ddm.working_days_qty        AS month_working_days_qty,

        -- sold_fte: hours divided by available hours in month
        -- 8 contracted hours per working day
        -- NULL when working days or hours are zero
        CASE
            WHEN ddm.working_days_qty > 0
            AND  sm.sold_hours_qty    > 0
            THEN ROUND(
                    sm.sold_hours_qty /
                    (CAST(ddm.working_days_qty AS DECIMAL(12, 4)) * 8),
                 4)
            ELSE NULL
        END                         AS sold_fte,

        -- Future month flag
        CASE
            WHEN sm.year_month_sk > @current_year_month_sk
            THEN 1
            ELSE 0
        END                         AS is_future_month_flag,

        GETUTCDATE()

    FROM sold_monthly sm
    LEFT JOIN gold.dim_date_month ddm
        ON ddm.year_month_sk = sm.year_month_sk;

    DECLARE @rows_inserted INT = @@ROWCOUNT;

    INSERT INTO audit.row_count_log
    (pipeline_run_id, schema_name, table_name, load_stage, row_count, logged_ts)
    VALUES
    (@pipeline_run_id, 'gold', 'mart_sold',
     'gold_load', @rows_inserted, GETUTCDATE());

END;
GO

