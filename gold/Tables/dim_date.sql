CREATE TABLE [gold].[dim_date] (
    [date_sk]               INT           NOT NULL,
    [date_dt]               DATE          NOT NULL,
    [year_number]           INT           NOT NULL,
    [quarter_number]        INT           NOT NULL,
    [month_number]          INT           NOT NULL,
    [month_name]            NVARCHAR (20) NOT NULL,
    [month_short_name]      NVARCHAR (10) NOT NULL,
    [week_number]           INT           NOT NULL,
    [day_of_month]          INT           NOT NULL,
    [day_of_week]           INT           NOT NULL,
    [day_name]              NVARCHAR (20) NOT NULL,
    [day_short_name]        NVARCHAR (10) NOT NULL,
    [is_weekday_flag]       TINYINT       NOT NULL,
    [uk_financial_year]     INT           NOT NULL,
    [uk_financial_quarter]  INT           NOT NULL,
    [uk_financial_month]    INT           NOT NULL,
    [is_first_day_of_month] TINYINT       NOT NULL,
    [is_last_day_of_month]  TINYINT       NOT NULL,
    [is_first_day_of_year]  TINYINT       NOT NULL,
    [is_last_day_of_year]   TINYINT       NOT NULL,
    [is_working_day_flag]   TINYINT       DEFAULT ((0)) NOT NULL,
    [year_month_label]      NVARCHAR (7)  NULL,
    CONSTRAINT [pk_gold_dim_date] PRIMARY KEY CLUSTERED ([date_sk] ASC),
    CONSTRAINT [uq_gold_dim_date_dt] UNIQUE NONCLUSTERED ([date_dt] ASC)
);


GO

