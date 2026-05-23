CREATE   PROCEDURE gold.etl_load_gold_dim_project
    @pipeline_run_id INT

AS
BEGIN

    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM slv.project)
    BEGIN
        PRINT 'No rows found in slv.project. Exiting.';
        RETURN;
    END;

    MERGE gold.dim_project AS target

    USING slv.project AS source

    ON target.project_nk = source.project_nk

    WHEN MATCHED AND target.record_hash != source.record_hash THEN
        UPDATE SET
            target.project_name                 = source.project_name,
            target.created_by_id                = source.created_by_id,
            target.created_by_display_name      = source.created_by_display_name,
            target.created_by_altair_code       = source.created_by_altair_code,
            target.project_manager_id           = source.project_manager_id,
            target.project_manager_display_name = source.project_manager_display_name,
            target.project_manager_altair_code  = source.project_manager_altair_code,
            target.parent_project_nk            = source.parent_project_nk,
            target.parent_project_name          = source.parent_project_name,
            target.primary_customer_name        = source.primary_customer_name,
            target.project_status_code          = source.project_status_code,
            target.project_type_code            = source.project_type_code,
            target.start_dt                     = source.start_dt,
            target.due_dt                       = source.due_dt,
            target.billable_flag                = source.billable_flag,
            target.active_flag                  = source.active_flag,
            target.client_sk                    = source.client_sk,
            target.is_current_flag              = 1,
            target.record_hash                  = source.record_hash,
            target.updated_ts                   = GETUTCDATE(),
            target.updated_by                   = 'etl_load_gold_dim_project'

    WHEN NOT MATCHED THEN
        INSERT
        (
            project_nk, project_name, created_by_id,
            created_by_display_name, created_by_altair_code,
            project_manager_id, project_manager_display_name,
            project_manager_altair_code, parent_project_nk,
            parent_project_name, primary_customer_name,
            project_status_code, project_type_code,
            start_dt, due_dt, billable_flag, active_flag,
            client_sk, is_current_flag, record_hash,
            created_by, updated_by
        )
        VALUES
        (
            source.project_nk, source.project_name,
            source.created_by_id, source.created_by_display_name,
            source.created_by_altair_code, source.project_manager_id,
            source.project_manager_display_name,
            source.project_manager_altair_code, source.parent_project_nk,
            source.parent_project_name, source.primary_customer_name,
            source.project_status_code, source.project_type_code,
            source.start_dt, source.due_dt, source.billable_flag,
            source.active_flag, source.client_sk, 1,
            source.record_hash,
            'etl_load_gold_dim_project', 'etl_load_gold_dim_project'
        );

    DECLARE @rows_merged INT = @@ROWCOUNT;

    -- =========================================================
    -- Re-resolve client_sk
    -- Catches existing rows where client_sk was NULL but
    -- slv.project now has it. Only fires when NULL to avoid
    -- unnecessary updates on every run.
    -- =========================================================

    UPDATE gold.dim_project
    SET
        client_sk  = p.client_sk,
        updated_ts = GETUTCDATE(),
        updated_by = 'etl_load_gold_dim_project'
    FROM gold.dim_project dp
    INNER JOIN slv.project p
        ON  p.project_nk = dp.project_nk
    WHERE dp.client_sk   IS NULL
    AND   p.client_sk    IS NOT NULL;

    DECLARE @rows_client_resolved INT = @@ROWCOUNT;

    -- =========================================================
    -- Resolve project_manager_user_sk
    -- Joins project_manager_altair_code to vw_user_current
    -- to get the user_sk of the project manager.
    -- Uses vw_user_current to avoid fanout on SCD2 history.
    -- Runs on every row every execution so that manager
    -- changes are always reflected on the next pipeline run.
    -- Projects with no resolvable manager stay NULL.
    -- =========================================================

    UPDATE gold.dim_project
    SET
        project_manager_user_sk = u.user_sk,
        updated_ts              = GETUTCDATE(),
        updated_by              = 'etl_load_gold_dim_project'
    FROM gold.dim_project dp
    LEFT JOIN gold.vw_user_current u
        ON u.altair_code = dp.project_manager_altair_code;

    DECLARE @rows_pm_resolved INT = @@ROWCOUNT;

    -- =========================================================
    -- Resolve parent_project_sk
    -- Self-referential join -- matches parent_project_nk on
    -- this project to project_nk on another row in the same
    -- table to get the parent project_sk.
    -- UPDATE dp targets the child row explicitly to avoid
    -- the ambiguous table reference error on self-joins.
    -- Top-level projects with no parent stay NULL -- correct.
    -- =========================================================

    UPDATE dp
    SET
        dp.parent_project_sk = parent.project_sk,
        dp.updated_ts        = GETUTCDATE(),
        dp.updated_by        = 'etl_load_gold_dim_project'
    FROM gold.dim_project dp
    LEFT JOIN gold.dim_project parent
        ON parent.project_nk = dp.parent_project_nk;

    DECLARE @rows_parent_resolved INT = @@ROWCOUNT;

    INSERT INTO audit.row_count_log
    (pipeline_run_id, schema_name, table_name, load_stage, row_count, logged_ts)
    VALUES
    (@pipeline_run_id, 'gold', 'dim_project', 'gold_load',
     @rows_merged + @rows_client_resolved + @rows_pm_resolved + @rows_parent_resolved,
     GETUTCDATE());

END;

GO

