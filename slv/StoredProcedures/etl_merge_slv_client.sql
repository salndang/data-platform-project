CREATE PROCEDURE slv.etl_merge_slv_client
    @pipeline_run_id INT
AS
BEGIN

    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM brz.project_raw)
    BEGIN
        PRINT 'No rows found in brz.project_raw. Exiting.';
        RETURN;
    END;

    -- Clear previous DQ results for this table before logging new ones.
    -- Sits after the early-exit check so we only clear if the run proceeds.
    DELETE FROM audit.data_quality_issue
    WHERE table_name = 'client';

    -- =========================================================
    -- Step 1: Build a distinct list of clients from bronze
    --         and attempt to resolve each one via the mapping
    -- =========================================================
    SELECT DISTINCT
        p.primary_customer_name                 AS planview_client_name,
        cm.client_name                          AS client_name,
        cm.business_line_code                   AS business_line_code,
        CASE
            WHEN cm.client_mapping_id IS NULL THEN 1
            ELSE 0
        END                                     AS unmapped_flag,
        CASE
            WHEN cm.client_mapping_id IS NULL THEN NULL
            ELSE CONVERT(
                NVARCHAR(64),
                HASHBYTES('SHA2_256',
                    ISNULL(cm.client_name,          '') + '|' +
                    ISNULL(cm.business_line_code,   '')
                ),
                2
            )
        END                                     AS record_hash

    INTO #resolved_clients

    FROM brz.project_raw p

    LEFT JOIN ctl.client_mapping cm
        ON  cm.planview_client_name = p.primary_customer_name
        AND cm.is_active_flag       = 1

    WHERE p.primary_customer_name IS NOT NULL;

    -- =========================================================
    -- Step 2: Log data quality issues for unmapped clients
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
        'slv', 'client',
        'UNMAPPED_CLIENT',
        'No match found in ctl.client_mapping for this '
        + 'primary_customer_name. Client not inserted into '
        + 'slv.client. Add a row to ctl.client_mapping to resolve.',
        planview_client_name,
        1, 'WARNING', GETUTCDATE()
    FROM #resolved_clients
    WHERE unmapped_flag = 1;

    -- =========================================================
    -- Step 3: Merge resolved clients into slv.client
    -- =========================================================
    MERGE slv.client AS target

    USING
    (
        SELECT
            planview_client_name,
            client_name,
            business_line_code,
            record_hash
        FROM #resolved_clients
        WHERE unmapped_flag = 0
    ) AS source

    ON target.client_nk = source.planview_client_name

    WHEN MATCHED AND target.record_hash != source.record_hash THEN
        UPDATE SET
            target.client_name          = source.client_name,
            target.business_line_code   = source.business_line_code,
            target.record_hash          = source.record_hash,
            target.updated_ts           = GETUTCDATE(),
            target.updated_by           = 'etl_merge_slv_client'

    WHEN NOT MATCHED THEN
        INSERT
        (
            client_nk, client_name, business_line_code,
            record_hash, created_by, updated_by
        )
        VALUES
        (
            source.planview_client_name,
            source.client_name,
            source.business_line_code,
            source.record_hash,
            'etl_merge_slv_client',
            'etl_merge_slv_client'
        );

    DECLARE @rows_merged INT = @@ROWCOUNT;

    -- =========================================================
    -- Step 4: Log row counts
    -- =========================================================
    INSERT INTO audit.row_count_log
    (pipeline_run_id, schema_name, table_name, load_stage, row_count, logged_ts)
    VALUES
    (@pipeline_run_id, 'slv', 'client', 'slv_merge', @rows_merged, GETUTCDATE());

    DROP TABLE IF EXISTS #resolved_clients;

END;

GO

