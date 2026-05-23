CREATE TABLE [gold].[mart_sold] (
    [mart_sold_sk]           INT             IDENTITY (1, 1) NOT NULL,
    [project_sk]             INT             NOT NULL,
    [department_sk]          INT             NOT NULL,
    [year_month_sk]          INT             NOT NULL,
    [year_number]            INT             NOT NULL,
    [month_number]           INT             NOT NULL,
    [month_name]             NVARCHAR (20)   NOT NULL,
    [uk_financial_month]     INT             NOT NULL,
    [sold_hours_qty]         DECIMAL (12, 2) NULL,
    [sold_revenue_amt]       DECIMAL (18, 2) NULL,
    [month_working_days_qty] INT             NULL,
    [sold_fte]               DECIMAL (8, 4)  NULL,
    [is_future_month_flag]   BIT             NOT NULL,
    [mart_built_ts]          DATETIME2 (7)   NOT NULL
);
GO

ALTER TABLE [gold].[mart_sold]
    ADD CONSTRAINT [pk_gold_mart_sold] PRIMARY KEY CLUSTERED ([mart_sold_sk] ASC);
GO

ALTER TABLE [gold].[mart_sold]
    ADD CONSTRAINT [fk_mart_sold_department] FOREIGN KEY ([department_sk]) REFERENCES [gold].[dim_department] ([department_sk]);
GO

ALTER TABLE [gold].[mart_sold]
    ADD CONSTRAINT [fk_mart_sold_date_month] FOREIGN KEY ([year_month_sk]) REFERENCES [gold].[dim_date_month] ([year_month_sk]);
GO

ALTER TABLE [gold].[mart_sold]
    ADD CONSTRAINT [fk_mart_sold_project] FOREIGN KEY ([project_sk]) REFERENCES [gold].[dim_project] ([project_sk]);
GO

ALTER TABLE [gold].[mart_sold]
    ADD CONSTRAINT [df_mart_sold_future_flag] DEFAULT ((0)) FOR [is_future_month_flag];
GO

ALTER TABLE [gold].[mart_sold]
    ADD CONSTRAINT [df_mart_sold_built_ts] DEFAULT (getutcdate()) FOR [mart_built_ts];
GO

ALTER TABLE [gold].[mart_sold]
    ADD CONSTRAINT [uq_gold_mart_sold] UNIQUE NONCLUSTERED ([project_sk] ASC, [department_sk] ASC, [year_month_sk] ASC);
GO

