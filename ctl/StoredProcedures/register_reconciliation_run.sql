CREATE   PROCEDURE ctl.register_reconciliation_run
    @source_entity      NVARCHAR(100),
    @start_watermark    NVARCHAR(50),
    @end_watermark      NVARCHAR(50),
    @chunk_size_days    INT,
    @force_reload       BIT,
    @reconcile_reason   NVARCHAR(500)

AS
BEGIN
    SET NOCOUNT ON;

    -- Look up the source_entity_id for this entity
    -- so we can register correctly in ctl.pipeline_run
    DECLARE @source_entity_id INT;

    SELECT @source_entity_id = source_entity_id
    FROM ctl.source_entity
    WHERE entity_name = @source_entity;

    IF @source_entity_id IS NULL
    BEGIN
        RAISERROR('source_entity_id not found for entity: %s', 16, 1, @source_entity);
        RETURN;
    END;

    -- Register a row in ctl.pipeline_run so all audit
    -- foreign key constraints resolve correctly
    INSERT INTO ctl.pipeline_run
    (
        source_entity_id,
        adf_run_id,
        run_start_ts,
        status,
        created_ts,
        created_by
    )
    VALUES
    (
        @source_entity_id,
        'reconciliation',
        GETUTCDATE(),
        'RUNNING',
        GETUTCDATE(),
        'pl_reconciliation_manual'
    );

    DECLARE @pipeline_run_id INT = SCOPE_IDENTITY();

    -- Register the reconciliation run linked to the
    -- pipeline_run_id so both tables stay in sync
    INSERT INTO ctl.reconciliation_run
    (
        source_entity,
        start_watermark,
        end_watermark,
        chunk_size_days,
        force_reload,
        reconcile_reason,
        status,
        pipeline_run_id
    )
    VALUES
    (
        @source_entity,
        TRY_CONVERT(DATETIME2, @start_watermark),
        TRY_CONVERT(DATETIME2, @end_watermark),
        @chunk_size_days,
        @force_reload,
        @reconcile_reason,
        'RUNNING',
        @pipeline_run_id
    );

    -- Return pipeline_run_id — ADF uses this for all
    -- downstream audit logging, not reconciliation_run_id
    SELECT @pipeline_run_id AS reconciliation_run_id;

END;

GO


GRANT EXECUTE
    ON OBJECT::[ctl].[register_reconciliation_run] TO [mpbbheuw-adf]
    AS [dbo];
GO

