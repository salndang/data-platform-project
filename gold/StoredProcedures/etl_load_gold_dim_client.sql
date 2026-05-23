CREATE   PROCEDURE gold.etl_load_gold_dim_client
    @pipeline_run_id    INT
AS
BEGIN

    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM slv.client)
    BEGIN
        PRINT 'No rows found in slv.client. Exiting.';
        RETURN;
    END;

    -- =========================================================
    -- Merge slv.client into gold.dim_client.
    --
    -- client_sk is passed directly from slv.client so that
    -- gold and silver always use the same surrogate key values.
    -- No identity generation happens in gold.
    -- =========================================================
    MERGE gold.dim_client AS target

    USING slv.client AS source

    ON target.client_nk = source.client_nk

    WHEN MATCHED AND target.record_hash != source.record_hash THEN
        UPDATE SET
            target.client_name          = source.client_name,
            target.business_line_code   = source.business_line_code,
            target.record_hash          = source.record_hash,
            target.updated_ts           = GETUTCDATE(),
            target.updated_by           = 'etl_load_gold_dim_client'

    WHEN NOT MATCHED THEN
        INSERT
        (
            client_sk,
            client_nk,
            client_name,
            business_line_code,
            record_hash,
            created_by,
            updated_by
        )
        VALUES
        (
            -- Pass silver client_sk directly — no identity
            source.client_sk,
            source.client_nk,
            source.client_name,
            source.business_line_code,
            source.record_hash,
            'etl_load_gold_dim_client',
            'etl_load_gold_dim_client'
        );

    DECLARE @rows_merged INT = @@ROWCOUNT;

    INSERT INTO audit.row_count_log
    (pipeline_run_id, schema_name, table_name, load_stage, row_count, logged_ts)
    VALUES
    (@pipeline_run_id, 'gold', 'dim_client', 'gold_load', @rows_merged, GETUTCDATE());

END;

GO

