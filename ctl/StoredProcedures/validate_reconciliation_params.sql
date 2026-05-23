CREATE   PROCEDURE ctl.validate_reconciliation_params
    @source_entity      NVARCHAR(100),
    @start_watermark    NVARCHAR(50),
    @end_watermark      NVARCHAR(50),
    @chunk_size_days    INT

AS
BEGIN
    -- Entity must exist and be active
    IF NOT EXISTS (
        SELECT 1 FROM ctl.reconciliation_entity_config
        WHERE entity_name = @source_entity
        AND   is_enabled   = 1
    )
    BEGIN
        RAISERROR('Entity not found or not enabled: %s', 16, 1, @source_entity);
        RETURN;
    END;

    -- End watermark must be after start watermark
    IF TRY_CONVERT(DATETIME2, @end_watermark)
       <= TRY_CONVERT(DATETIME2, @start_watermark)
    BEGIN
        RAISERROR('end_watermark must be after start_watermark.', 16, 1);
        RETURN;
    END;

    -- Chunk size must be positive
    IF @chunk_size_days <= 0
    BEGIN
        RAISERROR('chunk_size_days must be greater than zero.', 16, 1);
        RETURN;
    END;
END;

GO


GRANT EXECUTE
    ON OBJECT::[ctl].[validate_reconciliation_params] TO [mpbbheuw-adf]
    AS [dbo];
GO

