CREATE TABLE [slv].[user] (
    [user_sk]                    INT            IDENTITY (1, 1) NOT NULL,
    [user_nk]                    NVARCHAR (255) NOT NULL,
    [display_name]               NVARCHAR (255) NULL,
    [first_name]                 NVARCHAR (100) NULL,
    [last_name]                  NVARCHAR (100) NULL,
    [email]                      NVARCHAR (255) NULL,
    [user_name]                  NVARCHAR (255) NULL,
    [altair_code]                NVARCHAR (100) NULL,
    [position]                   NVARCHAR (255) NULL,
    [job_title_name]             NVARCHAR (255) NULL,
    [region_name]                NVARCHAR (100) NULL,
    [department_name]            NVARCHAR (255) NULL,
    [department_id]              NVARCHAR (255) NULL,
    [discipline_role]            NVARCHAR (255) NULL,
    [direct_manager_id]          NVARCHAR (255) NULL,
    [direct_manager_name]        NVARCHAR (255) NULL,
    [direct_manager_altair_code] NVARCHAR (100) NULL,
    [contract_status]            NVARCHAR (100) NULL,
    [is_active_flag]             BIT            NULL,
    [seniority_dt]               DATE           NULL,
    [actual_leaving_dt]          DATE           NULL,
    [effective_start_ts]         DATETIME2 (7)  NOT NULL,
    [effective_end_ts]           DATETIME2 (7)  NOT NULL,
    [is_current_flag]            BIT            DEFAULT ((1)) NOT NULL,
    [record_hash]                NVARCHAR (64)  NOT NULL,
    [created_ts]                 DATETIME2 (7)  DEFAULT (getutcdate()) NOT NULL,
    [created_by]                 NVARCHAR (255) DEFAULT (suser_sname()) NOT NULL,
    [updated_ts]                 DATETIME2 (7)  DEFAULT (getutcdate()) NOT NULL,
    [updated_by]                 NVARCHAR (255) DEFAULT (suser_sname()) NOT NULL,
    [business_line_code]         NVARCHAR (10)  NULL,
    [sub_department_name]        NVARCHAR (100) NULL
);


GO

