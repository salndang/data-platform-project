CREATE TABLE [ctl].[reconciliation_entity_config] (
    [entity_name]               NVARCHAR (100) NOT NULL,
    [function_name]             NVARCHAR (200) NOT NULL,
    [staging_table]             NVARCHAR (200) NOT NULL,
    [bronze_proc]               NVARCHAR (200) NOT NULL,
    [silver_proc]               NVARCHAR (200) NOT NULL,
    [gold_proc]                 NVARCHAR (200) NULL,
    [is_enabled]                BIT            DEFAULT ((1)) NOT NULL,
    [run_gold_after_all_chunks] BIT            DEFAULT ((1)) NOT NULL,
    [created_ts]                DATETIME2 (7)  DEFAULT (getutcdate()) NOT NULL,
    [created_by]                NVARCHAR (100) DEFAULT ('system') NOT NULL,
    [updated_ts]                DATETIME2 (7)  DEFAULT (getutcdate()) NOT NULL,
    [updated_by]                NVARCHAR (100) DEFAULT ('system') NOT NULL,
    [staging_schema]            NVARCHAR (50)  NULL,
    [staging_table_name]        NVARCHAR (150) NULL,
    CONSTRAINT [pk_reconciliation_entity_config] PRIMARY KEY CLUSTERED ([entity_name] ASC)
);


GO

