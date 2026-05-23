CREATE TABLE [brz].[user_raw] (
    [brz_id]                     INT            IDENTITY (1, 1) NOT NULL,
    [user_id]                    NVARCHAR (255) NOT NULL,
    [display_name]               NVARCHAR (255) NULL,
    [first_name]                 NVARCHAR (100) NULL,
    [last_name]                  NVARCHAR (100) NULL,
    [email]                      NVARCHAR (255) NULL,
    [user_name]                  NVARCHAR (255) NULL,
    [altair_code]                NVARCHAR (100) NULL,
    [department_id]              NVARCHAR (255) NULL,
    [discipline_role]            NVARCHAR (255) NULL,
    [position]                   NVARCHAR (255) NULL,
    [direct_manager_id]          NVARCHAR (255) NULL,
    [direct_manager_name]        NVARCHAR (255) NULL,
    [direct_manager_altair_code] NVARCHAR (100) NULL,
    [job_title_id]               NVARCHAR (255) NULL,
    [job_title_name]             NVARCHAR (255) NULL,
    [region_id]                  NVARCHAR (255) NULL,
    [region_name]                NVARCHAR (100) NULL,
    [contract_status_id]         NVARCHAR (255) NULL,
    [seniority_date]             NVARCHAR (50)  NULL,
    [actual_leaving_date]        NVARCHAR (50)  NULL,
    [is_active]                  NVARCHAR (10)  NULL,
    [last_updated_on]            NVARCHAR (50)  NULL,
    [created_on]                 NVARCHAR (50)  NULL,
    [record_hash]                NVARCHAR (64)  NOT NULL,
    [pipeline_run_id]            INT            NOT NULL,
    [source_file_name]           NVARCHAR (500) NOT NULL,
    [brz_loaded_ts]              DATETIME2 (7)  DEFAULT (getutcdate()) NOT NULL
);


GO

