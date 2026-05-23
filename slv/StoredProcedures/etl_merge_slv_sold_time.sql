

-- ============================================================
-- CREATE PROCEDURE: slv.etl_merge_slv_sold_time
-- Layer:     Silver (slv)
-- Purpose:   Reads the latest sold time rows from
--            brz.sold_time_raw, casts values, derives
--            business_line_code and sub_department_name via
--            ctl.department_mapping, and merges into
--            slv.sold_time.
--
--            Uses the same two-join mapping pattern as
--            etl_merge_slv_user:
--            dm_specific — matches on department + discipline role
--            dm_fallback — matches on department name alone
--
-- Parameters:
--   @pipeline_run_id — the ID of the current ADF pipeline run
-- ============================================================

CREATE PROCEDURE slv.etl_merge_slv_sold_time
    @pipeline_run_id    INT

AS
BEGIN

    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM brz.sold_time_raw)
    BEGIN
        PRINT 'No rows found in brz.sold_time_raw. Exiting.';
        RETURN;
    END;

    -- =========================================================
    -- Step 2: Load cleaned source data into temp table
    --
    -- Strip the department path prefix exactly as we do in
    -- etl_merge_slv_user:
    -- /C_UserBBHDepartment/Account Management [UK Agency]
    -- becomes: Account Management [UK Agency]
    --
    -- Two LEFT JOINs against ctl.department_mapping:
    --   dm_specific — tries department + discipline role match
    --                 used for Healthcare users where each role
    --                 maps to a specific sub-department
    --   dm_fallback — tries department name alone
    --                 used for Core, Shared, BSS, Lead, Studio
    -- =========================================================
    SELECT
        sold_time_nk,
        task_id,
        task_sysid,
        task_name,
        project_id,
        project_sysid,
        project_name,
        resource_user_id,
        resource_display_name,
        resource_department_id,
        sold_job_title,

        -- Strip path prefix from department id
        CASE
            WHEN resource_department_id IS NULL THEN NULL
            ELSE REVERSE(LEFT(REVERSE(resource_department_id),
                 CHARINDEX('/', REVERSE(resource_department_id)) - 1))
        END                                             AS department_name,

        -- Cast amounts from NVARCHAR to DECIMAL
        TRY_CONVERT(DECIMAL(18,2), sold_revenue_amt)   AS sold_revenue_amt,
        sold_revenue_currency_code,
        TRY_CONVERT(DECIMAL(10,2), sold_hours_qty)     AS sold_hours_qty,
        TRY_CONVERT(DECIMAL(18,2), burnt_fee_amt)      AS burnt_fee_amt,
        burnt_fee_currency_code,

        -- Derive business_line_code
        -- Try specific match first (dept + discipline role)
        -- then fallback (dept only)
        -- then default to CORE
        COALESCE(
            dm_specific.business_line_code,
            dm_fallback.business_line_code,
            'CORE'
        )                                               AS business_line_code,

        -- Derive sub_department_name using same priority
        COALESCE(
            dm_specific.sub_department_name,
            dm_fallback.sub_department_name,
            NULL
        )                                               AS sub_department_name,

        -- Flag rows where no mapping was found
        CASE
            WHEN dm_specific.business_line_code IS NULL
             AND dm_fallback.business_line_code IS NULL
            THEN 1
            ELSE 0
        END                                             AS mapping_defaulted_flag,

        record_hash

    INTO #cleaned_sold_time

    FROM brz.sold_time_raw r

    -- First join: specific match on department + discipline role
    LEFT JOIN ctl.department_mapping dm_specific
        ON  dm_specific.planview_department_name =
                CASE
                    WHEN r.resource_department_id IS NULL THEN NULL
                    ELSE REVERSE(LEFT(REVERSE(r.resource_department_id),
                         CHARINDEX('/', REVERSE(r.resource_department_id)) - 1))
                END
        AND dm_specific.planview_discipline_role = r.resource_display_name
        AND dm_specific.is_active_flag           = 1

    -- Second join: fallback to department name only
    LEFT JOIN ctl.department_mapping dm_fallback
        ON  dm_fallback.planview_department_name =
                CASE
                    WHEN r.resource_department_id IS NULL THEN NULL
                    ELSE REVERSE(LEFT(REVERSE(r.resource_department_id),
                         CHARINDEX('/', REVERSE(r.resource_department_id)) - 1))
                END
        AND dm_fallback.planview_discipline_role IS NULL
        AND dm_fallback.is_active_flag           = 1

    -- Only take the most recent row per sold time entry
    WHERE r.brz_id IN
    (
        SELECT MAX(brz_id)
        FROM brz.sold_time_raw
        GROUP BY sold_time_nk
    );

    -- =========================================================
    -- Step 3: Log data quality issues for unmapped rows
    -- =========================================================
    INSERT INTO audit.data_quality_issue
    (
        pipeline_run_id,
        schema_name,
        table_name,
        check_name,
        check_description,
        failed_record_key,
        failed_row_count,
        severity,
        logged_ts
    )
    SELECT
        @pipeline_run_id,
        'slv',
        'sold_time',
        'UNMAPPED_DEPARTMENT',
        'No match found in ctl.department_mapping for this '
        + 'department. business_line_code defaulted to CORE. '
        + 'Add a row to ctl.department_mapping to resolve.',
        sold_time_nk,
        1,
        'WARNING',
        GETUTCDATE()
    FROM #cleaned_sold_time
    WHERE mapping_defaulted_flag = 1;

    -- =========================================================
    -- Step 4: Merge into slv.sold_time
    -- =========================================================
    MERGE slv.sold_time AS target

    USING #cleaned_sold_time AS source

    ON target.sold_time_nk = source.sold_time_nk

    WHEN MATCHED AND target.record_hash != source.record_hash THEN
        UPDATE SET
            target.task_id                      = source.task_id,
            target.task_sysid                   = source.task_sysid,
            target.task_name                    = source.task_name,
            target.project_id                   = source.project_id,
            target.project_sysid                = source.project_sysid,
            target.project_name                 = source.project_name,
            target.resource_user_id             = source.resource_user_id,
            target.resource_display_name        = source.resource_display_name,
            target.department_id                = source.resource_department_id,
            target.department_name              = source.department_name,
            target.business_line_code           = source.business_line_code,
            target.sub_department_name          = source.sub_department_name,
            target.sold_job_title               = source.sold_job_title,
            target.sold_revenue_amt             = source.sold_revenue_amt,
            target.sold_revenue_currency_code   = source.sold_revenue_currency_code,
            target.sold_hours_qty               = source.sold_hours_qty,
            target.burnt_fee_amt                = source.burnt_fee_amt,
            target.burnt_fee_currency_code      = source.burnt_fee_currency_code,
            target.record_hash                  = source.record_hash,
            target.updated_ts                   = GETUTCDATE(),
            target.updated_by                   = 'etl_merge_slv_sold_time'

    WHEN NOT MATCHED THEN
        INSERT
        (
            sold_time_nk,
            task_id,
            task_sysid,
            task_name,
            project_id,
            project_sysid,
            project_name,
            resource_user_id,
            resource_display_name,
            department_id,
            department_name,
            business_line_code,
            sub_department_name,
            sold_job_title,
            sold_revenue_amt,
            sold_revenue_currency_code,
            sold_hours_qty,
            burnt_fee_amt,
            burnt_fee_currency_code,
            record_hash,
            created_by,
            updated_by
        )
        VALUES
        (
            source.sold_time_nk,
            source.task_id,
            source.task_sysid,
            source.task_name,
            source.project_id,
            source.project_sysid,
            source.project_name,
            source.resource_user_id,
            source.resource_display_name,
            source.resource_department_id,
            source.department_name,
            source.business_line_code,
            source.sub_department_name,
            source.sold_job_title,
            source.sold_revenue_amt,
            source.sold_revenue_currency_code,
            source.sold_hours_qty,
            source.burnt_fee_amt,
            source.burnt_fee_currency_code,
            source.record_hash,
            'etl_merge_slv_sold_time',
            'etl_merge_slv_sold_time'
        );

    DECLARE @rows_merged INT = @@ROWCOUNT;

    INSERT INTO audit.row_count_log
    (pipeline_run_id, schema_name, table_name, load_stage, row_count, logged_ts)
    VALUES
    (@pipeline_run_id, 'slv', 'sold_time', 'slv_merge', @rows_merged, GETUTCDATE());

    DROP TABLE IF EXISTS #cleaned_sold_time;

END;

GO

