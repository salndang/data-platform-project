CREATE   PROCEDURE ctl.log_reconciliation_chunk
    @reconciliation_run_id  INT,
    @chunk_start            NVARCHAR(50),
    @chunk_end              NVARCHAR(50),
    @row_count              INT
AS
BEGIN
    SET NOCOUNT ON;

    UPDATE ctl.reconciliation_run
    SET
        chunks_completed    = chunks_completed + 1,
        total_rows_loaded   = total_rows_loaded + @row_count,
        updated_ts          = GETUTCDATE()
    WHERE reconciliation_run_id = @reconciliation_run_id;

END;

GO


GRANT EXECUTE
    ON OBJECT::[ctl].[log_reconciliation_chunk] TO [mpbbheuw-adf]
    AS [dbo];
GO

