CREATE TABLE [slv].[client] (
    [client_sk]          INT            IDENTITY (1, 1) NOT NULL,
    [client_nk]          NVARCHAR (255) NOT NULL,
    [client_name]        NVARCHAR (255) NOT NULL,
    [business_line_code] NVARCHAR (10)  NOT NULL,
    [record_hash]        NVARCHAR (64)  NOT NULL,
    [created_ts]         DATETIME2 (7)  CONSTRAINT [df_slv_client_created_ts] DEFAULT (sysdatetime()) NOT NULL,
    [created_by]         NVARCHAR (100) NOT NULL,
    [updated_ts]         DATETIME2 (7)  CONSTRAINT [df_slv_client_updated_ts] DEFAULT (sysdatetime()) NOT NULL,
    [updated_by]         NVARCHAR (100) NOT NULL,
    CONSTRAINT [pk_slv_client] PRIMARY KEY CLUSTERED ([client_sk] ASC),
    CONSTRAINT [chk_slv_client_business_line] CHECK ([business_line_code]='HLTH' OR [business_line_code]='CORE'),
    CONSTRAINT [uq_slv_client_nk] UNIQUE NONCLUSTERED ([client_nk] ASC)
);


GO

