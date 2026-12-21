/*
=============================================================
Create Database and Schemas
=============================================================
Script Purpose:
    This script creates new databases named 'bronze', 'silver', and 'gold'
    after checking if they already exist.
    If the databases exist, they are dropped and recreated.

    Note: MySQL uses databases instead of schemas.
    The SQL Server 'DataWarehouse' database with 'bronze', 'silver', 'gold'
    schemas is mapped to three separate MySQL databases.

WARNING:
    Running this script will drop the 'bronze', 'silver', and 'gold' databases
    if they exist. All data will be permanently deleted. Proceed with caution
    and ensure you have proper backups before running this script.
*/

-- Drop existing databases if they exist
DROP DATABASE IF EXISTS bronze;
DROP DATABASE IF EXISTS silver;
DROP DATABASE IF EXISTS gold;

-- Create databases
CREATE DATABASE bronze;
CREATE DATABASE silver;
CREATE DATABASE gold;
