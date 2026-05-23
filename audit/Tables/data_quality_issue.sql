CREATE TABLE [audit].[data_quality_issue] (
    [data_quality_issue_id] INT             IDENTITY (1, 1) NOT NULL,
    [pipeline_run_id]       INT             NOT NULL,
    [schema_name]           NVARCHAR (50)   NOT NULL,
    [table_name]            NVARCHAR (100)  NOT NULL,
    [check_name]            NVARCHAR (200)  NOT NULL,
    [check_description]     NVARCHAR (1000) NULL,
    [failed_record_key]     NVARCHAR (500)  NULL,
    [failed_row_count]      INT             DEFAULT ((1)) NOT NULL,
    [severity]              NVARCHAR (20)   DEFAULT ('Error') NOT NULL,
    [logged_ts]             DATETIME2 (7)   DEFAULT (sysutcdatetime()) NOT NULL,
    CONSTRAINT [pk_audit_data_quality_issue] PRIMARY KEY CLUSTERED ([data_quality_issue_id] ASC),
    CONSTRAINT [fk_audit_dqi_run] FOREIGN KEY ([pipeline_run_id]) REFERENCES [ctl].[pipeline_run] ([pipeline_run_id])
);


GO

CREATE NONCLUSTERED INDEX [ix_audit_dqi_run]
    ON [audit].[data_quality_issue]([pipeline_run_id] ASC);


GO

CREATE NONCLUSTERED INDEX [ix_audit_dqi_check_name]
    ON [audit].[data_quality_issue]([check_name] ASC);


GO

