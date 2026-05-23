CREATE   PROCEDURE ctl.complete_reconciliation_run
    @reconciliation_run_id  INT,
    @status                 NVARCHAR(20)

AS
BEGIN
    SET NOCOUNT ON;

    -- Close the reconciliation run record
    UPDATE ctl.reconciliation_run
    SET
        status          = @status,
        completed_ts    = GETUTCDATE(),
        updated_ts      = GETUTCDATE()
    WHERE reconciliation_run_id = @reconciliation_run_id;

    -- Also close the linked pipeline_run row
    UPDATE ctl.pipeline_run
    SET
        run_end_ts  = GETUTCDATE(),
        status      = @status
    WHERE pipeline_run_id IN
    (
        SELECT pipeline_run_id
        FROM ctl.reconciliation_run
        WHERE reconciliation_run_id = @reconciliation_run_id
    );

END;

GO


GRANT EXECUTE
    ON OBJECT::[ctl].[complete_reconciliation_run] TO [mpbbheuw-adf]
    AS [dbo];
GO

