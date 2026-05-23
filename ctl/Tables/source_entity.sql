CREATE TABLE [ctl].[source_entity] (
    [source_entity_id]   INT            IDENTITY (1, 1) NOT NULL,
    [entity_name]        NVARCHAR (100) NOT NULL,
    [api_endpoint]       NVARCHAR (500) NOT NULL,
    [incremental_column] NVARCHAR (100) NOT NULL,
    [overlap_minutes]    INT            DEFAULT ((10)) NOT NULL,
    [is_active_flag]     TINYINT        DEFAULT ((1)) NOT NULL,
    [created_ts]         DATETIME2 (7)  DEFAULT (sysutcdatetime()) NOT NULL,
    [created_by]         NVARCHAR (100) DEFAULT (suser_sname()) NOT NULL,
    [updated_ts]         DATETIME2 (7)  DEFAULT (sysutcdatetime()) NOT NULL,
    [updated_by]         NVARCHAR (100) DEFAULT (suser_sname()) NOT NULL,
    CONSTRAINT [pk_ctl_source_entity] PRIMARY KEY CLUSTERED ([source_entity_id] ASC)
);


GO

CREATE UNIQUE NONCLUSTERED INDEX [uix_ctl_source_entity_name]
    ON [ctl].[source_entity]([entity_name] ASC);


GO

