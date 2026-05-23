CREATE TABLE [ctl].[watermark] (
    [watermark_id]         INT            IDENTITY (1, 1) NOT NULL,
    [source_entity_id]     INT            NOT NULL,
    [last_extracted_ts]    DATETIME2 (7)  NULL,
    [last_pipeline_run_id] INT            NULL,
    [created_ts]           DATETIME2 (7)  DEFAULT (sysutcdatetime()) NOT NULL,
    [created_by]           NVARCHAR (100) DEFAULT (suser_sname()) NOT NULL,
    [updated_ts]           DATETIME2 (7)  DEFAULT (sysutcdatetime()) NOT NULL,
    [updated_by]           NVARCHAR (100) DEFAULT (suser_sname()) NOT NULL,
    CONSTRAINT [pk_ctl_watermark] PRIMARY KEY CLUSTERED ([watermark_id] ASC),
    CONSTRAINT [fk_ctl_watermark_entity] FOREIGN KEY ([source_entity_id]) REFERENCES [ctl].[source_entity] ([source_entity_id])
);


GO

CREATE UNIQUE NONCLUSTERED INDEX [uix_ctl_watermark_entity]
    ON [ctl].[watermark]([source_entity_id] ASC);


GO

