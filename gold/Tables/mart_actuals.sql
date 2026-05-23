CREATE TABLE [gold].[mart_actuals] (
    [mart_actuals_sk]         INT             IDENTITY (1, 1) NOT NULL,
    [project_sk]              INT             NOT NULL,
    [department_sk]           INT             NOT NULL,
    [year_month_sk]           INT             NOT NULL,
    [year_number]             INT             NOT NULL,
    [month_number]            INT             NOT NULL,
    [month_name]              NVARCHAR (20)   NOT NULL,
    [uk_financial_month]      INT             NOT NULL,
    [timesheet_hours_qty]     DECIMAL (12, 2) NULL,
    [timesheet_burnt_fee_amt] DECIMAL (18, 2) NULL,
    [timesheet_entries_qty]   INT             NULL,
    [active_user_count]       INT             NULL,
    [month_working_days_qty]  INT             NULL,
    [actual_fte]              DECIMAL (8, 4)  NULL,
    [is_future_month_flag]    BIT             NOT NULL,
    [mart_built_ts]           DATETIME2 (7)   NOT NULL
);
GO

ALTER TABLE [gold].[mart_actuals]
    ADD CONSTRAINT [df_mart_actuals_future_flag] DEFAULT ((0)) FOR [is_future_month_flag];
GO

ALTER TABLE [gold].[mart_actuals]
    ADD CONSTRAINT [df_mart_actuals_built_ts] DEFAULT (getutcdate()) FOR [mart_built_ts];
GO

ALTER TABLE [gold].[mart_actuals]
    ADD CONSTRAINT [uq_gold_mart_actuals] UNIQUE NONCLUSTERED ([project_sk] ASC, [department_sk] ASC, [year_month_sk] ASC);
GO

ALTER TABLE [gold].[mart_actuals]
    ADD CONSTRAINT [pk_gold_mart_actuals] PRIMARY KEY CLUSTERED ([mart_actuals_sk] ASC);
GO

ALTER TABLE [gold].[mart_actuals]
    ADD CONSTRAINT [fk_mart_actuals_project] FOREIGN KEY ([project_sk]) REFERENCES [gold].[dim_project] ([project_sk]);
GO

ALTER TABLE [gold].[mart_actuals]
    ADD CONSTRAINT [fk_mart_actuals_department] FOREIGN KEY ([department_sk]) REFERENCES [gold].[dim_department] ([department_sk]);
GO

ALTER TABLE [gold].[mart_actuals]
    ADD CONSTRAINT [fk_mart_actuals_date_month] FOREIGN KEY ([year_month_sk]) REFERENCES [gold].[dim_date_month] ([year_month_sk]);
GO

