CREATE   PROCEDURE gold.etl_load_gold_dim_department
    @pipeline_run_id INT

AS
BEGIN

    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM ctl.department_mapping WHERE is_active_flag = 1)
    BEGIN
        PRINT 'No active rows found in ctl.department_mapping. Exiting.';
        RETURN;
    END;

    MERGE gold.dim_department AS target

    USING
    (
        SELECT
            business_line_code + '|' + sub_department_name AS department_nk,
            sub_department_name                             AS department_display_name,
            sub_department_name                             AS sub_department_name,
            business_line_code
        FROM ctl.department_mapping
        WHERE is_active_flag = 1
        GROUP BY
            business_line_code,
            sub_department_name
    ) AS source

    ON target.department_nk = source.department_nk

    -- Update business_line_code and sub_department_name if either changes
    -- Display name is still left untouched as it is manually maintained
    WHEN MATCHED AND (
        target.business_line_code  != source.business_line_code
        OR target.sub_department_name != source.sub_department_name
    ) THEN
        UPDATE SET
            target.business_line_code  = source.business_line_code,
            target.sub_department_name = source.sub_department_name,
            target.updated_ts          = GETUTCDATE(),
            target.updated_by          = 'etl_load_gold_dim_department'

    WHEN NOT MATCHED THEN
        INSERT
        (
            department_nk,
            department_display_name,
            sub_department_name,
            business_line_code,
            created_by,
            updated_by
        )
        VALUES
        (
            source.department_nk,
            source.department_display_name,
            source.sub_department_name,
            source.business_line_code,
            'etl_load_gold_dim_department',
            'etl_load_gold_dim_department'
        );

    DECLARE @rows_merged INT = @@ROWCOUNT;

    INSERT INTO audit.row_count_log
    (pipeline_run_id, schema_name, table_name, load_stage, row_count, logged_ts)
    VALUES
    (@pipeline_run_id, 'gold', 'dim_department', 'gold_load', @rows_merged, GETUTCDATE());

END;
GO

