USE [base_esteban];
SET NOCOUNT ON;

/*
    Drops every user table in bronze, silver, gold, and errors.
    Tables are selected child-first: a table is dropped only after all tables
    with foreign keys referencing it have been dropped. The schemas remain.
*/
DECLARE @ObjectId int;
DECLARE @SchemaName sysname;
DECLARE @TableName sysname;
DECLARE @DropSql nvarchar(max);

BEGIN TRY
    BEGIN TRANSACTION;

    WHILE 1 = 1
    BEGIN
        SET @ObjectId = NULL;
        SET @SchemaName = NULL;
        SET @TableName = NULL;

        SELECT TOP (1)
            @ObjectId = target_table.object_id,
            @SchemaName = target_schema.name,
            @TableName = target_table.name
        FROM sys.tables AS target_table
        INNER JOIN sys.schemas AS target_schema
            ON target_schema.schema_id = target_table.schema_id
        WHERE target_schema.name IN (N'gold', N'silver', N'bronze', N'errors')
          AND NOT EXISTS
          (
              SELECT 1
              FROM sys.foreign_keys AS foreign_key
              INNER JOIN sys.tables AS child_table
                  ON child_table.object_id = foreign_key.parent_object_id
              INNER JOIN sys.schemas AS child_schema
                  ON child_schema.schema_id = child_table.schema_id
              WHERE foreign_key.referenced_object_id = target_table.object_id
                AND child_table.object_id <> target_table.object_id
                AND child_schema.name IN (N'gold', N'silver', N'bronze', N'errors')
          )
        ORDER BY CASE target_schema.name
                     WHEN N'gold' THEN 1
                     WHEN N'silver' THEN 2
                     WHEN N'bronze' THEN 3
                     ELSE 4
                 END,
                 target_table.name;

        IF @ObjectId IS NULL
        BEGIN
            IF EXISTS
            (
                SELECT 1
                FROM sys.tables AS remaining_table
                INNER JOIN sys.schemas AS remaining_schema
                    ON remaining_schema.schema_id = remaining_table.schema_id
                WHERE remaining_schema.name IN (N'gold', N'silver', N'bronze', N'errors')
            )
            BEGIN
                ;THROW 50001, 'No se pudo determinar el orden de borrado de las tablas restantes; revise las FK.', 1;
            END;

            BREAK;
        END;

        SET @DropSql = N'DROP TABLE '
                     + QUOTENAME(@SchemaName)
                     + N'.'
                     + QUOTENAME(@TableName)
                     + N';';

        EXEC sys.sp_executesql @DropSql;
    END;

    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0
        ROLLBACK TRANSACTION;

    THROW;
END CATCH;
