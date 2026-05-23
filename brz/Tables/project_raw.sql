CREATE TABLE [brz].[project_raw] (
    [brz_id]                       INT            IDENTITY (1, 1) NOT NULL,
    [sysid]                        NVARCHAR (100) NOT NULL,
    [name]                         NVARCHAR (500) NULL,
    [created_by_id]                NVARCHAR (255) NULL,
    [created_by_display_name]      NVARCHAR (255) NULL,
    [created_by_altair_code]       NVARCHAR (100) NULL,
    [project_manager_id]           NVARCHAR (255) NULL,
    [project_manager_display_name] NVARCHAR (255) NULL,
    [project_manager_altair_code]  NVARCHAR (100) NULL,
    [parent_project_id]            NVARCHAR (255) NULL,
    [parent_project_name]          NVARCHAR (500) NULL,
    [primary_customer_name]        NVARCHAR (500) NULL,
    [state]                        NVARCHAR (100) NULL,
    [project_type]                 NVARCHAR (100) NULL,
    [start_date]                   NVARCHAR (50)  NULL,
    [due_date]                     NVARCHAR (50)  NULL,
    [last_updated_on]              NVARCHAR (50)  NULL,
    [created_on]                   NVARCHAR (50)  NULL,
    [billable]                     NVARCHAR (10)  NULL,
    [record_hash]                  NVARCHAR (64)  NOT NULL,
    [pipeline_run_id]              INT            NOT NULL,
    [source_file_name]             NVARCHAR (500) NOT NULL,
    [brz_loaded_ts]                DATETIME2 (7)  DEFAULT (getutcdate()) NOT NULL
);


GO

