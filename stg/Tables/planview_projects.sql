CREATE TABLE [stg].[planview_projects] (
    [stg_id]           INT            IDENTITY (1, 1) NOT NULL,
    [raw_json]         NVARCHAR (MAX) NOT NULL,
    [pipeline_run_id]  INT            NOT NULL,
    [source_file_name] NVARCHAR (500) NOT NULL,
    [stg_loaded_ts]    DATETIME2 (7)  DEFAULT (getutcdate()) NOT NULL
);


GO

