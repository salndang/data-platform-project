CREATE TABLE [gold].[fact_sold_time] (
    [fact_sold_time_sk]          INT             IDENTITY (1, 1) NOT NULL,
    [sold_time_nk]               NVARCHAR (100)  NOT NULL,
    [project_sk]                 INT             NULL,
    [user_sk]                    INT             NULL,
    [task_sysid]                 NVARCHAR (50)   NULL,
    [task_name]                  NVARCHAR (500)  NULL,
    [department_name]            NVARCHAR (255)  NULL,
    [business_line_code]         NVARCHAR (10)   NULL,
    [sub_department_name]        NVARCHAR (100)  NULL,
    [sold_job_title]             NVARCHAR (255)  NULL,
    [resource_display_name]      NVARCHAR (255)  NULL,
    [sold_revenue_amt]           DECIMAL (18, 2) NULL,
    [sold_revenue_currency_code] NVARCHAR (10)   NULL,
    [sold_hours_qty]             DECIMAL (10, 2) NULL,
    [burnt_fee_amt]              DECIMAL (18, 2) NULL,
    [burnt_fee_currency_code]    NVARCHAR (10)   NULL,
    [record_hash]                NVARCHAR (64)   NOT NULL,
    [created_ts]                 DATETIME2 (7)   CONSTRAINT [df_gold_fact_sold_created_ts] DEFAULT (sysdatetime()) NOT NULL,
    [created_by]                 NVARCHAR (100)  NOT NULL,
    [updated_ts]                 DATETIME2 (7)   CONSTRAINT [df_gold_fact_sold_updated_ts] DEFAULT (sysdatetime()) NOT NULL,
    [updated_by]                 NVARCHAR (100)  NOT NULL,
    [department_sk]              INT             NULL,
    [client_sk]                  INT             NULL,
    CONSTRAINT [pk_gold_fact_sold_time] PRIMARY KEY CLUSTERED ([fact_sold_time_sk] ASC),
    CONSTRAINT [fk_fact_sold_client] FOREIGN KEY ([client_sk]) REFERENCES [gold].[dim_client] ([client_sk]),
    CONSTRAINT [fk_fact_sold_department] FOREIGN KEY ([department_sk]) REFERENCES [gold].[dim_department] ([department_sk]),
    CONSTRAINT [fk_fact_sold_project] FOREIGN KEY ([project_sk]) REFERENCES [gold].[dim_project] ([project_sk]),
    CONSTRAINT [fk_fact_sold_user] FOREIGN KEY ([user_sk]) REFERENCES [gold].[dim_user] ([user_sk]),
    CONSTRAINT [uq_gold_fact_sold_time_nk] UNIQUE NONCLUSTERED ([sold_time_nk] ASC)
);


GO


CREATE NONCLUSTERED INDEX [ix_fact_sold_dept]
    ON [gold].[fact_sold_time]([department_sk] ASC)
    INCLUDE([project_sk], [sold_hours_qty], [sold_revenue_amt]);
GO


CREATE NONCLUSTERED INDEX [ix_fact_sold_project]
    ON [gold].[fact_sold_time]([project_sk] ASC)
    INCLUDE([sold_hours_qty], [sold_revenue_amt], [burnt_fee_amt], [department_sk], [user_sk]);
GO


