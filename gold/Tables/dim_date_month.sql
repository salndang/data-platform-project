CREATE TABLE [gold].[dim_date_month] (
    [year_month_sk]        INT           NOT NULL,
    [year_number]          INT           NOT NULL,
    [month_number]         INT           NOT NULL,
    [month_name]           NVARCHAR (20) NOT NULL,
    [month_short_name]     NVARCHAR (10) NOT NULL,
    [quarter_number]       INT           NOT NULL,
    [uk_financial_year]    INT           NOT NULL,
    [uk_financial_quarter] INT           NOT NULL,
    [uk_financial_month]   INT           NOT NULL,
    [year_month_label]     NVARCHAR (7)  NOT NULL,
    [working_days_qty]     INT           NOT NULL
);
GO

ALTER TABLE [gold].[dim_date_month]
    ADD CONSTRAINT [pk_gold_dim_date_month] PRIMARY KEY CLUSTERED ([year_month_sk] ASC);
GO

