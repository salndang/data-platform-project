CREATE TABLE [brz].[sold_time_raw] (
    [brz_id]                     INT            IDENTITY (1, 1) NOT NULL,
    [sold_time_nk]               NVARCHAR (100) NOT NULL,
    [task_id]                    NVARCHAR (255) NULL,
    [task_sysid]                 NVARCHAR (50)  NULL,
    [task_name]                  NVARCHAR (500) NULL,
    [project_id]                 NVARCHAR (255) NULL,
    [project_sysid]              NVARCHAR (50)  NULL,
    [project_name]               NVARCHAR (500) NULL,
    [resource_user_id]           NVARCHAR (255) NULL,
    [resource_display_name]      NVARCHAR (255) NULL,
    [resource_department_id]     NVARCHAR (255) NULL,
    [sold_job_title]             NVARCHAR (255) NULL,
    [sold_revenue_amt]           NVARCHAR (50)  NULL,
    [sold_revenue_currency_code] NVARCHAR (10)  NULL,
    [sold_hours_qty]             NVARCHAR (50)  NULL,
    [burnt_fee_amt]              NVARCHAR (50)  NULL,
    [burnt_fee_currency_code]    NVARCHAR (10)  NULL,
    [last_updated_on]            NVARCHAR (50)  NULL,
    [record_hash]                NVARCHAR (64)  NOT NULL,
    [pipeline_run_id]            INT            NOT NULL,
    [source_file_name]           NVARCHAR (500) NOT NULL,
    [brz_loaded_ts]              DATETIME2 (7)  CONSTRAINT [df_brz_sold_time_loaded_ts] DEFAULT (sysdatetime()) NOT NULL,
    CONSTRAINT [pk_brz_sold_time_raw] PRIMARY KEY CLUSTERED ([brz_id] ASC)
);


GO

