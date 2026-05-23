CREATE PROCEDURE brz.etl_load_brz_project_raw
    @pipeline_run_id INT
AS
BEGIN

    SET NOCOUNT ON;

    -- Exit early if staging is empty
    IF NOT EXISTS (SELECT 1 FROM stg.planview_projects)
    BEGIN
        PRINT 'No rows found in stg.planview_projects. Exiting.';
        RETURN;
    END;

    -- =========================================================
    -- Step 1: Unpack the JSON from staging into a temp table.
    -- We do this outside the transaction because if this fails
    -- nothing in bronze has been touched yet.
    -- =========================================================
    SELECT
        s.source_file_name,
        p.value     AS project_json,
        p.[key]     AS array_index
    INTO #project_records
    FROM stg.planview_projects AS s
    CROSS APPLY OPENJSON(s.raw_json, '$.entities') AS p
    WHERE JSON_VALUE(p.value, '$.SYSID') IS NOT NULL;

    -- =========================================================
    -- Step 2: Delete and insert inside a transaction.
    -- If the insert fails for any reason, the delete is
    -- rolled back automatically. Bronze is never left in a
    -- partial or empty state.
    -- =========================================================
    BEGIN TRANSACTION;

    BEGIN TRY

        -- Remove any existing bronze rows for projects
        -- that are about to be reloaded.
        -- Matching on sysid means this works correctly
        -- even when a retry gets a new pipeline_run_id.
        DELETE FROM brz.project_raw
        WHERE sysid IN
        (
            SELECT JSON_VALUE(project_json, '$.SYSID')
            FROM #project_records
        );

        -- Insert one fresh row per project into bronze
        INSERT INTO brz.project_raw
        (
            sysid,
            name,
            created_by_id,
            created_by_display_name,
            created_by_altair_code,
            project_manager_id,
            project_manager_display_name,
            project_manager_altair_code,
            parent_project_id,
            parent_project_name,
            primary_customer_name,
            state,
            project_type,
            start_date,
            due_date,
            last_updated_on,
            created_on,
            billable,
            record_hash,
            pipeline_run_id,
            source_file_name
        )
        SELECT
            JSON_VALUE(project_json, '$.SYSID')                             AS sysid,
            JSON_VALUE(project_json, '$.Name')                              AS name,
            JSON_VALUE(project_json, '$.CreatedBy.id')                      AS created_by_id,
            JSON_VALUE(project_json, '$.CreatedBy.DisplayName')             AS created_by_display_name,
            JSON_VALUE(project_json, '$.CreatedBy.C_AltairCode')            AS created_by_altair_code,
            JSON_VALUE(project_json, '$.ProjectManager.id')                 AS project_manager_id,
            JSON_VALUE(project_json, '$.ProjectManager.DisplayName')        AS project_manager_display_name,
            JSON_VALUE(project_json, '$.ProjectManager.C_AltairCode')       AS project_manager_altair_code,
            JSON_VALUE(project_json, '$.ParentProject.id')                  AS parent_project_id,
            JSON_VALUE(project_json, '$.ParentProject.Name')                AS parent_project_name,
            JSON_VALUE(project_json, '$.C_BBHPrimaryCustomer.Name')         AS primary_customer_name,
            JSON_VALUE(project_json, '$.State.id')                          AS state,
            JSON_VALUE(project_json, '$.ProjectType.id')                    AS project_type,
            JSON_VALUE(project_json, '$.StartDate')                         AS start_date,
            JSON_VALUE(project_json, '$.DueDate')                           AS due_date,
            JSON_VALUE(project_json, '$.LastUpdatedOn')                     AS last_updated_on,
            JSON_VALUE(project_json, '$.CreatedOn')                         AS created_on,
            JSON_VALUE(project_json, '$.Billable')                          AS billable,
            CONVERT(
                NVARCHAR(64),
                HASHBYTES('SHA2_256',
                    ISNULL(JSON_VALUE(project_json, '$.SYSID'),                         '') + '|' +
                    ISNULL(JSON_VALUE(project_json, '$.Name'),                          '') + '|' +
                    ISNULL(JSON_VALUE(project_json, '$.CreatedBy.id'),                  '') + '|' +
                    ISNULL(JSON_VALUE(project_json, '$.CreatedBy.DisplayName'),         '') + '|' +
                    ISNULL(JSON_VALUE(project_json, '$.CreatedBy.C_AltairCode'),        '') + '|' +
                    ISNULL(JSON_VALUE(project_json, '$.ProjectManager.id'),             '') + '|' +
                    ISNULL(JSON_VALUE(project_json, '$.ProjectManager.DisplayName'),    '') + '|' +
                    ISNULL(JSON_VALUE(project_json, '$.ProjectManager.C_AltairCode'),   '') + '|' +
                    ISNULL(JSON_VALUE(project_json, '$.ParentProject.id'),              '') + '|' +
                    ISNULL(JSON_VALUE(project_json, '$.ParentProject.Name'),            '') + '|' +
                    ISNULL(JSON_VALUE(project_json, '$.C_BBHPrimaryCustomer.Name'),     '') + '|' +
                    ISNULL(JSON_VALUE(project_json, '$.State.id'),                      '') + '|' +
                    ISNULL(JSON_VALUE(project_json, '$.ProjectType.id'),                '') + '|' +
                    ISNULL(JSON_VALUE(project_json, '$.StartDate'),                     '') + '|' +
                    ISNULL(JSON_VALUE(project_json, '$.DueDate'),                       '') + '|' +
                    ISNULL(JSON_VALUE(project_json, '$.LastUpdatedOn'),                 '') + '|' +
                    ISNULL(JSON_VALUE(project_json, '$.CreatedOn'),                     '') + '|' +
                    ISNULL(JSON_VALUE(project_json, '$.Billable'),                      '')
                ),
                2
            )                                                               AS record_hash,
            @pipeline_run_id                                                AS pipeline_run_id,
            source_file_name                                                AS source_file_name

        FROM #project_records;

        -- Capture row count before committing.
        -- COMMIT resets @@ROWCOUNT to 0 so we must
        -- save it here while it still has the insert count.
        DECLARE @rows_inserted INT = @@ROWCOUNT;

        -- Both operations succeeded — make them permanent
        COMMIT TRANSACTION;

    END TRY
    BEGIN CATCH

        -- Something went wrong — roll everything back.
        -- Bronze is restored to exactly how it was before
        -- this procedure started.
        ROLLBACK TRANSACTION;

        -- Re-raise the error so ADF knows the procedure
        -- failed and marks the pipeline run accordingly.
        THROW;

    END CATCH;

    -- =========================================================
    -- Step 3: Log the row count to audit.
    -- This runs after the transaction has committed so we
    -- only log successful inserts.
    -- =========================================================
    INSERT INTO audit.row_count_log
    (pipeline_run_id, schema_name, table_name, load_stage, row_count, logged_ts)
    VALUES
    (@pipeline_run_id, 'brz', 'project_raw', 'brz_load', @rows_inserted, GETUTCDATE());

    DROP TABLE IF EXISTS #project_records;

END;

GO

