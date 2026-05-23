CREATE   PROCEDURE brz.etl_load_brz_sold_time_raw
    @pipeline_run_id INT
AS
BEGIN

    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM stg.planview_sold_time)
    BEGIN
        PRINT 'No rows found in stg.planview_sold_time. Exiting.';
        RETURN;
    END;

    -- =========================================================
    -- Step 1: Unpack the JSON entities array into a temp table
    --
    -- Each row in stg.planview_sold_time contains a full API
    -- response page wrapped as {"entities":[...]}
    -- CROSS APPLY OPENJSON explodes that array so we get one
    -- row per entity, stored in p.value as a JSON string.
    --
    -- We filter out rows where ExternalID is NULL — these are
    -- placeholder or malformed records not worth loading.
    -- =========================================================
    SELECT
        s.source_file_name,
        p.value     AS entity_json,
        p.[key]     AS array_index
    INTO #sold_time_records
    FROM stg.planview_sold_time AS s
    CROSS APPLY OPENJSON(s.raw_json, '$.entities') AS p
    WHERE JSON_VALUE(p.value, '$.ExternalID') IS NOT NULL;

    -- =========================================================
    -- Step 2: Delete and insert inside a transaction
    --
    -- We delete existing bronze rows for the same natural keys
    -- before inserting fresh ones. This makes the load
    -- idempotent — safe to re-run if a pipeline fails.
    -- =========================================================
    BEGIN TRANSACTION;

    BEGIN TRY

        DELETE FROM brz.sold_time_raw
        WHERE sold_time_nk IN
        (
            SELECT JSON_VALUE(entity_json, '$.ExternalID')
            FROM #sold_time_records
        );

        INSERT INTO brz.sold_time_raw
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
            resource_department_id,
            sold_job_title,
            sold_revenue_amt,
            sold_revenue_currency_code,
            sold_hours_qty,
            burnt_fee_amt,
            burnt_fee_currency_code,
            last_updated_on,
            record_hash,
            pipeline_run_id,
            source_file_name
        )
        SELECT
            -- Natural key
            JSON_VALUE(entity_json, '$.ExternalID')                         AS sold_time_nk,

            -- Task reference
            JSON_VALUE(entity_json, '$.WorkItem.id')                        AS task_id,
            JSON_VALUE(entity_json, '$.WorkItem.SYSID')                     AS task_sysid,
            JSON_VALUE(entity_json, '$.WorkItem.Name')                      AS task_name,

            -- Project reference
            JSON_VALUE(entity_json, '$.WorkItem.Project.id')                AS project_id,
            JSON_VALUE(entity_json, '$.WorkItem.Project.SYSID')             AS project_sysid,
            JSON_VALUE(entity_json, '$.WorkItem.Project.Name')              AS project_name,

            -- Resource reference
            JSON_VALUE(entity_json, '$.Resource.id')                        AS resource_user_id,
            JSON_VALUE(entity_json, '$.Resource.DisplayName')               AS resource_display_name,
            JSON_VALUE(entity_json, '$.Resource.C_BBHDepartment.id')        AS resource_department_id,

            -- Sold details
            JSON_VALUE(entity_json, '$.C_SoldJobTitle')                     AS sold_job_title,

            -- Sold revenue — nested object
            JSON_VALUE(entity_json, '$.C_SoldRevenue.value')                AS sold_revenue_amt,
            JSON_VALUE(entity_json, '$.C_SoldRevenue.currency')             AS sold_revenue_currency_code,

            -- Sold hours — nested object
            JSON_VALUE(entity_json, '$.C_SoldHours.value')                  AS sold_hours_qty,

            -- Burnt fee — nested object
            JSON_VALUE(entity_json, '$.C_BurntFeeResourceLink.value')       AS burnt_fee_amt,
            JSON_VALUE(entity_json, '$.C_BurntFeeResourceLink.currency')    AS burnt_fee_currency_code,

            -- Watermark
            JSON_VALUE(entity_json, '$.LastUpdatedOn')                      AS last_updated_on,

            -- Record hash — covers all fields that matter for
            -- change detection in the silver merge
            CONVERT(
                NVARCHAR(64),
                HASHBYTES('SHA2_256',
                    ISNULL(JSON_VALUE(entity_json, '$.ExternalID'),                         '') + '|' +
                    ISNULL(JSON_VALUE(entity_json, '$.WorkItem.Project.SYSID'),             '') + '|' +
                    ISNULL(JSON_VALUE(entity_json, '$.Resource.id'),                        '') + '|' +
                    ISNULL(JSON_VALUE(entity_json, '$.Resource.C_BBHDepartment.id'),        '') + '|' +
                    ISNULL(JSON_VALUE(entity_json, '$.C_SoldJobTitle'),                     '') + '|' +
                    ISNULL(JSON_VALUE(entity_json, '$.C_SoldRevenue.value'),                '') + '|' +
                    ISNULL(JSON_VALUE(entity_json, '$.C_SoldRevenue.currency'),             '') + '|' +
                    ISNULL(JSON_VALUE(entity_json, '$.C_SoldHours.value'),                  '') + '|' +
                    ISNULL(JSON_VALUE(entity_json, '$.C_BurntFeeResourceLink.value'),       '') + '|' +
                    ISNULL(JSON_VALUE(entity_json, '$.C_BurntFeeResourceLink.currency'),    '')
                ),
                2
            )                                                               AS record_hash,

            @pipeline_run_id                                                AS pipeline_run_id,
            source_file_name                                                AS source_file_name

        FROM #sold_time_records;

        DECLARE @rows_inserted INT = @@ROWCOUNT;

        COMMIT TRANSACTION;

    END TRY
    BEGIN CATCH
        ROLLBACK TRANSACTION;
        THROW;
    END CATCH;

    INSERT INTO audit.row_count_log
    (pipeline_run_id, schema_name, table_name, load_stage, row_count, logged_ts)
    VALUES
    (@pipeline_run_id, 'brz', 'sold_time_raw', 'brz_load', @rows_inserted, GETUTCDATE());

    DROP TABLE IF EXISTS #sold_time_records;

END;

GO

