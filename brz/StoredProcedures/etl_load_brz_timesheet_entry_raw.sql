CREATE PROCEDURE brz.etl_load_brz_timesheet_entry_raw
    @pipeline_run_id INT
AS
BEGIN

    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM stg.planview_timesheets)
    BEGIN
        PRINT 'No rows found in stg.planview_timesheets. Exiting.';
        RETURN;
    END;

    -- =========================================================
    -- Step 1: Unpack the JSON entities array into a temp table
    -- =========================================================
    SELECT
        s.source_file_name,
        p.value     AS timesheet_json,
        p.[key]     AS array_index
    INTO #timesheet_records
    FROM stg.planview_timesheets AS s
    CROSS APPLY OPENJSON(s.raw_json, '$.entities') AS p
    WHERE JSON_VALUE(p.value, '$.ExternalID') IS NOT NULL;

    -- =========================================================
    -- Step 2: Remove duplicates keeping last occurrence
    -- =========================================================
    DELETE t1
    FROM #timesheet_records AS t1
    INNER JOIN #timesheet_records AS t2
        ON  JSON_VALUE(t1.timesheet_json, '$.ExternalID') = JSON_VALUE(t2.timesheet_json, '$.ExternalID')
        AND t1.array_index < t2.array_index;

    -- =========================================================
    -- Step 3: Delete and insert inside a transaction
    -- =========================================================
    BEGIN TRANSACTION;

    BEGIN TRY

        -- Remove existing bronze rows for timesheets being reloaded
        DELETE FROM brz.timesheet_entry_raw
        WHERE timesheet_nk IN
        (
            SELECT JSON_VALUE(timesheet_json, '$.ExternalID')
            FROM #timesheet_records
        );

        INSERT INTO brz.timesheet_entry_raw
        (
            timesheet_nk,
            user_id,
            user_name,
            user_altair_code,
            project_id,
            project_sysid,
            project_name,
            work_item_id,
            work_item_name,
            hours_qty,
            burnt_fee_amt,
            burnt_fee_currency_code,
            billing_rate_amt,
            billing_rate_currency_code,
            reported_date,
            last_updated_on,
            created_on,
            record_hash,
            pipeline_run_id,
            source_file_name
        )
        SELECT
            JSON_VALUE(timesheet_json, '$.ExternalID')                      AS timesheet_nk,
            JSON_VALUE(timesheet_json, '$.ReportedBy.id')                   AS user_id,
            JSON_VALUE(timesheet_json, '$.ReportedBy.Name')                 AS user_name,
            JSON_VALUE(timesheet_json, '$.ReportedBy.C_AltairCode')         AS user_altair_code,
            JSON_VALUE(timesheet_json, '$.Project.id')                      AS project_id,
            JSON_VALUE(timesheet_json, '$.Project.SYSID')                   AS project_sysid,
            JSON_VALUE(timesheet_json, '$.Project.Name')                    AS project_name,
            JSON_VALUE(timesheet_json, '$.WorkItem.id')                     AS work_item_id,
            JSON_VALUE(timesheet_json, '$.WorkItem.Name')                   AS work_item_name,
            JSON_VALUE(timesheet_json, '$.C_DurationHours')                 AS hours_qty,
            JSON_VALUE(timesheet_json, '$.C_BurntFee.value')                AS burnt_fee_amt,
            JSON_VALUE(timesheet_json, '$.C_BurntFee.currency')             AS burnt_fee_currency_code,
            JSON_VALUE(timesheet_json, '$.C_BillingRateOfResource.value')   AS billing_rate_amt,
            JSON_VALUE(timesheet_json, '$.C_BillingRateOfResource.currency') AS billing_rate_currency_code,
            JSON_VALUE(timesheet_json, '$.ReportedDate')                    AS reported_date,
            JSON_VALUE(timesheet_json, '$.LastUpdatedOn')                   AS last_updated_on,
            JSON_VALUE(timesheet_json, '$.CreatedOn')                       AS created_on,
            CONVERT(
                NVARCHAR(64),
                HASHBYTES('SHA2_256',
                    ISNULL(JSON_VALUE(timesheet_json, '$.ExternalID'),                          '') + '|' +
                    ISNULL(JSON_VALUE(timesheet_json, '$.ReportedBy.id'),                       '') + '|' +
                    ISNULL(JSON_VALUE(timesheet_json, '$.Project.SYSID'),                       '') + '|' +
                    ISNULL(JSON_VALUE(timesheet_json, '$.C_DurationHours'),                     '') + '|' +
                    ISNULL(JSON_VALUE(timesheet_json, '$.C_BurntFee.value'),                    '') + '|' +
                    ISNULL(JSON_VALUE(timesheet_json, '$.C_BurntFee.currency'),                 '') + '|' +
                    ISNULL(JSON_VALUE(timesheet_json, '$.C_BillingRateOfResource.value'),       '') + '|' +
                    ISNULL(JSON_VALUE(timesheet_json, '$.C_BillingRateOfResource.currency'),    '') + '|' +
                    ISNULL(JSON_VALUE(timesheet_json, '$.ReportedDate'),                        '')
                ),
                2
            )                                                               AS record_hash,
            @pipeline_run_id                                                AS pipeline_run_id,
            source_file_name                                                AS source_file_name

        FROM #timesheet_records;

        DECLARE @rows_inserted INT = @@ROWCOUNT;

        COMMIT TRANSACTION;

    END TRY
    BEGIN CATCH
        ROLLBACK TRANSACTION;
        THROW;
    END CATCH;

    -- =========================================================
    -- Step 4: Log row count to audit
    -- =========================================================
    INSERT INTO audit.row_count_log
    (pipeline_run_id, schema_name, table_name, load_stage, row_count, logged_ts)
    VALUES
    (@pipeline_run_id, 'brz', 'timesheet_entry_raw', 'brz_load', @rows_inserted, GETUTCDATE());

    DROP TABLE IF EXISTS #timesheet_records;

END;

GO

