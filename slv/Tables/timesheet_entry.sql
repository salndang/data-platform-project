CREATE TABLE [slv].[timesheet_entry] (
    [timesheet_entry_sk]         INT             IDENTITY (1, 1) NOT NULL,
    [timesheet_entry_nk]         NVARCHAR (100)  NOT NULL,
    [user_id]                    NVARCHAR (255)  NULL,
    [user_name]                  NVARCHAR (255)  NULL,
    [user_altair_code]           NVARCHAR (50)   NULL,
    [project_id]                 NVARCHAR (255)  NULL,
    [project_sysid]              NVARCHAR (50)   NULL,
    [project_name]               NVARCHAR (500)  NULL,
    [work_item_id]               NVARCHAR (255)  NULL,
    [work_item_name]             NVARCHAR (500)  NULL,
    [hours_qty]                  DECIMAL (10, 2) NULL,
    [burnt_fee_amt]              DECIMAL (18, 2) NULL,
    [burnt_fee_currency_code]    NVARCHAR (10)   NULL,
    [billing_rate_amt]           DECIMAL (18, 2) NULL,
    [billing_rate_currency_code] NVARCHAR (10)   NULL,
    [reported_dt]                DATE            NULL,
    [record_hash]                NVARCHAR (64)   NOT NULL,
    [created_ts]                 DATETIME2 (7)   CONSTRAINT [df_slv_timesheet_created_ts] DEFAULT (sysdatetime()) NOT NULL,
    [created_by]                 NVARCHAR (100)  NOT NULL,
    [updated_ts]                 DATETIME2 (7)   CONSTRAINT [df_slv_timesheet_updated_ts] DEFAULT (sysdatetime()) NOT NULL,
    [updated_by]                 NVARCHAR (100)  NOT NULL,
    [timesheet_created_on]       DATETIME2 (7)   NULL,
    CONSTRAINT [pk_slv_timesheet_entry] PRIMARY KEY CLUSTERED ([timesheet_entry_sk] ASC),
    CONSTRAINT [uq_slv_timesheet_entry_nk] UNIQUE NONCLUSTERED ([timesheet_entry_nk] ASC)
);


GO

