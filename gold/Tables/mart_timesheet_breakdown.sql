CREATE TABLE [gold].[mart_timesheet_breakdown] (
    [mart_timesheet_breakdown_sk] INT             IDENTITY (1, 1) NOT NULL,
    [project_sk]                  INT             NOT NULL,
    [department_sk]               INT             NOT NULL,
    [user_sk]                     INT             NOT NULL,
    [year_month_sk]               INT             NOT NULL,
    [time_category]               NVARCHAR (50)   NOT NULL,
    [year_number]                 INT             NOT NULL,
    [month_number]                INT             NOT NULL,
    [month_name]                  NVARCHAR (20)   NOT NULL,
    [uk_financial_month]          INT             NOT NULL,
    [hours_qty]                   DECIMAL (12, 2) NULL,
    [burnt_fee_amt]               DECIMAL (18, 2) NULL,
    [timesheet_entries_qty]       INT             NULL,
    [month_working_days_qty]      INT             NULL,
    [pct_of_user_month_hours]     DECIMAL (8, 2)  NULL,
    [mart_built_ts]               DATETIME2 (7)   NOT NULL
);
GO

ALTER TABLE [gold].[mart_timesheet_breakdown]
    ADD CONSTRAINT [fk_mart_ts_breakdown_project] FOREIGN KEY ([project_sk]) REFERENCES [gold].[dim_project] ([project_sk]);
GO

ALTER TABLE [gold].[mart_timesheet_breakdown]
    ADD CONSTRAINT [fk_mart_ts_breakdown_department] FOREIGN KEY ([department_sk]) REFERENCES [gold].[dim_department] ([department_sk]);
GO

ALTER TABLE [gold].[mart_timesheet_breakdown]
    ADD CONSTRAINT [fk_mart_ts_breakdown_date_month] FOREIGN KEY ([year_month_sk]) REFERENCES [gold].[dim_date_month] ([year_month_sk]);
GO

ALTER TABLE [gold].[mart_timesheet_breakdown]
    ADD CONSTRAINT [df_mart_ts_breakdown_built_ts] DEFAULT (getutcdate()) FOR [mart_built_ts];
GO

ALTER TABLE [gold].[mart_timesheet_breakdown]
    ADD CONSTRAINT [uq_gold_mart_timesheet_breakdown] UNIQUE NONCLUSTERED ([project_sk] ASC, [department_sk] ASC, [user_sk] ASC, [year_month_sk] ASC, [time_category] ASC);
GO

ALTER TABLE [gold].[mart_timesheet_breakdown]
    ADD CONSTRAINT [pk_gold_mart_timesheet_breakdown] PRIMARY KEY CLUSTERED ([mart_timesheet_breakdown_sk] ASC);
GO

