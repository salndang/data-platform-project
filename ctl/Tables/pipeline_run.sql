CREATE TABLE [ctl].[pipeline_run] (
    [pipeline_run_id]  INT             IDENTITY (1, 1) NOT NULL,
    [source_entity_id] INT             NOT NULL,
    [adf_run_id]       NVARCHAR (200)  NULL,
    [run_start_ts]     DATETIME2 (7)   DEFAULT (sysutcdatetime()) NOT NULL,
    [run_end_ts]       DATETIME2 (7)   NULL,
    [status]           NVARCHAR (50)   DEFAULT ('Running') NOT NULL,
    [rows_extracted]   INT             NULL,
    [rows_landed]      INT             NULL,
    [blob_path]        NVARCHAR (1000) NULL,
    [error_message]    NVARCHAR (MAX)  NULL,
    [created_ts]       DATETIME2 (7)   DEFAULT (sysutcdatetime()) NOT NULL,
    [created_by]       NVARCHAR (100)  DEFAULT (suser_sname()) NOT NULL,
    CONSTRAINT [pk_ctl_pipeline_run] PRIMARY KEY CLUSTERED ([pipeline_run_id] ASC),
    CONSTRAINT [fk_ctl_pipeline_run_entity] FOREIGN KEY ([source_entity_id]) REFERENCES [ctl].[source_entity] ([source_entity_id])
);


GO

CREATE NONCLUSTERED INDEX [ix_ctl_pipeline_run_entity_start]
    ON [ctl].[pipeline_run]([source_entity_id] ASC, [run_start_ts] DESC);


GO

