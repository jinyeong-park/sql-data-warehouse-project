/*
===============================================================================
Stored Procedure: Load Bronze Layer (Source -> Bronze)
===============================================================================
Script Purpose:
    This stored procedure loads data into the 'bronze' database from external CSV files.
    It performs the following actions:
    - Truncates the bronze tables before loading data.
    - Uses LOAD DATA LOCAL INFILE to load data from CSV files into bronze tables.

Parameters:
    None.
      This stored procedure does not accept any parameters or return any values.

Usage Example:
    CALL bronze.load_bronze();

Note:
    - Update the file paths below to match your local dataset directory.
    - To enable LOAD DATA LOCAL INFILE, run:
        SET GLOBAL local_infile = 1;
      and reconnect with the --local-infile=1 option.
===============================================================================
*/

DROP PROCEDURE IF EXISTS bronze.load_bronze;

DELIMITER $$

CREATE PROCEDURE bronze.load_bronze()
BEGIN
    DECLARE v_start_time    DATETIME;
    DECLARE v_end_time      DATETIME;
    DECLARE v_batch_start   DATETIME;
    DECLARE v_batch_end     DATETIME;
    DECLARE v_error_message VARCHAR(500) DEFAULT '';
    DECLARE v_error_number  INT          DEFAULT 0;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        GET DIAGNOSTICS CONDITION 1
            v_error_number  = MYSQL_ERRNO,
            v_error_message = MESSAGE_TEXT;
        SELECT '==========================================' AS log;
        SELECT 'ERROR OCCURRED DURING LOADING BRONZE LAYER' AS log;
        SELECT CONCAT('Error Message: ', v_error_message) AS log;
        SELECT CONCAT('Error Number:  ', v_error_number)  AS log;
        SELECT '==========================================' AS log;
    END;

    SET v_batch_start = NOW();
    SELECT '================================================' AS log;
    SELECT 'Loading Bronze Layer'                             AS log;
    SELECT '================================================' AS log;

    SELECT '------------------------------------------------' AS log;
    SELECT 'Loading CRM Tables'                               AS log;
    SELECT '------------------------------------------------' AS log;

    -- bronze.crm_cust_info
    SET v_start_time = NOW();
    SELECT '>> Truncating Table: bronze.crm_cust_info'    AS log;
    TRUNCATE TABLE bronze.crm_cust_info;
    SELECT '>> Inserting Data Into: bronze.crm_cust_info' AS log;
    LOAD DATA LOCAL INFILE '/path/to/datasets/source_crm/cust_info.csv'
        INTO TABLE bronze.crm_cust_info
        FIELDS TERMINATED BY ','
        OPTIONALLY ENCLOSED BY '"'
        LINES TERMINATED BY '\n'
        IGNORE 1 ROWS;
    SET v_end_time = NOW();
    SELECT CONCAT('>> Load Duration: ', TIMESTAMPDIFF(SECOND, v_start_time, v_end_time), ' seconds') AS log;
    SELECT '>> -------------' AS log;

    -- bronze.crm_prd_info
    SET v_start_time = NOW();
    SELECT '>> Truncating Table: bronze.crm_prd_info'    AS log;
    TRUNCATE TABLE bronze.crm_prd_info;
    SELECT '>> Inserting Data Into: bronze.crm_prd_info' AS log;
    LOAD DATA LOCAL INFILE '/path/to/datasets/source_crm/prd_info.csv'
        INTO TABLE bronze.crm_prd_info
        FIELDS TERMINATED BY ','
        OPTIONALLY ENCLOSED BY '"'
        LINES TERMINATED BY '\n'
        IGNORE 1 ROWS;
    SET v_end_time = NOW();
    SELECT CONCAT('>> Load Duration: ', TIMESTAMPDIFF(SECOND, v_start_time, v_end_time), ' seconds') AS log;
    SELECT '>> -------------' AS log;

    -- bronze.crm_sales_details
    SET v_start_time = NOW();
    SELECT '>> Truncating Table: bronze.crm_sales_details'    AS log;
    TRUNCATE TABLE bronze.crm_sales_details;
    SELECT '>> Inserting Data Into: bronze.crm_sales_details' AS log;
    LOAD DATA LOCAL INFILE '/path/to/datasets/source_crm/sales_details.csv'
        INTO TABLE bronze.crm_sales_details
        FIELDS TERMINATED BY ','
        OPTIONALLY ENCLOSED BY '"'
        LINES TERMINATED BY '\n'
        IGNORE 1 ROWS;
    SET v_end_time = NOW();
    SELECT CONCAT('>> Load Duration: ', TIMESTAMPDIFF(SECOND, v_start_time, v_end_time), ' seconds') AS log;
    SELECT '>> -------------' AS log;

    SELECT '------------------------------------------------' AS log;
    SELECT 'Loading ERP Tables'                               AS log;
    SELECT '------------------------------------------------' AS log;

    -- bronze.erp_loc_a101
    SET v_start_time = NOW();
    SELECT '>> Truncating Table: bronze.erp_loc_a101'    AS log;
    TRUNCATE TABLE bronze.erp_loc_a101;
    SELECT '>> Inserting Data Into: bronze.erp_loc_a101' AS log;
    LOAD DATA LOCAL INFILE '/path/to/datasets/source_erp/loc_a101.csv'
        INTO TABLE bronze.erp_loc_a101
        FIELDS TERMINATED BY ','
        OPTIONALLY ENCLOSED BY '"'
        LINES TERMINATED BY '\n'
        IGNORE 1 ROWS;
    SET v_end_time = NOW();
    SELECT CONCAT('>> Load Duration: ', TIMESTAMPDIFF(SECOND, v_start_time, v_end_time), ' seconds') AS log;
    SELECT '>> -------------' AS log;

    -- bronze.erp_cust_az12
    SET v_start_time = NOW();
    SELECT '>> Truncating Table: bronze.erp_cust_az12'    AS log;
    TRUNCATE TABLE bronze.erp_cust_az12;
    SELECT '>> Inserting Data Into: bronze.erp_cust_az12' AS log;
    LOAD DATA LOCAL INFILE '/path/to/datasets/source_erp/cust_az12.csv'
        INTO TABLE bronze.erp_cust_az12
        FIELDS TERMINATED BY ','
        OPTIONALLY ENCLOSED BY '"'
        LINES TERMINATED BY '\n'
        IGNORE 1 ROWS;
    SET v_end_time = NOW();
    SELECT CONCAT('>> Load Duration: ', TIMESTAMPDIFF(SECOND, v_start_time, v_end_time), ' seconds') AS log;
    SELECT '>> -------------' AS log;

    -- bronze.erp_px_cat_g1v2
    SET v_start_time = NOW();
    SELECT '>> Truncating Table: bronze.erp_px_cat_g1v2'    AS log;
    TRUNCATE TABLE bronze.erp_px_cat_g1v2;
    SELECT '>> Inserting Data Into: bronze.erp_px_cat_g1v2' AS log;
    LOAD DATA LOCAL INFILE '/path/to/datasets/source_erp/px_cat_g1v2.csv'
        INTO TABLE bronze.erp_px_cat_g1v2
        FIELDS TERMINATED BY ','
        OPTIONALLY ENCLOSED BY '"'
        LINES TERMINATED BY '\n'
        IGNORE 1 ROWS;
    SET v_end_time = NOW();
    SELECT CONCAT('>> Load Duration: ', TIMESTAMPDIFF(SECOND, v_start_time, v_end_time), ' seconds') AS log;
    SELECT '>> -------------' AS log;

    SET v_batch_end = NOW();
    SELECT '==========================================' AS log;
    SELECT 'Loading Bronze Layer is Completed'         AS log;
    SELECT CONCAT('   - Total Load Duration: ', TIMESTAMPDIFF(SECOND, v_batch_start, v_batch_end), ' seconds') AS log;
    SELECT '==========================================' AS log;

END $$

DELIMITER ;
