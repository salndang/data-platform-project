-- ============================================================
-- CREATE PROCEDURE: slv.etl_merge_slv_project_full
-- ============================================================
-- Purpose:
--   Wrapper that runs the full project silver chain in the
--   correct sequence. Used by the reconciliation pipeline
--   so a single silver_proc call covers all silver steps.
--
--   Step 1: Derive and merge clients from bronze project data
--   Step 2: Merge projects from bronze into silver
--
-- Parameters:
--   @pipeline_run_id — the ID of the current pipeline run
-- ============================================================

CREATE   PROCEDURE slv.etl_merge_slv_project_full
    @pipeline_run_id    INT

AS
BEGIN

    SET NOCOUNT ON;

    -- Step 1: Derive clients from project bronze data
    EXEC slv.etl_merge_slv_client
        @pipeline_run_id = @pipeline_run_id;

    -- Step 2: Merge projects into silver
    EXEC slv.etl_merge_slv_project
        @pipeline_run_id = @pipeline_run_id;

END;

GO

