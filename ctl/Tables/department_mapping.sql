CREATE TABLE [ctl].[department_mapping] (
    [department_mapping_id]    INT            IDENTITY (1, 1) NOT NULL,
    [planview_department_name] NVARCHAR (100) NOT NULL,
    [business_line_code]       NVARCHAR (10)  NOT NULL,
    [sub_department_name]      NVARCHAR (100) NOT NULL,
    [is_active_flag]           TINYINT        CONSTRAINT [df_dept_mapping_is_active] DEFAULT ((1)) NOT NULL,
    [created_ts]               DATETIME2 (7)  CONSTRAINT [df_dept_mapping_created_ts] DEFAULT (sysdatetime()) NOT NULL,
    [created_by]               NVARCHAR (100) CONSTRAINT [df_dept_mapping_created_by] DEFAULT (suser_sname()) NOT NULL,
    [updated_ts]               DATETIME2 (7)  CONSTRAINT [df_dept_mapping_updated_ts] DEFAULT (sysdatetime()) NOT NULL,
    [updated_by]               NVARCHAR (100) CONSTRAINT [df_dept_mapping_updated_by] DEFAULT (suser_sname()) NOT NULL,
    [planview_discipline_role] NVARCHAR (150) NULL,
    CONSTRAINT [pk_dept_mapping] PRIMARY KEY CLUSTERED ([department_mapping_id] ASC),
    CONSTRAINT [chk_dept_mapping_business_line] CHECK ([business_line_code]='STUDIO' OR [business_line_code]='LEAD' OR [business_line_code]='BSS' OR [business_line_code]='SHARED' OR [business_line_code]='HLTH' OR [business_line_code]='CORE'),
    CONSTRAINT [uq_dept_mapping_dept_role] UNIQUE NONCLUSTERED ([planview_department_name] ASC, [planview_discipline_role] ASC)
);


GO

