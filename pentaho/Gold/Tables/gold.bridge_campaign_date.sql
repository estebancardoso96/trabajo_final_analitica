CREATE TABLE [gold].[bridge_campaign_date]
(
    [campaign_id] varchar(20) NOT NULL,
    [date_key] int NOT NULL,
    CONSTRAINT [PK_gold_bridge_campaign_date] PRIMARY KEY ([campaign_id], [date_key]),
    CONSTRAINT [FK_gold_bridge_campaign_date_campaign]
        FOREIGN KEY ([campaign_id]) REFERENCES [gold].[dim_campaign] ([campaign_id]),
    CONSTRAINT [FK_gold_bridge_campaign_date_date]
        FOREIGN KEY ([date_key]) REFERENCES [gold].[dim_date] ([date_key])
);
GO
