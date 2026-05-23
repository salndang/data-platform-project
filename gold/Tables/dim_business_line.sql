CREATE TABLE [gold].[dim_business_line] (
    [business_line_code] NVARCHAR (10)  NOT NULL,
    [business_line_name] NVARCHAR (100) NOT NULL,
    CONSTRAINT [pk_dim_business_line] PRIMARY KEY CLUSTERED ([business_line_code] ASC)
);


GO

