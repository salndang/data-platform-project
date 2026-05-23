CREATE   PROCEDURE slv.etl_merge_slv_project
    @pipeline_run_id    INT

AS
BEGIN

    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM brz.project_raw)
    BEGIN
        PRINT 'No rows found in brz.project_raw. Exiting.';
        RETURN;
    END;

    WITH latest_projects AS
    (
        SELECT *
        FROM brz.project_raw
        WHERE brz_id IN
        (
            SELECT MAX(brz_id)
            FROM brz.project_raw
            GROUP BY sysid
        )
    )

    MERGE slv.project AS target

    USING latest_projects AS source

    ON target.project_nk = source.sysid

    WHEN MATCHED AND target.record_hash != source.record_hash THEN
        UPDATE SET
            target.project_name                 = source.name,
            target.created_by_id                = source.created_by_id,
            target.created_by_display_name      = source.created_by_display_name,
            target.created_by_altair_code       = source.created_by_altair_code,
            target.project_manager_id           = source.project_manager_id,
            target.project_manager_display_name = source.project_manager_display_name,
            target.project_manager_altair_code  = source.project_manager_altair_code,
            target.parent_project_nk            =
                CASE
                    WHEN source.parent_project_id IS NULL THEN NULL
                    ELSE REVERSE(LEFT(REVERSE(source.parent_project_id),
                         CHARINDEX('/', REVERSE(source.parent_project_id)) - 1))
                END,
            target.parent_project_name          = source.parent_project_name,
            target.primary_customer_name        = source.primary_customer_name,
            target.project_status_code          =
                CASE
                    WHEN source.state IS NULL THEN NULL
                    ELSE REVERSE(LEFT(REVERSE(source.state),
                         CHARINDEX('/', REVERSE(source.state)) - 1))
                END,
            target.project_type_code            =
                CASE
                    WHEN source.project_type IS NULL THEN NULL
                    ELSE REVERSE(LEFT(REVERSE(source.project_type),
                         CHARINDEX('/', REVERSE(source.project_type)) - 1))
                END,
            target.start_dt                     = TRY_CONVERT(DATE, source.start_date),
            target.due_dt                       = TRY_CONVERT(DATE, source.due_date),
            target.billable_flag                =
                CASE
                    WHEN LOWER(source.billable) = 'true' THEN 1
                    ELSE 0
                END,
            target.active_flag                  =
                CASE
                    WHEN REVERSE(LEFT(REVERSE(source.state),
                         CHARINDEX('/', REVERSE(source.state)) - 1))
                         IN ('Completed', 'Cancelled') THEN 0
                    ELSE 1
                END,
            target.client_sk                    =
                (
                    SELECT c.client_sk
                    FROM slv.client c
                    WHERE c.client_nk = source.primary_customer_name
                ),
            target.record_hash                  = source.record_hash,
            target.updated_ts                   = GETUTCDATE(),
            target.updated_by                   = 'etl_merge_slv_project'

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
            client_sk, record_hash, created_by, updated_by
        )
        VALUES
        (
            source.sysid, source.name, source.created_by_id,
            source.created_by_display_name, source.created_by_altair_code,
            source.project_manager_id, source.project_manager_display_name,
            source.project_manager_altair_code,
            CASE
                WHEN source.parent_project_id IS NULL THEN NULL
                ELSE REVERSE(LEFT(REVERSE(source.parent_project_id),
                     CHARINDEX('/', REVERSE(source.parent_project_id)) - 1))
            END,
            source.parent_project_name, source.primary_customer_name,
            CASE
                WHEN source.state IS NULL THEN NULL
                ELSE REVERSE(LEFT(REVERSE(source.state),
                     CHARINDEX('/', REVERSE(source.state)) - 1))
            END,
            CASE
                WHEN source.project_type IS NULL THEN NULL
                ELSE REVERSE(LEFT(REVERSE(source.project_type),
                     CHARINDEX('/', REVERSE(source.project_type)) - 1))
            END,
            TRY_CONVERT(DATE, source.start_date),
            TRY_CONVERT(DATE, source.due_date),
            CASE
                WHEN LOWER(source.billable) = 'true' THEN 1
                ELSE 0
            END,
            CASE
                WHEN REVERSE(LEFT(REVERSE(source.state),
                     CHARINDEX('/', REVERSE(source.state)) - 1))
                     IN ('Completed', 'Cancelled') THEN 0
                ELSE 1
            END,
            (
                SELECT c.client_sk
                FROM slv.client c
                WHERE c.client_nk = source.primary_customer_name
            ),
            source.record_hash,
            'etl_merge_slv_project',
            'etl_merge_slv_project'
        );

    DECLARE @rows_merged INT = @@ROWCOUNT;

    -- =========================================================
    -- Step 2: Re-resolve client_sk for any existing project
    -- where client_sk is still NULL.
    --
    -- This handles the case where a client mapping was added
    -- after the project was first loaded. The MERGE above only
    -- updates rows whose hash has changed, so previously loaded
    -- projects with NULL client_sk would never get resolved
    -- without this separate UPDATE.
    -- =========================================================
    UPDATE slv.project
    SET
        client_sk   = c.client_sk,
        updated_ts  = GETUTCDATE(),
        updated_by  = 'etl_merge_slv_project'
    FROM slv.project p
    INNER JOIN slv.client c
        ON c.client_nk = p.primary_customer_name
    WHERE p.client_sk IS NULL;

    DECLARE @rows_resolved INT = @@ROWCOUNT;

    INSERT INTO audit.row_count_log
    (pipeline_run_id, schema_name, table_name, load_stage, row_count, logged_ts)
    VALUES
    (@pipeline_run_id, 'slv', 'project', 'slv_merge', @rows_merged + @rows_resolved, GETUTCDATE());

END;

GO

