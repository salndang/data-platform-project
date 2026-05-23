CREATE   PROCEDURE slv.etl_merge_slv_timesheet_entry
    @pipeline_run_id    INT

AS
BEGIN

    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM brz.timesheet_entry_raw)
    BEGIN
        PRINT 'No rows found in brz.timesheet_entry_raw. Exiting.';
        RETURN;
    END;

    SELECT
        timesheet_nk,
        user_id,
        user_name,
        user_altair_code,
        project_id,
        project_sysid,
        project_name,
        work_item_id,
        work_item_name,
        TRY_CONVERT(DECIMAL(10,2), hours_qty)               AS hours_qty,
        TRY_CONVERT(DECIMAL(18,2), burnt_fee_amt)           AS burnt_fee_amt,
        burnt_fee_currency_code,
        TRY_CONVERT(DECIMAL(18,2), billing_rate_amt)        AS billing_rate_amt,
        billing_rate_currency_code,
        TRY_CONVERT(DATE, reported_date)                    AS reported_dt,
        -- Capture when the timesheet was originally created in Planview
        TRY_CONVERT(DATETIME2, created_on)                  AS timesheet_created_on,
        record_hash

    INTO #cleaned_timesheets

    FROM brz.timesheet_entry_raw

    WHERE brz_id IN
    (
        SELECT MAX(brz_id)
        FROM brz.timesheet_entry_raw
        GROUP BY timesheet_nk
    );

    MERGE slv.timesheet_entry AS target

    USING #cleaned_timesheets AS source

    ON target.timesheet_entry_nk = source.timesheet_nk

    WHEN MATCHED AND target.record_hash != source.record_hash THEN
        UPDATE SET
            target.user_id                      = source.user_id,
            target.user_name                    = source.user_name,
            target.user_altair_code             = source.user_altair_code,
            target.project_id                   = source.project_id,
            target.project_sysid                = source.project_sysid,
            target.project_name                 = source.project_name,
            target.work_item_id                 = source.work_item_id,
            target.work_item_name               = source.work_item_name,
            target.hours_qty                    = source.hours_qty,
            target.burnt_fee_amt                = source.burnt_fee_amt,
            target.burnt_fee_currency_code      = source.burnt_fee_currency_code,
            target.billing_rate_amt             = source.billing_rate_amt,
            target.billing_rate_currency_code   = source.billing_rate_currency_code,
            target.reported_dt                  = source.reported_dt,
            target.timesheet_created_on         = source.timesheet_created_on,
            target.record_hash                  = source.record_hash,
            target.updated_ts                   = GETUTCDATE(),
            target.updated_by                   = 'etl_merge_slv_timesheet_entry'

    WHEN NOT MATCHED THEN
        INSERT
        (
            timesheet_entry_nk,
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
            reported_dt,
            timesheet_created_on,
            record_hash,
            created_by,
            updated_by
        )
        VALUES
        (
            source.timesheet_nk,
            source.user_id,
            source.user_name,
            source.user_altair_code,
            source.project_id,
            source.project_sysid,
            source.project_name,
            source.work_item_id,
            source.work_item_name,
            source.hours_qty,
            source.burnt_fee_amt,
            source.burnt_fee_currency_code,
            source.billing_rate_amt,
            source.billing_rate_currency_code,
            source.reported_dt,
            source.timesheet_created_on,
            source.record_hash,
            'etl_merge_slv_timesheet_entry',
            'etl_merge_slv_timesheet_entry'
        );

    DECLARE @rows_merged INT = @@ROWCOUNT;

    INSERT INTO audit.row_count_log
    (pipeline_run_id, schema_name, table_name, load_stage, row_count, logged_ts)
    VALUES
    (@pipeline_run_id, 'slv', 'timesheet_entry', 'slv_merge', @rows_merged, GETUTCDATE());

    DROP TABLE IF EXISTS #cleaned_timesheets;

END;

GO

