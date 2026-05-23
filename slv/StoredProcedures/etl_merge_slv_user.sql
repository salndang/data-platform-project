CREATE   PROCEDURE slv.etl_merge_slv_user
    @pipeline_run_id    INT

AS
BEGIN

    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM brz.user_raw)
    BEGIN
        PRINT 'No rows found in brz.user_raw. Exiting.';
        RETURN;
    END;

    -- =========================================================
    -- Step 1: Build a clean, deduplicated snapshot of users
    --         from bronze. One row per user_id, latest only.
    -- =========================================================
    SELECT
        user_id,
        display_name,
        first_name,
        last_name,
        email,
        user_name,
        altair_code,
        department_id,
        discipline_role,
        position,
        direct_manager_id,
        direct_manager_name,
        direct_manager_altair_code,
        job_title_name,
        region_name,
        record_hash,

        CASE
            WHEN department_id IS NULL THEN NULL
            ELSE REVERSE(LEFT(REVERSE(department_id),
                 CHARINDEX('/', REVERSE(department_id)) - 1))
        END                                             AS department_name,

        CASE
            WHEN contract_status_id IS NULL THEN NULL
            ELSE REVERSE(LEFT(REVERSE(contract_status_id),
                 CHARINDEX('/', REVERSE(contract_status_id)) - 1))
        END                                             AS contract_status,

        CASE
            WHEN LOWER(is_active) = 'true' THEN CAST(1 AS BIT)
            ELSE CAST(0 AS BIT)
        END                                             AS is_active_flag,

        TRY_CONVERT(DATE, seniority_date)               AS seniority_dt,
        TRY_CONVERT(DATE, actual_leaving_date)          AS actual_leaving_dt,

        COALESCE(
            dm_specific.business_line_code,
            dm_fallback.business_line_code,
            'CORE'
        )                                               AS business_line_code,

        COALESCE(
            dm_specific.sub_department_name,
            dm_fallback.sub_department_name,
            NULL
        )                                               AS sub_department_name,

        CASE
            WHEN dm_specific.business_line_code IS NULL
             AND dm_fallback.business_line_code IS NULL
            THEN 1
            ELSE 0
        END                                             AS mapping_defaulted_flag

    INTO #cleaned_users

    FROM brz.user_raw r

    LEFT JOIN ctl.department_mapping dm_specific
        ON  dm_specific.planview_department_name =
                CASE
                    WHEN r.department_id IS NULL THEN NULL
                    ELSE REVERSE(LEFT(REVERSE(r.department_id),
                         CHARINDEX('/', REVERSE(r.department_id)) - 1))
                END
        AND dm_specific.planview_discipline_role = r.discipline_role
        AND dm_specific.is_active_flag           = 1

    LEFT JOIN ctl.department_mapping dm_fallback
        ON  dm_fallback.planview_department_name =
                CASE
                    WHEN r.department_id IS NULL THEN NULL
                    ELSE REVERSE(LEFT(REVERSE(r.department_id),
                         CHARINDEX('/', REVERSE(r.department_id)) - 1))
                END
        AND dm_fallback.planview_discipline_role IS NULL
        AND dm_fallback.is_active_flag           = 1

    WHERE r.brz_id IN
    (
        SELECT MAX(brz_id)
        FROM brz.user_raw
        GROUP BY user_id
    );

    -- =========================================================
    -- Step 2: Insert brand new users
    --
    -- A user is brand new if they do not exist in slv.user
    -- at all yet. We give them is_current_flag = 1 and an
    -- effective_end_ts of 9999-12-31 (meaning open-ended).
    -- =========================================================
    INSERT INTO slv.[user]
    (
        user_nk, display_name, first_name, last_name, email,
        user_name, altair_code, department_id, department_name,
        discipline_role, position, direct_manager_id,
        direct_manager_name, direct_manager_altair_code,
        job_title_name, region_name, contract_status,
        is_active_flag, seniority_dt, actual_leaving_dt,
        business_line_code, sub_department_name,
        effective_start_ts, effective_end_ts,
        is_current_flag, record_hash, created_by, updated_by
    )
    SELECT
        c.user_id, c.display_name, c.first_name, c.last_name,
        c.email, c.user_name, c.altair_code, c.department_id,
        c.department_name, c.discipline_role, c.position,
        c.direct_manager_id, c.direct_manager_name,
        c.direct_manager_altair_code, c.job_title_name,
        c.region_name, c.contract_status, c.is_active_flag,
        c.seniority_dt, c.actual_leaving_dt,
        c.business_line_code, c.sub_department_name,
        GETUTCDATE(),
        CONVERT(DATETIME2, '9999-12-31'),
        1,
        c.record_hash,
        'etl_merge_slv_user',
        'etl_merge_slv_user'

    FROM #cleaned_users c

    -- Only insert if this user does not exist in slv.user at all
    WHERE NOT EXISTS
    (
        SELECT 1
        FROM slv.[user] u
        WHERE u.user_nk = c.user_id
    );

    DECLARE @rows_inserted INT = @@ROWCOUNT;

    -- =========================================================
    -- Step 3: Close the current row for users whose data
    --         has changed.
    --
    -- We find rows where is_current_flag = 1 but the hash
    -- no longer matches the source. We set is_current_flag = 0
    -- and stamp the effective_end_ts so the row is now closed.
    -- =========================================================
    UPDATE slv.[user]
    SET
        effective_end_ts    = GETUTCDATE(),
        is_current_flag     = 0,
        updated_ts          = GETUTCDATE(),
        updated_by          = 'etl_merge_slv_user'

    FROM slv.[user] u
    INNER JOIN #cleaned_users c
        ON  u.user_nk         = c.user_id
        AND u.is_current_flag = 1
        AND u.record_hash     != c.record_hash;

    DECLARE @rows_closed INT = @@ROWCOUNT;

    -- =========================================================
    -- Step 4: Insert a new current row for users whose old
    --         row was just closed in Step 3.
    --
    -- The correct condition is:
    --   - The user already exists in slv.user (not brand new)
    --   - The user has NO current row right now
    --
    -- This can only be true if Step 3 just closed their row.
    -- It will never fire for users whose data has not changed,
    -- because those users still have a current row in place.
    --
    -- NOTE: This replaces the old condition which checked for
    -- historical rows with a different hash. That was wrong
    -- because it matched users with old historical rows even
    -- when their current data had not changed.
    -- =========================================================
    INSERT INTO slv.[user]
    (
        user_nk, display_name, first_name, last_name, email,
        user_name, altair_code, department_id, department_name,
        discipline_role, position, direct_manager_id,
        direct_manager_name, direct_manager_altair_code,
        job_title_name, region_name, contract_status,
        is_active_flag, seniority_dt, actual_leaving_dt,
        business_line_code, sub_department_name,
        effective_start_ts, effective_end_ts,
        is_current_flag, record_hash, created_by, updated_by
    )
    SELECT
        c.user_id, c.display_name, c.first_name, c.last_name,
        c.email, c.user_name, c.altair_code, c.department_id,
        c.department_name, c.discipline_role, c.position,
        c.direct_manager_id, c.direct_manager_name,
        c.direct_manager_altair_code, c.job_title_name,
        c.region_name, c.contract_status, c.is_active_flag,
        c.seniority_dt, c.actual_leaving_dt,
        c.business_line_code, c.sub_department_name,
        GETUTCDATE(),
        CONVERT(DATETIME2, '9999-12-31'),
        1,
        c.record_hash,
        'etl_merge_slv_user',
        'etl_merge_slv_user'

    FROM #cleaned_users c

    -- The user must already exist in slv.user
    WHERE EXISTS
    (
        SELECT 1
        FROM slv.[user] u
        WHERE u.user_nk = c.user_id
    )
    -- AND they must have no current row right now
    -- (meaning Step 3 just closed it)
    AND NOT EXISTS
    (
        SELECT 1
        FROM slv.[user] u
        WHERE u.user_nk         = c.user_id
        AND   u.is_current_flag = 1
    );

    DECLARE @rows_versioned INT = @@ROWCOUNT;

    -- =========================================================
    -- Step 5: Log data quality issues for unmapped departments
    -- =========================================================
    INSERT INTO audit.data_quality_issue
    (
        pipeline_run_id, schema_name, table_name,
        check_name, check_description,
        failed_record_key, failed_row_count,
        severity, logged_ts
    )
    SELECT
        @pipeline_run_id,
        'slv',
        'user',
        'UNMAPPED_DEPARTMENT',
        'No match found in ctl.department_mapping. '
        + 'business_line_code defaulted to CORE. '
        + 'Add a row to ctl.department_mapping to resolve.',
        ISNULL(c.department_name, 'NULL')
        + ' | '
        + ISNULL(c.discipline_role, 'NULL'),
        1,
        'WARNING',
        GETUTCDATE()

    FROM #cleaned_users c
    WHERE c.mapping_defaulted_flag = 1;

    -- =========================================================
    -- Step 6: Log row counts
    -- =========================================================
    INSERT INTO audit.row_count_log
    (pipeline_run_id, schema_name, table_name, load_stage, row_count, logged_ts)
    VALUES
    (@pipeline_run_id, 'slv', 'user', 'slv_merge',
     @rows_inserted + @rows_versioned, GETUTCDATE());

    DROP TABLE IF EXISTS #cleaned_users;

END;

GO

