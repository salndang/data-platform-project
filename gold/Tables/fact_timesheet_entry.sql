CREATE TABLE [gold].[fact_timesheet_entry] (
    [fact_timesheet_entry_sk]    INT             IDENTITY (1, 1) NOT NULL,
    [timesheet_entry_nk]         NVARCHAR (100)  NOT NULL,
    [user_sk]                    INT             NULL,
    [project_sk]                 INT             NULL,
    [work_item_id]               NVARCHAR (255)  NULL,
    [work_item_name]             NVARCHAR (500)  NULL,
    [reported_dt]                DATE            NULL,
    [hours_qty]                  DECIMAL (10, 2) NULL,
    [burnt_fee_amt]              DECIMAL (18, 2) NULL,
    [burnt_fee_currency_code]    NVARCHAR (10)   NULL,
    [billing_rate_amt]           DECIMAL (18, 2) NULL,
    [billing_rate_currency_code] NVARCHAR (10)   NULL,
    [record_hash]                NVARCHAR (64)   NOT NULL,
    [created_ts]                 DATETIME2 (7)   CONSTRAINT [df_gold_fact_ts_created_ts] DEFAULT (sysdatetime()) NOT NULL,
    [created_by]                 NVARCHAR (100)  NOT NULL,
    [updated_ts]                 DATETIME2 (7)   CONSTRAINT [df_gold_fact_ts_updated_ts] DEFAULT (sysdatetime()) NOT NULL,
    [updated_by]                 NVARCHAR (100)  NOT NULL,
    [timesheet_created_on]       DATETIME2 (7)   NULL,
    [department_sk]              INT             NULL,
    [date_sk]                    INT             NULL,
    CONSTRAINT [pk_gold_fact_timesheet_entry] PRIMARY KEY CLUSTERED ([fact_timesheet_entry_sk] ASC),
    CONSTRAINT [fk_fact_ts_date] FOREIGN KEY ([date_sk]) REFERENCES [gold].[dim_date] ([date_sk]),
    CONSTRAINT [fk_fact_ts_department] FOREIGN KEY ([department_sk]) REFERENCES [gold].[dim_department] ([department_sk]),
    CONSTRAINT [fk_fact_ts_project] FOREIGN KEY ([project_sk]) REFERENCES [gold].[dim_project] ([project_sk]),
    CONSTRAINT [fk_fact_ts_user] FOREIGN KEY ([user_sk]) REFERENCES [gold].[dim_user] ([user_sk]),
    CONSTRAINT [uq_gold_fact_timesheet_entry_nk] UNIQUE NONCLUSTERED ([timesheet_entry_nk] ASC)
);


GO


CREATE NONCLUSTERED INDEX [ix_fact_ts_project_date]
    ON [gold].[fact_timesheet_entry]([project_sk] ASC, [reported_dt] ASC)
    INCLUDE([hours_qty], [burnt_fee_amt], [user_sk]);
GO


CREATE NONCLUSTERED INDEX [ix_fact_ts_user_date]
    ON [gold].[fact_timesheet_entry]([user_sk] ASC, [reported_dt] ASC)
    INCLUDE([hours_qty], [burnt_fee_amt], [project_sk]);
GO

