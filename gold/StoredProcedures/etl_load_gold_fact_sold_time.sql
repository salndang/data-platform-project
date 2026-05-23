CREATE   PROCEDURE gold.etl_load_gold_fact_sold_time
    @pipeline_run_id INT
AS
BEGIN

    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM slv.sold_time)
    BEGIN
        PRINT 'No rows found in slv.sold_time. Exiting.';
        RETURN;
    END;

    -- Clear previous DQ results for this table before logging new ones.
    DELETE FROM audit.data_quality_issue
    WHERE table_name = 'fact_sold_time';

    DROP TABLE IF EXISTS #fact_sold_rows;

    SELECT
        s.sold_time_nk,
        p.project_sk,
        u.user_sk,
        s.task_sysid,
        s.task_name,
        s.department_name,
        s.business_line_code,
        s.sub_department_name,
        s.sold_job_title,
        s.resource_display_name,
        s.sold_revenue_amt,
        s.sold_revenue_currency_code,
        s.sold_hours_qty,
        s.burnt_fee_amt,
        s.burnt_fee_currency_code,
        s.record_hash
    INTO #fact_sold_rows
    FROM slv.sold_time s
    LEFT JOIN gold.dim_project p
        ON p.project_nk = s.project_sysid
    LEFT JOIN gold.dim_user u
        ON  u.user_nk         = s.resource_user_id
        AND u.is_current_flag = 1;

    -- Log unresolved project keys
    INSERT INTO audit.data_quality_issue
    (pipeline_run_id, schema_name, table_name, check_name,
     check_description, failed_record_key, failed_row_count,
     severity, logged_ts)
    SELECT
        @pipeline_run_id, 'gold', 'fact_sold_time',
        'UNRESOLVED_PROJECT_SK',
        'project_sk could not be resolved from gold.dim_project.',
        sold_time_nk, 1, 'WARNING', GETUTCDATE()
    FROM #fact_sold_rows
    WHERE project_sk IS NULL;

    -- =============================================
    -- MERGE
    -- department_sk and client_sk are NOT set here.
    -- Both are resolved in UPDATE steps below.
    -- =============================================

    ;MERGE gold.fact_sold_time AS target

    USING #fact_sold_rows AS source

    ON target.sold_time_nk = source.sold_time_nk

    WHEN MATCHED AND (
        target.record_hash != source.record_hash
        OR target.project_sk IS NULL
    ) THEN
        UPDATE SET
            target.project_sk                 = source.project_sk,
            target.user_sk                    = source.user_sk,
            target.task_sysid                 = source.task_sysid,
            target.task_name                  = source.task_name,
            target.department_name            = source.department_name,
            target.business_line_code         = source.business_line_code,
            target.sub_department_name        = source.sub_department_name,
            target.sold_job_title             = source.sold_job_title,
            target.resource_display_name      = source.resource_display_name,
            target.sold_revenue_amt           = source.sold_revenue_amt,
            target.sold_revenue_currency_code = source.sold_revenue_currency_code,
            target.sold_hours_qty             = source.sold_hours_qty,
            target.burnt_fee_amt              = source.burnt_fee_amt,
            target.burnt_fee_currency_code    = source.burnt_fee_currency_code,
            target.record_hash                = source.record_hash,
            target.updated_ts                 = GETUTCDATE(),
            target.updated_by                 = 'etl_load_gold_fact_sold_time'

    WHEN NOT MATCHED THEN
        INSERT
        (
            sold_time_nk, project_sk, user_sk,
            task_sysid, task_name, department_name,
            business_line_code, sub_department_name,
            sold_job_title, resource_display_name,
            sold_revenue_amt, sold_revenue_currency_code,
            sold_hours_qty, burnt_fee_amt, burnt_fee_currency_code,
            record_hash, created_by, updated_by
        )
        VALUES
        (
            source.sold_time_nk, source.project_sk, source.user_sk,
            source.task_sysid, source.task_name, source.department_name,
            source.business_line_code, source.sub_department_name,
            source.sold_job_title, source.resource_display_name,
            source.sold_revenue_amt, source.sold_revenue_currency_code,
            source.sold_hours_qty, source.burnt_fee_amt,
            source.burnt_fee_currency_code, source.record_hash,
            'etl_load_gold_fact_sold_time',
            'etl_load_gold_fact_sold_time'
        );

    DECLARE @rows_merged INT = @@ROWCOUNT;

    -- =============================================
    -- Resolve department_sk
    -- Joins on business_line_code + '|' + sub_department_name.
    -- Only updates NULL rows -- department does not change
    -- on existing rows unless the source data changes
    -- which is caught by the record_hash check in the MERGE.
    -- =============================================

    UPDATE gold.fact_sold_time
    SET
        department_sk = dd.department_sk,
        updated_ts    = GETUTCDATE(),
        updated_by    = 'etl_load_gold_fact_sold_time'
    FROM gold.fact_sold_time fst
    INNER JOIN gold.dim_department dd
        ON dd.department_nk = fst.business_line_code + '|' + fst.sub_department_name
    WHERE fst.department_sk IS NULL;

    DECLARE @rows_dept_resolved INT = @@ROWCOUNT;

    -- Log unresolved department SKs
    INSERT INTO audit.data_quality_issue
    (pipeline_run_id, schema_name, table_name, check_name,
     check_description, failed_record_key, failed_row_count,
     severity, logged_ts)
    SELECT
        @pipeline_run_id, 'gold', 'fact_sold_time',
        'UNRESOLVED_DEPARTMENT_SK',
        'department_sk could not be resolved. Row is a placeholder or unmapped legacy department.',
        sold_time_nk, 1, 'INFO', GETUTCDATE()
    FROM gold.fact_sold_time
    WHERE department_sk IS NULL;

    -- =============================================
    -- Resolve client_sk
    -- Joins via project_sk to dim_project to inherit
    -- the client_sk already resolved on the project.
    -- Rows where project_sk is NULL cannot resolve a
    -- client and stay NULL -- these are the same rows
    -- already logged as UNRESOLVED_PROJECT_SK above.
    -- Runs on all rows every execution so that if a
    -- project's client mapping changes, sold time rows
    -- are updated on the next pipeline run.
    -- =============================================

    UPDATE gold.fact_sold_time
    SET
        client_sk  = dp.client_sk,
        updated_ts = GETUTCDATE(),
        updated_by = 'etl_load_gold_fact_sold_time'
    FROM gold.fact_sold_time fst
    LEFT JOIN gold.dim_project dp
        ON dp.project_sk = fst.project_sk;

    DECLARE @rows_client_resolved INT = @@ROWCOUNT;

    INSERT INTO audit.row_count_log
    (pipeline_run_id, schema_name, table_name, load_stage, row_count, logged_ts)
    VALUES
    (@pipeline_run_id, 'gold', 'fact_sold_time', 'gold_load',
     @rows_merged + @rows_dept_resolved + @rows_client_resolved, GETUTCDATE());

    DROP TABLE IF EXISTS #fact_sold_rows;

END;

GO

