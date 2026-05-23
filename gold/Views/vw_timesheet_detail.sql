CREATE   VIEW gold.vw_timesheet_detail AS

SELECT

    te.fact_timesheet_entry_sk,
    te.timesheet_entry_nk,
    te.reported_dt,

    -- Date attributes will be NULL for entries outside dim_date range
    -- rather than dropping the row entirely
    dd.year_number,
    dd.month_number,
    dd.month_name,
    dd.uk_financial_year,
    dd.uk_financial_month,
    dd.is_working_day_flag,

    te.work_item_id,
    te.work_item_name,
    te.hours_qty,
    te.burnt_fee_amt,
    te.billing_rate_amt,
    te.burnt_fee_currency_code,

    dp.project_sk,
    dp.project_nk,
    dp.project_name,
    dp.parent_project_nk,
    dp.parent_project_name,
    dp.project_status_code,
    dp.project_type_code,
    dp.start_dt                     AS project_start_dt,
    dp.due_dt                       AS project_due_dt,
    dp.billable_flag,
    dp.active_flag,

    dc.client_sk,
    dc.client_nk                    AS client_name,
    dc.client_name                  AS client_entity_name,
    dc.business_line_code           AS client_business_line_code,

    du.user_sk,
    du.display_name                 AS user_display_name,
    du.altair_code,
    du.job_title_name,
    du.contract_status,
    du.is_active_flag,

    dept.department_sk,
    dept.department_display_name,
    dept.sub_department_name,
    dept.business_line_code         AS department_business_line_code

FROM gold.fact_timesheet_entry te

-- Changed to LEFT JOIN so entries outside dim_date range
-- are retained with NULL date attributes rather than dropped
LEFT JOIN gold.dim_date dd
    ON dd.date_dt = te.reported_dt

LEFT JOIN gold.dim_project dp
    ON dp.project_sk = te.project_sk

LEFT JOIN gold.dim_client dc
    ON dc.client_sk = dp.client_sk

LEFT JOIN gold.vw_user_current du
    ON du.user_sk = te.user_sk

LEFT JOIN gold.dim_department dept
    ON dept.department_sk = du.department_sk;
GO

