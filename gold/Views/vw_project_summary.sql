-- =============================================
-- Object:      gold.vw_project_summary
-- Description: Project-level summary view.
--              Aggregates mart_sold and mart_actuals
--              to project grain.
--              Equivalent to the old mart_project_current
--              but built on top of the new clean marts.
--              Use this for project health reporting,
--              overrun tracking, and portfolio views.
--              Live at query time -- always reflects
--              the latest mart data.
-- =============================================

CREATE   VIEW gold.vw_project_summary AS

WITH

-- =============================================
-- Aggregate mart_sold to project level
-- Sum distributed hours and revenue across all
-- departments and months per project
-- =============================================
sold_totals AS
(
    SELECT
        project_sk,
        SUM(sold_hours_qty)     AS total_sold_hours_qty,
        SUM(sold_revenue_amt)   AS total_sold_revenue_amt,
        SUM(sold_fte)           AS total_sold_fte
    FROM gold.mart_sold
    GROUP BY project_sk
),

-- =============================================
-- Aggregate mart_actuals to project level
-- Sum actual hours and fees across all
-- departments and months per project
-- =============================================
actuals_totals AS
(
    SELECT
        project_sk,
        SUM(timesheet_hours_qty)        AS total_timesheet_hours_qty,
        SUM(timesheet_burnt_fee_amt)    AS total_timesheet_burnt_fee_amt
    FROM gold.mart_actuals
    GROUP BY project_sk
)

SELECT

    -- -------------------------
    -- Project attributes
    -- -------------------------
    dp.project_sk,
    dp.project_nk,
    dp.project_name,
    dp.parent_project_nk,
    dp.parent_project_name,
    dp.primary_customer_name,
    dp.project_status_code,
    dp.project_type_code,
    dp.start_dt,
    dp.due_dt,
    dp.billable_flag,
    dp.active_flag,

    -- -------------------------
    -- Client context
    -- -------------------------
    dc.client_nk,
    dc.client_name,
    dc.business_line_code       AS client_business_line_code,

    -- -------------------------
    -- Project manager
    -- -------------------------
    du.display_name             AS project_manager_name,

    -- -------------------------
    -- Sold totals
    -- NULL when no sold time exists for this project
    -- -------------------------
    st.total_sold_hours_qty,
    st.total_sold_revenue_amt,
    st.total_sold_fte,

    -- -------------------------
    -- Actual totals
    -- NULL when no timesheet hours exist
    -- -------------------------
    at.total_timesheet_hours_qty,
    at.total_timesheet_burnt_fee_amt,

    -- -------------------------
    -- Derived measures
    -- -------------------------

    -- Hours remaining: positive = on track, negative = overrun
    CASE
        WHEN st.total_sold_hours_qty   IS NOT NULL
        AND  at.total_timesheet_hours_qty IS NOT NULL
        THEN st.total_sold_hours_qty - at.total_timesheet_hours_qty
        WHEN st.total_sold_hours_qty   IS NOT NULL
        AND  at.total_timesheet_hours_qty IS NULL
        THEN st.total_sold_hours_qty
        ELSE NULL
    END                                     AS hours_variance_qty,

    -- Percentage of sold hours consumed
    -- NULL when no sold hours exist to avoid divide by zero
    CASE
        WHEN st.total_sold_hours_qty > 0
        AND  at.total_timesheet_hours_qty IS NOT NULL
        THEN ROUND(
                at.total_timesheet_hours_qty
                / st.total_sold_hours_qty * 100,
             1)
        ELSE NULL
    END                                     AS pct_hours_consumed,

    -- Revenue variance: sold revenue minus actual cost
    -- Positive = margin remaining, negative = over cost
    CASE
        WHEN st.total_sold_revenue_amt        IS NOT NULL
        AND  at.total_timesheet_burnt_fee_amt IS NOT NULL
        THEN st.total_sold_revenue_amt - at.total_timesheet_burnt_fee_amt
        WHEN st.total_sold_revenue_amt        IS NOT NULL
        AND  at.total_timesheet_burnt_fee_amt IS NULL
        THEN st.total_sold_revenue_amt
        ELSE NULL
    END                                     AS revenue_variance_amt,

    -- Overrun flag: 1 = project has consumed more than sold hours
    -- Useful as a quick slicer in Power BI
    CASE
        WHEN st.total_sold_hours_qty > 0
        AND  at.total_timesheet_hours_qty IS NOT NULL
        AND  at.total_timesheet_hours_qty > st.total_sold_hours_qty
        THEN 1
        ELSE 0
    END                                     AS is_overrun_flag

FROM gold.dim_project dp

-- Client context via project
LEFT JOIN gold.dim_client dc
    ON dc.client_sk = dp.client_sk

-- Project manager via resolved SK
LEFT JOIN gold.vw_user_current du
    ON du.user_sk = dp.project_manager_user_sk

-- Sold totals -- left join so projects with no sold time still appear
LEFT JOIN sold_totals st
    ON st.project_sk = dp.project_sk

-- Actual totals -- left join so projects with no actuals still appear
LEFT JOIN actuals_totals at
    ON at.project_sk = dp.project_sk

-- Only show projects that have either sold or actual data
-- Projects with neither are not useful in a summary view
WHERE st.project_sk IS NOT NULL
OR    at.project_sk IS NOT NULL;
GO

