CREATE TABLE [ctl].[client_mapping] (
    [client_mapping_id]    INT            IDENTITY (1, 1) NOT NULL,
    [planview_client_name] NVARCHAR (255) NOT NULL,
    [client_name]          NVARCHAR (255) NOT NULL,
    [business_line_code]   NVARCHAR (10)  NOT NULL,
    [is_active_flag]       TINYINT        CONSTRAINT [df_client_mapping_is_active] DEFAULT ((1)) NOT NULL,
    [created_ts]           DATETIME2 (7)  CONSTRAINT [df_client_mapping_created_ts] DEFAULT (sysdatetime()) NOT NULL,
    [created_by]           NVARCHAR (100) CONSTRAINT [df_client_mapping_created_by] DEFAULT (suser_sname()) NOT NULL,
    [updated_ts]           DATETIME2 (7)  CONSTRAINT [df_client_mapping_updated_ts] DEFAULT (sysdatetime()) NOT NULL,
    [updated_by]           NVARCHAR (100) CONSTRAINT [df_client_mapping_updated_by] DEFAULT (suser_sname()) NOT NULL,
    CONSTRAINT [pk_client_mapping] PRIMARY KEY CLUSTERED ([client_mapping_id] ASC),
    CONSTRAINT [chk_client_mapping_business_line] CHECK ([business_line_code]='HLTH' OR [business_line_code]='CORE'),
    CONSTRAINT [uq_client_mapping_planview_name] UNIQUE NONCLUSTERED ([planview_client_name] ASC)
);


GO

