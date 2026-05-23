CREATE TABLE [gold].[dim_client] (
    [client_sk]          INT            NOT NULL,
    [client_nk]          NVARCHAR (200) NOT NULL,
    [client_name]        NVARCHAR (200) NOT NULL,
    [business_line_code] NVARCHAR (10)  NOT NULL,
    [record_hash]        NVARCHAR (64)  NOT NULL,
    [created_ts]         DATETIME2 (7)  DEFAULT (getutcdate()) NOT NULL,
    [created_by]         NVARCHAR (100) DEFAULT ('system') NOT NULL,
    [updated_ts]         DATETIME2 (7)  DEFAULT (getutcdate()) NOT NULL,
    [updated_by]         NVARCHAR (100) DEFAULT ('system') NOT NULL,
    CONSTRAINT [pk_gold_dim_client] PRIMARY KEY CLUSTERED ([client_sk] ASC),
    CONSTRAINT [uq_gold_dim_client_nk] UNIQUE NONCLUSTERED ([client_nk] ASC)
);


GO

