CREATE TABLE [ctl].[reconciliation_run] (
    [reconciliation_run_id] INT            IDENTITY (1, 1) NOT NULL,
    [source_entity]         NVARCHAR (100) NOT NULL,
    [start_watermark]       DATETIME2 (7)  NOT NULL,
    [end_watermark]         DATETIME2 (7)  NOT NULL,
    [chunk_size_days]       INT            NOT NULL,
    [force_reload]          BIT            DEFAULT ((0)) NOT NULL,
    [reconcile_reason]      NVARCHAR (500) NULL,
    [status]                NVARCHAR (20)  DEFAULT ('RUNNING') NOT NULL,
    [chunks_completed]      INT            DEFAULT ((0)) NOT NULL,
    [total_rows_loaded]     INT            DEFAULT ((0)) NOT NULL,
    [started_ts]            DATETIME2 (7)  DEFAULT (getutcdate()) NOT NULL,
    [completed_ts]          DATETIME2 (7)  NULL,
    [created_by]            NVARCHAR (100) DEFAULT ('adf') NOT NULL,
    [updated_ts]            DATETIME2 (7)  NULL,
    [pipeline_run_id]       INT            NULL,
    CONSTRAINT [pk_reconciliation_run] PRIMARY KEY CLUSTERED ([reconciliation_run_id] ASC)
);


GO

