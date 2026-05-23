CREATE   PROCEDURE gold.etl_load_gold_dim_user
    @pipeline_run_id INT

AS
BEGIN

    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM slv.[user])
    BEGIN
        PRINT 'No rows found in slv.user. Exiting.';
        RETURN;
    END;

    MERGE gold.dim_user AS target

    USING slv.[user] AS source

    ON  target.user_nk            = source.user_nk
    AND target.effective_start_ts = source.effective_start_ts

    WHEN MATCHED AND (
        target.record_hash     != source.record_hash
        OR target.is_current_flag  != source.is_current_flag
        OR target.effective_end_ts != source.effective_end_ts
    ) THEN
        UPDATE SET
            target.display_name               = source.display_name,
            target.first_name                 = source.first_name,
            target.last_name                  = source.last_name,
            target.email                      = source.email,
            target.user_name                  = source.user_name,
            target.altair_code                = source.altair_code,
            target.position                   = source.position,
            target.job_title_name             = source.job_title_name,
            target.region_name                = source.region_name,
            target.department_id              = source.department_id,
            target.department_name            = source.department_name,
            target.discipline_role            = source.discipline_role,
            target.direct_manager_id          = source.direct_manager_id,
            target.direct_manager_name        = source.direct_manager_name,
            target.direct_manager_altair_code = source.direct_manager_altair_code,
            target.contract_status            = source.contract_status,
            target.is_active_flag             = source.is_active_flag,
            target.seniority_dt               = source.seniority_dt,
            target.actual_leaving_dt          = source.actual_leaving_dt,
            target.business_line_code         = source.business_line_code,
            target.sub_department_name        = source.sub_department_name,
            target.effective_end_ts           = source.effective_end_ts,
            target.is_current_flag            = source.is_current_flag,
            target.record_hash                = source.record_hash,
            target.updated_ts                 = GETUTCDATE(),
            target.updated_by                 = 'etl_load_gold_dim_user'

    WHEN NOT MATCHED THEN
        INSERT
        (
            user_nk, display_name, first_name, last_name,
            email, user_name, altair_code, position,
            job_title_name, region_name, department_id,
            department_name, discipline_role, direct_manager_id,
            direct_manager_name, direct_manager_altair_code,
            contract_status, is_active_flag, seniority_dt,
            actual_leaving_dt, business_line_code, sub_department_name,
            effective_start_ts, effective_end_ts, is_current_flag,
            record_hash, created_by, updated_by
        )
        VALUES
        (
            source.user_nk, source.display_name, source.first_name,
            source.last_name, source.email, source.user_name,
            source.altair_code, source.position, source.job_title_name,
            source.region_name, source.department_id, source.department_name,
            source.discipline_role, source.direct_manager_id,
            source.direct_manager_name, source.direct_manager_altair_code,
            source.contract_status, source.is_active_flag, source.seniority_dt,
            source.actual_leaving_dt, source.business_line_code,
            source.sub_department_name, source.effective_start_ts,
            source.effective_end_ts, source.is_current_flag,
            source.record_hash, 'etl_load_gold_dim_user', 'etl_load_gold_dim_user'
        );

    DECLARE @rows_merged INT = @@ROWCOUNT;

    -- =============================================
    -- Resolve department_sk
    -- Runs on every row every execution to prevent
    -- staleness when ctl.department_mapping changes.
    -- =============================================

    UPDATE gold.dim_user
    SET
        department_sk = dd.department_sk,
        updated_ts    = GETUTCDATE(),
        updated_by    = 'etl_load_gold_dim_user'
    FROM gold.dim_user du
    LEFT JOIN gold.dim_department dd
        ON dd.department_nk = du.business_line_code + '|' + du.sub_department_name;

    DECLARE @rows_dept_resolved INT = @@ROWCOUNT;

    -- =============================================
    -- Resolve manager_user_sk
    -- Joins each user's direct_manager_altair_code
    -- to the manager's current row in vw_user_current.
    -- We use vw_user_current rather than dim_user
    -- directly to avoid fanout on SCD2 history rows.
    -- Runs on every row every execution for same
    -- reason as department_sk -- prevents staleness
    -- when a manager changes.
    -- Users with no resolvable manager stay NULL --
    -- this is expected for senior leadership and
    -- users whose manager has left the organisation.
    -- =============================================

    UPDATE gold.dim_user
    SET
        manager_user_sk = mgr.user_sk,
        updated_ts      = GETUTCDATE(),
        updated_by      = 'etl_load_gold_dim_user'
    FROM gold.dim_user du
    LEFT JOIN gold.vw_user_current mgr
        ON mgr.altair_code = du.direct_manager_altair_code;

    DECLARE @rows_mgr_resolved INT = @@ROWCOUNT;

    INSERT INTO audit.row_count_log
    (pipeline_run_id, schema_name, table_name, load_stage, row_count, logged_ts)
    VALUES
    (@pipeline_run_id, 'gold', 'dim_user', 'gold_load',
     @rows_merged + @rows_dept_resolved + @rows_mgr_resolved, GETUTCDATE());

END;

GO

