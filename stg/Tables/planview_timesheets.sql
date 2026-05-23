CREATE TABLE [stg].[planview_timesheets] (
    [stg_id]           INT            IDENTITY (1, 1) NOT NULL,
    [pipeline_run_id]  INT            NOT NULL,
    [source_file_name] NVARCHAR (500) NOT NULL,
    [raw_json]         NVARCHAR (MAX) NOT NULL,
    [stg_loaded_ts]    DATETIME2 (7)  CONSTRAINT [df_stg_timesheets_loaded_ts] DEFAULT (sysdatetime()) NOT NULL,
    CONSTRAINT [pk_stg_planview_timesheets] PRIMARY KEY CLUSTERED ([stg_id] ASC)
);


GO

