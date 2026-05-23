CREATE TABLE [slv].[sold_time] (
    [sold_time_sk]               INT             IDENTITY (1, 1) NOT NULL,
    [sold_time_nk]               NVARCHAR (100)  NOT NULL,
    [task_id]                    NVARCHAR (255)  NULL,
    [task_sysid]                 NVARCHAR (50)   NULL,
    [task_name]                  NVARCHAR (500)  NULL,
    [project_id]                 NVARCHAR (255)  NULL,
    [project_sysid]              NVARCHAR (50)   NULL,
    [project_name]               NVARCHAR (500)  NULL,
    [resource_user_id]           NVARCHAR (255)  NULL,
    [resource_display_name]      NVARCHAR (255)  NULL,
    [department_id]              NVARCHAR (255)  NULL,
    [department_name]            NVARCHAR (255)  NULL,
    [business_line_code]         NVARCHAR (10)   NULL,
    [sub_department_name]        NVARCHAR (100)  NULL,
    [sold_job_title]             NVARCHAR (255)  NULL,
    [sold_revenue_amt]           DECIMAL (18, 2) NULL,
    [sold_revenue_currency_code] NVARCHAR (10)   NULL,
    [sold_hours_qty]             DECIMAL (10, 2) NULL,
    [burnt_fee_amt]              DECIMAL (18, 2) NULL,
    [burnt_fee_currency_code]    NVARCHAR (10)   NULL,
    [record_hash]                NVARCHAR (64)   NOT NULL,
    [created_ts]                 DATETIME2 (7)   CONSTRAINT [df_slv_sold_time_created_ts] DEFAULT (sysdatetime()) NOT NULL,
    [created_by]                 NVARCHAR (100)  NOT NULL,
    [updated_ts]                 DATETIME2 (7)   CONSTRAINT [df_slv_sold_time_updated_ts] DEFAULT (sysdatetime()) NOT NULL,
    [updated_by]                 NVARCHAR (100)  NOT NULL,
    CONSTRAINT [pk_slv_sold_time] PRIMARY KEY CLUSTERED ([sold_time_sk] ASC),
    CONSTRAINT [uq_slv_sold_time_nk] UNIQUE NONCLUSTERED ([sold_time_nk] ASC)
);


GO

