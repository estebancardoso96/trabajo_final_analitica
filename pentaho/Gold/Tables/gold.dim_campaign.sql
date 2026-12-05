CREATE TABLE [gold].[dim_campaign]
(
    [campaign_id] varchar(20) NOT NULL CONSTRAINT [PK_gold_dim_campaign] PRIMARY KEY,
    [campaign_name] varchar(100) NULL,
    [campaign_type] varchar(30) NULL,
    [start_date] date NOT NULL,
    [end_date] date NOT NULL
);
GO
