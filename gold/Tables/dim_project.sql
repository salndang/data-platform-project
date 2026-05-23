CREATE TABLE [gold].[dim_project] (
    [project_sk]                   INT            IDENTITY (1, 1) NOT NULL,
    [project_nk]                   NVARCHAR (100) NOT NULL,
    [project_name]                 NVARCHAR (500) NULL,
    [created_by_id]                NVARCHAR (255) NULL,
    [created_by_display_name]      NVARCHAR (255) NULL,
    [created_by_altair_code]       NVARCHAR (100) NULL,
    [project_manager_id]           NVARCHAR (255) NULL,
    [project_manager_display_name] NVARCHAR (255) NULL,
    [project_manager_altair_code]  NVARCHAR (100) NULL,
    [parent_project_nk]            NVARCHAR (100) NULL,
    [parent_project_name]          NVARCHAR (500) NULL,
    [primary_customer_name]        NVARCHAR (500) NULL,
    [project_status_code]          NVARCHAR (100) NULL,
    [project_type_code]            NVARCHAR (100) NULL,
    [start_dt]                     DATE           NULL,
    [due_dt]                       DATE           NULL,
    [billable_flag]                BIT            NULL,
    [active_flag]                  BIT            NULL,
    [is_current_flag]              BIT            DEFAULT ((1)) NOT NULL,
    [created_ts]                   DATETIME2 (7)  DEFAULT (getutcdate()) NOT NULL,
    [created_by]                   NVARCHAR (255) DEFAULT (suser_sname()) NOT NULL,
    [updated_ts]                   DATETIME2 (7)  DEFAULT (getutcdate()) NOT NULL,
    [updated_by]                   NVARCHAR (255) DEFAULT (suser_sname()) NOT NULL,
    [record_hash]                  NVARCHAR (64)  NULL,
    [client_sk]                    INT            NULL,
    [project_manager_user_sk]      INT            NULL,
    [parent_project_sk]            INT            NULL,
    CONSTRAINT [pk_gold_dim_project] PRIMARY KEY CLUSTERED ([project_sk] ASC),
    CONSTRAINT [fk_dim_project_client] FOREIGN KEY ([client_sk]) REFERENCES [gold].[dim_client] ([client_sk]),
    CONSTRAINT [fk_dim_project_manager] FOREIGN KEY ([project_manager_user_sk]) REFERENCES [gold].[dim_user] ([user_sk]),
    CONSTRAINT [fk_dim_project_parent] FOREIGN KEY ([parent_project_sk]) REFERENCES [gold].[dim_project] ([project_sk]),
    CONSTRAINT [uq_gold_dim_project_nk] UNIQUE NONCLUSTERED ([project_nk] ASC)
);


GO



CREATE NONCLUSTERED INDEX [ix_dim_project_client]
    ON [gold].[dim_project]([client_sk] ASC, [is_current_flag] ASC);
GO

