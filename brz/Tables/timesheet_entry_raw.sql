CREATE TABLE [brz].[timesheet_entry_raw] (
    [brz_id]                     INT            IDENTITY (1, 1) NOT NULL,
    [timesheet_nk]               NVARCHAR (100) NOT NULL,
    [user_id]                    NVARCHAR (255) NULL,
    [user_name]                  NVARCHAR (255) NULL,
    [user_altair_code]           NVARCHAR (50)  NULL,
    [project_id]                 NVARCHAR (255) NULL,
    [project_sysid]              NVARCHAR (50)  NULL,
    [project_name]               NVARCHAR (500) NULL,
    [work_item_id]               NVARCHAR (255) NULL,
    [work_item_name]             NVARCHAR (500) NULL,
    [hours_qty]                  NVARCHAR (50)  NULL,
    [burnt_fee_amt]              NVARCHAR (50)  NULL,
    [burnt_fee_currency_code]    NVARCHAR (10)  NULL,
    [billing_rate_amt]           NVARCHAR (50)  NULL,
    [billing_rate_currency_code] NVARCHAR (10)  NULL,
    [reported_date]              NVARCHAR (50)  NULL,
    [last_updated_on]            NVARCHAR (50)  NULL,
    [created_on]                 NVARCHAR (50)  NULL,
    [record_hash]                NVARCHAR (64)  NOT NULL,
    [pipeline_run_id]            INT            NOT NULL,
    [source_file_name]           NVARCHAR (500) NOT NULL,
    [brz_loaded_ts]              DATETIME2 (7)  CONSTRAINT [df_brz_timesheet_loaded_ts] DEFAULT (sysdatetime()) NOT NULL,
    CONSTRAINT [pk_brz_timesheet_entry_raw] PRIMARY KEY CLUSTERED ([brz_id] ASC)
);


GO

