CREATE PROCEDURE brz.etl_load_brz_user_raw
    @pipeline_run_id INT
AS
BEGIN

    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM stg.planview_users)
    BEGIN
        PRINT 'No rows found in stg.planview_users. Exiting.';
        RETURN;
    END;

    SELECT
        s.source_file_name,
        p.value     AS user_json,
        p.[key]     AS array_index
    INTO #user_records
    FROM stg.planview_users AS s
    CROSS APPLY OPENJSON(s.raw_json, '$.entities') AS p
    WHERE JSON_VALUE(p.value, '$.id') IS NOT NULL;

    DELETE t1
    FROM #user_records AS t1
    INNER JOIN #user_records AS t2
        ON  JSON_VALUE(t1.user_json, '$.id') = JSON_VALUE(t2.user_json, '$.id')
        AND t1.array_index < t2.array_index;

    BEGIN TRANSACTION;

    BEGIN TRY

        DELETE FROM brz.user_raw
        WHERE user_id IN
        (
            SELECT JSON_VALUE(user_json, '$.id')
            FROM #user_records
        );

        INSERT INTO brz.user_raw
        (
            user_id,
            display_name,
            first_name,
            last_name,
            email,
            user_name,
            altair_code,
            department_id,      -- now correctly reads $.C_BBHDepartment.id
            discipline_role,
            position,
            direct_manager_id,
            direct_manager_name,
            direct_manager_altair_code,
            job_title_id,
            job_title_name,
            region_id,
            region_name,
            contract_status_id,
            seniority_date,
            actual_leaving_date,
            is_active,
            last_updated_on,
            created_on,
            record_hash,
            pipeline_run_id,
            source_file_name
        )
        SELECT
            JSON_VALUE(user_json, '$.id')                               AS user_id,
            JSON_VALUE(user_json, '$.DisplayName')                      AS display_name,
            JSON_VALUE(user_json, '$.FirstName')                        AS first_name,
            JSON_VALUE(user_json, '$.LastName')                         AS last_name,
            JSON_VALUE(user_json, '$.Email')                            AS email,
            JSON_VALUE(user_json, '$.UserName')                         AS user_name,
            JSON_VALUE(user_json, '$.C_AltairCode')                     AS altair_code,
            -- Fixed: was $.C_BBHDepartment, now correctly $.C_BBHDepartment.id
            JSON_VALUE(user_json, '$.C_BBHDepartment.id')               AS department_id,
            JSON_VALUE(user_json, '$.C_DisciplineRole')                 AS discipline_role,
            JSON_VALUE(user_json, '$.C_PositionTitle')                  AS position,
            JSON_VALUE(user_json, '$.DirectManager.id')                 AS direct_manager_id,
            JSON_VALUE(user_json, '$.DirectManager.Name')               AS direct_manager_name,
            JSON_VALUE(user_json, '$.DirectManager.C_AltairCode')       AS direct_manager_altair_code,
            NULL                                                        AS job_title_id,
            JSON_VALUE(user_json, '$.JobTitle.Name')                    AS job_title_name,
            NULL                                                        AS region_id,
            JSON_VALUE(user_json, '$.C_BBHRegion.Name')                 AS region_name,
            JSON_VALUE(user_json, '$.C_ContractStatus')                 AS contract_status_id,
            JSON_VALUE(user_json, '$.C_SeniorityDate')                  AS seniority_date,
            JSON_VALUE(user_json, '$.C_ActualLeavingDate')              AS actual_leaving_date,
            JSON_VALUE(user_json, '$.C_IsActive')                       AS is_active,
            JSON_VALUE(user_json, '$.LastUpdatedOn')                    AS last_updated_on,
            JSON_VALUE(user_json, '$.CreatedOn')                        AS created_on,
            CONVERT(
                NVARCHAR(64),
                HASHBYTES('SHA2_256',
                    ISNULL(JSON_VALUE(user_json, '$.id'),                       '') + '|' +
                    ISNULL(JSON_VALUE(user_json, '$.DisplayName'),              '') + '|' +
                    ISNULL(JSON_VALUE(user_json, '$.C_BBHDepartment.id'),       '') + '|' +
                    ISNULL(JSON_VALUE(user_json, '$.C_DisciplineRole'),         '') + '|' +
                    ISNULL(JSON_VALUE(user_json, '$.DirectManager.id'),         '') + '|' +
                    ISNULL(JSON_VALUE(user_json, '$.C_ContractStatus'),         '') + '|' +
                    ISNULL(JSON_VALUE(user_json, '$.C_IsActive'),               '') + '|' +
                    ISNULL(JSON_VALUE(user_json, '$.C_SeniorityDate'),          '')
                ),
                2
            )                                                           AS record_hash,
            @pipeline_run_id                                            AS pipeline_run_id,
            source_file_name                                            AS source_file_name

        FROM #user_records;

        DECLARE @rows_inserted INT = @@ROWCOUNT;

        COMMIT TRANSACTION;

    END TRY
    BEGIN CATCH
        ROLLBACK TRANSACTION;
        THROW;
    END CATCH;

    INSERT INTO audit.row_count_log
    (pipeline_run_id, schema_name, table_name, load_stage, row_count, logged_ts)
    VALUES
    (@pipeline_run_id, 'brz', 'user_raw', 'brz_load', @rows_inserted, GETUTCDATE());

    DROP TABLE IF EXISTS #user_records;

END;

GO

