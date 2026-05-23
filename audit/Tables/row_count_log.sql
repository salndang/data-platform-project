CREATE TABLE [audit].[row_count_log] (
    [row_count_log_id] INT            IDENTITY (1, 1) NOT NULL,
    [pipeline_run_id]  INT            NOT NULL,
    [schema_name]      NVARCHAR (50)  NOT NULL,
    [table_name]       NVARCHAR (100) NOT NULL,
    [load_stage]       NVARCHAR (50)  NOT NULL,
    [row_count]        INT            NOT NULL,
    [logged_ts]        DATETIME2 (7)  DEFAULT (sysutcdatetime()) NOT NULL,
    CONSTRAINT [pk_audit_row_count_log] PRIMARY KEY CLUSTERED ([row_count_log_id] ASC),
    CONSTRAINT [fk_audit_row_count_log_run] FOREIGN KEY ([pipeline_run_id]) REFERENCES [ctl].[pipeline_run] ([pipeline_run_id])
);


GO

CREATE NONCLUSTERED INDEX [ix_audit_row_count_log_run]
    ON [audit].[row_count_log]([pipeline_run_id] ASC);


GO

