CREATE TABLE [audit].[reconciliation_log] (
    [reconciliation_log_id] INT             IDENTITY (1, 1) NOT NULL,
    [pipeline_run_id]       INT             NOT NULL,
    [check_name]            NVARCHAR (200)  NOT NULL,
    [source_value]          DECIMAL (18, 4) NULL,
    [target_value]          DECIMAL (18, 4) NULL,
    [difference_value]      DECIMAL (18, 4) NULL,
    [passed_flag]           TINYINT         DEFAULT ((1)) NOT NULL,
    [notes]                 NVARCHAR (1000) NULL,
    [logged_ts]             DATETIME2 (7)   DEFAULT (sysutcdatetime()) NOT NULL,
    CONSTRAINT [pk_audit_reconciliation_log] PRIMARY KEY CLUSTERED ([reconciliation_log_id] ASC),
    CONSTRAINT [fk_audit_recon_run] FOREIGN KEY ([pipeline_run_id]) REFERENCES [ctl].[pipeline_run] ([pipeline_run_id])
);


GO

CREATE NONCLUSTERED INDEX [ix_audit_recon_run]
    ON [audit].[reconciliation_log]([pipeline_run_id] ASC);


GO

