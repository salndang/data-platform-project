CREATE TABLE [gold].[dim_department] (
    [department_sk]           INT            IDENTITY (1, 1) NOT NULL,
    [department_nk]           NVARCHAR (100) NOT NULL,
    [department_display_name] NVARCHAR (100) NOT NULL,
    [business_line_code]      NVARCHAR (10)  NOT NULL,
    [created_ts]              DATETIME2 (7)  CONSTRAINT [df_gold_dim_dept_created_ts] DEFAULT (sysdatetime()) NOT NULL,
    [created_by]              NVARCHAR (100) CONSTRAINT [df_gold_dim_dept_created_by] DEFAULT (suser_sname()) NOT NULL,
    [updated_ts]              DATETIME2 (7)  CONSTRAINT [df_gold_dim_dept_updated_ts] DEFAULT (sysdatetime()) NOT NULL,
    [updated_by]              NVARCHAR (100) CONSTRAINT [df_gold_dim_dept_updated_by] DEFAULT (suser_sname()) NOT NULL,
    [sub_department_name]     NVARCHAR (100) NULL,
    CONSTRAINT [pk_gold_dim_department] PRIMARY KEY CLUSTERED ([department_sk] ASC),
    CONSTRAINT [fk_dim_department_business_line] FOREIGN KEY ([business_line_code]) REFERENCES [gold].[dim_business_line] ([business_line_code]),
    CONSTRAINT [uq_gold_dim_department_nk] UNIQUE NONCLUSTERED ([department_nk] ASC)
);
GO


