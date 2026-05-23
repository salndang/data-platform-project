CREATE   PROCEDURE gold.etl_load_gold_fact_timesheet_entry
    @pipeline_run_id INT
AS
BEGIN

    SET NOCOUNT ON;

    -- Clear previous DQ results for this table before logging new ones.
    DELETE FROM audit.data_quality_issue
    WHERE table_name = 'fact_timesheet_entry';

    DROP TABLE IF EXISTS #fact_rows;
    DROP TABLE IF EXISTS #dim_user_deduped;
    DROP TABLE IF EXISTS #user_dept;

    -- =========================================================
    -- Step 1: Deduplicate dim_user before joining
    -- =========================================================
    SELECT
        altair_code,
        MAX(user_sk) AS user_sk
    INTO #dim_user_deduped
    FROM gold.dim_user
    WHERE is_current_flag = 1
    AND   altair_code IS NOT NULL
    AND   altair_code != ''
    AND   altair_code != 'clarizen'
    AND   altair_code != 'Clarizen'
    GROUP BY altair_code;

    SELECT
        s.timesheet_entry_nk,
        u.user_sk,
        p.project_sk,
        s.work_item_id,
        s.work_item_name,
        s.reported_dt,
        s.timesheet_created_on,
        s.hours_qty,
        s.burnt_fee_amt,
        s.burnt_fee_currency_code,
        s.billing_rate_amt,
        s.billing_rate_currency_code,
        s.record_hash
    INTO #fact_rows
    FROM slv.timesheet_entry AS s
    LEFT JOIN #dim_user_deduped u
        ON u.altair_code = s.user_altair_code
    LEFT JOIN gold.dim_project AS p
        ON p.project_nk = s.project_sysid;

    -- Log unresolved user keys
    INSERT INTO audit.data_quality_issue
    (
        pipeline_run_id, schema_name, table_name,
        check_name, check_description,
        failed_record_key, failed_row_count,
        severity, logged_ts
    )
    SELECT
        @pipeline_run_id,
        'gold', 'fact_timesheet_entry',
        'UNRESOLVED_USER_SK',
        'user_sk could not be resolved from gold.dim_user.',
        timesheet_entry_nk, 1, 'WARNING', GETUTCDATE()
    FROM #fact_rows
    WHERE user_sk IS NULL;

    -- Log unresolved project keys
    INSERT INTO audit.data_quality_issue
    (
        pipeline_run_id, schema_name, table_name,
        check_name, check_description,
        failed_record_key, failed_row_count,
        severity, logged_ts
    )
    SELECT
        @pipeline_run_id,
        'gold', 'fact_timesheet_entry',
        'UNRESOLVED_PROJECT_SK',
        'project_sk could not be resolved from gold.dim_project.',
        timesheet_entry_nk, 1, 'WARNING', GETUTCDATE()
    FROM #fact_rows
    WHERE project_sk IS NULL;

    ;MERGE gold.fact_timesheet_entry AS target

    USING #fact_rows AS source

    ON target.timesheet_entry_nk = source.timesheet_entry_nk

    WHEN MATCHED AND (
        target.record_hash   != source.record_hash
        OR target.user_sk    IS NULL
        OR target.project_sk IS NULL
    ) THEN
        UPDATE SET
            target.user_sk                    = source.user_sk,
            target.project_sk                 = source.project_sk,
            target.work_item_id               = source.work_item_id,
            target.work_item_name             = source.work_item_name,
            target.reported_dt                = source.reported_dt,
            target.timesheet_created_on       = source.timesheet_created_on,
            target.hours_qty                  = source.hours_qty,
            target.burnt_fee_amt              = source.burnt_fee_amt,
            target.burnt_fee_currency_code    = source.burnt_fee_currency_code,
            target.billing_rate_amt           = source.billing_rate_amt,
            target.billing_rate_currency_code = source.billing_rate_currency_code,
            target.record_hash                = source.record_hash,
            target.updated_ts                 = GETUTCDATE(),
            target.updated_by                 = 'etl_load_gold_fact_timesheet_entry'

    WHEN NOT MATCHED THEN
        INSERT
        (
            timesheet_entry_nk, user_sk, project_sk,
            work_item_id, work_item_name, reported_dt,
            timesheet_created_on,
            hours_qty, burnt_fee_amt, burnt_fee_currency_code,
            billing_rate_amt, billing_rate_currency_code,
            record_hash, created_by, updated_by
        )
        VALUES
        (
            source.timesheet_entry_nk, source.user_sk, source.project_sk,
            source.work_item_id, source.work_item_name, source.reported_dt,
            source.timesheet_created_on,
            source.hours_qty, source.burnt_fee_amt, source.burnt_fee_currency_code,
            source.billing_rate_amt, source.billing_rate_currency_code,
            source.record_hash,
            'etl_load_gold_fact_timesheet_entry',
            'etl_load_gold_fact_timesheet_entry'
        );

    DECLARE @rows_merged INT = @@ROWCOUNT;

    -- =========================================================
    -- Resolve department_sk
    -- Uses the best available department_sk per user --
    -- current row first, then most recent historical row.
    -- This ensures leavers resolve their last known department
    -- rather than leaving timesheet hours unattributed.
    -- =========================================================

    -- Build best department per user across all SCD2 versions
    SELECT
        user_sk,
        department_sk
    INTO #user_dept
    FROM
    (
        SELECT
            user_sk,
            department_sk,
            ROW_NUMBER() OVER (
                PARTITION BY user_sk
                ORDER BY is_current_flag DESC, effective_end_ts DESC
            ) AS rn
        FROM gold.dim_user
        WHERE department_sk IS NOT NULL
    ) ranked
    WHERE rn = 1;

    -- Apply to all rows where department_sk is still NULL
    UPDATE gold.fact_timesheet_entry
    SET
        department_sk = ud.department_sk,
        updated_ts    = GETUTCDATE(),
        updated_by    = 'etl_load_gold_fact_timesheet_entry'
    FROM gold.fact_timesheet_entry te
    INNER JOIN #user_dept ud
        ON ud.user_sk = te.user_sk
    WHERE te.department_sk IS NULL;

    DECLARE @rows_dept_resolved INT = @@ROWCOUNT;

    -- Log unresolved department SKs
    INSERT INTO audit.data_quality_issue
    (
        pipeline_run_id, schema_name, table_name,
        check_name, check_description,
        failed_record_key, failed_row_count,
        severity, logged_ts
    )
    SELECT
        @pipeline_run_id,
        'gold', 'fact_timesheet_entry',
        'UNRESOLVED_DEPARTMENT_SK',
        'department_sk could not be resolved. User has no department in any SCD2 version or user_sk is unresolved.',
        timesheet_entry_nk, 1, 'WARNING', GETUTCDATE()
    FROM gold.fact_timesheet_entry
    WHERE department_sk IS NULL;

    -- =========================================================
    -- Resolve date_sk
    -- Historical entries outside dim_date coverage stay NULL.
    -- =========================================================

    UPDATE gold.fact_timesheet_entry
    SET
        date_sk    = dd.date_sk,
        updated_ts = GETUTCDATE(),
        updated_by = 'etl_load_gold_fact_timesheet_entry'
    FROM gold.fact_timesheet_entry te
    INNER JOIN gold.dim_date dd
        ON dd.date_dt = te.reported_dt;

    DECLARE @rows_date_resolved INT = @@ROWCOUNT;

    INSERT INTO audit.row_count_log
    (pipeline_run_id, schema_name, table_name, load_stage, row_count, logged_ts)
    VALUES
    (@pipeline_run_id, 'gold', 'fact_timesheet_entry', 'gold_load',
     @rows_merged + @rows_dept_resolved + @rows_date_resolved, GETUTCDATE());

    DROP TABLE IF EXISTS #fact_rows;
    DROP TABLE IF EXISTS #dim_user_deduped;
    DROP TABLE IF EXISTS #user_dept;

END;

GO

