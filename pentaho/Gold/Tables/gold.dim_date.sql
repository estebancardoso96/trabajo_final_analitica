CREATE TABLE [gold].[dim_date]
(
    [date_key]       int NOT NULL CONSTRAINT [PK_gold_dim_date] PRIMARY KEY,
    [calendar_date]  date NULL,
    [calendar_year]  smallint NULL,
    [calendar_quarter] tinyint NULL,
    [calendar_month] tinyint NULL,
    [month_start_date] date NULL,
    [day_of_month]   tinyint NULL,
    [weekday_iso]    tinyint NULL,
    [is_weekend]     bit NULL,
    CONSTRAINT [UQ_gold_dim_date_calendar_date] UNIQUE ([calendar_date])
);
GO
