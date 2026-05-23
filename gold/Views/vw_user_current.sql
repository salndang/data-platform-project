-- =============================================
-- Object:      gold.vw_user_current
-- Description: Pre-filtered view of gold.dim_user
--              showing only the current version of
--              each user (is_current_flag = 1).
--
--              Use this view instead of joining
--              directly to dim_user wherever you
--              only need current user attributes.
--              This prevents accidental row fanout
--              from SCD2 history rows.
-- =============================================

CREATE VIEW gold.vw_user_current AS

SELECT
    user_sk,
    user_nk,
    display_name,
    first_name,
    last_name,
    email,
    user_name,
    altair_code,
    position,
    job_title_name,
    region_name,
    department_sk,
    department_id,
    department_name,
    sub_department_name,
    business_line_code,
    discipline_role,
    direct_manager_id,
    direct_manager_name,
    direct_manager_altair_code,
    contract_status,
    is_active_flag,
    seniority_dt,
    actual_leaving_dt,
    effective_start_ts,
    effective_end_ts,
    is_current_flag,
    record_hash,
    created_ts,
    created_by,
    updated_ts,
    updated_by
FROM gold.dim_user
WHERE is_current_flag = 1;
GO

