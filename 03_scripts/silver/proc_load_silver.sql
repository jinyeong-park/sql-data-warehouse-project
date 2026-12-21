/*
===============================================================================
Stored Procedure: Load Silver Layer (Bronze -> Silver)
===============================================================================
Script Purpose:
    This stored procedure performs the ETL (Extract, Transform, Load) process to
    populate the 'silver' database tables from the 'bronze' database.
    Actions Performed:
        - Truncates Silver tables.
        - Inserts transformed and cleansed data from Bronze into Silver tables.

Parameters:
    None.
      This stored procedure does not accept any parameters or return any values.

Usage Example:
    CALL silver.load_silver();
===============================================================================
*/

DROP PROCEDURE IF EXISTS silver.load_silver;

DELIMITER $$

CREATE PROCEDURE silver.load_silver()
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
        SELECT 'ERROR OCCURRED DURING LOADING SILVER LAYER' AS log;
        SELECT CONCAT('Error Message: ', v_error_message) AS log;
        SELECT CONCAT('Error Number:  ', v_error_number)  AS log;
        SELECT '==========================================' AS log;
    END;

    SET v_batch_start = NOW();
    SELECT '================================================' AS log;
    SELECT 'Loading Silver Layer'                             AS log;
    SELECT '================================================' AS log;

    SELECT '------------------------------------------------' AS log;
    SELECT 'Loading CRM Tables'                               AS log;
    SELECT '------------------------------------------------' AS log;

    -- Loading silver.crm_cust_info
    SET v_start_time = NOW();
    SELECT '>> Truncating Table: silver.crm_cust_info'    AS log;
    TRUNCATE TABLE silver.crm_cust_info;
    SELECT '>> Inserting Data Into: silver.crm_cust_info' AS log;
    INSERT INTO silver.crm_cust_info (
        cst_id,
        cst_key,
        cst_firstname,
        cst_lastname,
        cst_marital_status,
        cst_gndr,
        cst_create_date
    )
    SELECT
        cst_id,
        cst_key,
        TRIM(cst_firstname) AS cst_firstname,
        TRIM(cst_lastname)  AS cst_lastname,
        CASE
            WHEN UPPER(TRIM(cst_marital_status)) = 'S' THEN 'Single'
            WHEN UPPER(TRIM(cst_marital_status)) = 'M' THEN 'Married'
            ELSE 'n/a'
        END                 AS cst_marital_status, -- Normalize marital status values to readable format
        CASE
            WHEN UPPER(TRIM(cst_gndr)) = 'F' THEN 'Female'
            WHEN UPPER(TRIM(cst_gndr)) = 'M' THEN 'Male'
            ELSE 'n/a'
        END                 AS cst_gndr,           -- Normalize gender values to readable format
        cst_create_date
    FROM (
        SELECT
            *,
            ROW_NUMBER() OVER (PARTITION BY cst_id ORDER BY cst_create_date DESC) AS flag_last
        FROM bronze.crm_cust_info
        WHERE cst_id IS NOT NULL
    ) t
    WHERE flag_last = 1; -- Select the most recent record per customer
    SET v_end_time = NOW();
    SELECT CONCAT('>> Load Duration: ', TIMESTAMPDIFF(SECOND, v_start_time, v_end_time), ' seconds') AS log;
    SELECT '>> -------------' AS log;

    -- Loading silver.crm_prd_info
    SET v_start_time = NOW();
    SELECT '>> Truncating Table: silver.crm_prd_info'    AS log;
    TRUNCATE TABLE silver.crm_prd_info;
    SELECT '>> Inserting Data Into: silver.crm_prd_info' AS log;
    INSERT INTO silver.crm_prd_info (
        prd_id,
        cat_id,
        prd_key,
        prd_nm,
        prd_cost,
        prd_line,
        prd_start_dt,
        prd_end_dt
    )
    SELECT
        prd_id,
        REPLACE(SUBSTRING(prd_key, 1, 5), '-', '_')  AS cat_id,      -- Extract category ID
        SUBSTRING(prd_key, 7)                         AS prd_key,     -- Extract product key
        prd_nm,
        IFNULL(prd_cost, 0)                           AS prd_cost,
        CASE
            WHEN UPPER(TRIM(prd_line)) = 'M' THEN 'Mountain'
            WHEN UPPER(TRIM(prd_line)) = 'R' THEN 'Road'
            WHEN UPPER(TRIM(prd_line)) = 'S' THEN 'Other Sales'
            WHEN UPPER(TRIM(prd_line)) = 'T' THEN 'Touring'
            ELSE 'n/a'
        END                                           AS prd_line,    -- Map product line codes to descriptive values
        CAST(prd_start_dt AS DATE)                    AS prd_start_dt,
        CAST(
            DATE_SUB(
                LEAD(prd_start_dt) OVER (PARTITION BY prd_key ORDER BY prd_start_dt),
                INTERVAL 1 DAY
            )
        AS DATE)                                      AS prd_end_dt   -- Calculate end date as one day before the next start date
    FROM bronze.crm_prd_info;
    SET v_end_time = NOW();
    SELECT CONCAT('>> Load Duration: ', TIMESTAMPDIFF(SECOND, v_start_time, v_end_time), ' seconds') AS log;
    SELECT '>> -------------' AS log;

    -- Loading silver.crm_sales_details
    SET v_start_time = NOW();
    SELECT '>> Truncating Table: silver.crm_sales_details'    AS log;
    TRUNCATE TABLE silver.crm_sales_details;
    SELECT '>> Inserting Data Into: silver.crm_sales_details' AS log;
    INSERT INTO silver.crm_sales_details (
        sls_ord_num,
        sls_prd_key,
        sls_cust_id,
        sls_order_dt,
        sls_ship_dt,
        sls_due_dt,
        sls_sales,
        sls_quantity,
        sls_price
    )
    SELECT
        sls_ord_num,
        sls_prd_key,
        sls_cust_id,
        CASE
            WHEN sls_order_dt = 0 OR LENGTH(CAST(sls_order_dt AS CHAR)) != 8 THEN NULL
            ELSE STR_TO_DATE(CAST(sls_order_dt AS CHAR), '%Y%m%d')
        END AS sls_order_dt,
        CASE
            WHEN sls_ship_dt = 0 OR LENGTH(CAST(sls_ship_dt AS CHAR)) != 8 THEN NULL
            ELSE STR_TO_DATE(CAST(sls_ship_dt AS CHAR), '%Y%m%d')
        END AS sls_ship_dt,
        CASE
            WHEN sls_due_dt = 0 OR LENGTH(CAST(sls_due_dt AS CHAR)) != 8 THEN NULL
            ELSE STR_TO_DATE(CAST(sls_due_dt AS CHAR), '%Y%m%d')
        END AS sls_due_dt,
        CASE
            WHEN sls_sales IS NULL OR sls_sales <= 0 OR sls_sales != sls_quantity * ABS(sls_price)
                THEN sls_quantity * ABS(sls_price)
            ELSE sls_sales
        END AS sls_sales,    -- Recalculate sales if original value is missing or incorrect
        sls_quantity,
        CASE
            WHEN sls_price IS NULL OR sls_price <= 0
                THEN sls_sales / NULLIF(sls_quantity, 0)
            ELSE sls_price   -- Derive price if original value is invalid
        END AS sls_price
    FROM bronze.crm_sales_details;
    SET v_end_time = NOW();
    SELECT CONCAT('>> Load Duration: ', TIMESTAMPDIFF(SECOND, v_start_time, v_end_time), ' seconds') AS log;
    SELECT '>> -------------' AS log;

    SELECT '------------------------------------------------' AS log;
    SELECT 'Loading ERP Tables'                               AS log;
    SELECT '------------------------------------------------' AS log;

    -- Loading silver.erp_cust_az12
    SET v_start_time = NOW();
    SELECT '>> Truncating Table: silver.erp_cust_az12'    AS log;
    TRUNCATE TABLE silver.erp_cust_az12;
    SELECT '>> Inserting Data Into: silver.erp_cust_az12' AS log;
    INSERT INTO silver.erp_cust_az12 (
        cid,
        bdate,
        gen
    )
    SELECT
        CASE
            WHEN cid LIKE 'NAS%' THEN SUBSTRING(cid, 4) -- Remove 'NAS' prefix if present
            ELSE cid
        END AS cid,
        CASE
            WHEN bdate > NOW() THEN NULL
            ELSE bdate
        END AS bdate, -- Set future birthdates to NULL
        CASE
            WHEN UPPER(TRIM(gen)) IN ('F', 'FEMALE') THEN 'Female'
            WHEN UPPER(TRIM(gen)) IN ('M', 'MALE')   THEN 'Male'
            ELSE 'n/a'
        END AS gen    -- Normalize gender values and handle unknown cases
    FROM bronze.erp_cust_az12;
    SET v_end_time = NOW();
    SELECT CONCAT('>> Load Duration: ', TIMESTAMPDIFF(SECOND, v_start_time, v_end_time), ' seconds') AS log;
    SELECT '>> -------------' AS log;

    -- Loading silver.erp_loc_a101
    SET v_start_time = NOW();
    SELECT '>> Truncating Table: silver.erp_loc_a101'    AS log;
    TRUNCATE TABLE silver.erp_loc_a101;
    SELECT '>> Inserting Data Into: silver.erp_loc_a101' AS log;
    INSERT INTO silver.erp_loc_a101 (
        cid,
        cntry
    )
    SELECT
        REPLACE(cid, '-', '') AS cid,
        CASE
            WHEN TRIM(cntry) = 'DE'              THEN 'Germany'
            WHEN TRIM(cntry) IN ('US', 'USA')    THEN 'United States'
            WHEN TRIM(cntry) = '' OR cntry IS NULL THEN 'n/a'
            ELSE TRIM(cntry)
        END                   AS cntry -- Normalize and handle missing or blank country codes
    FROM bronze.erp_loc_a101;
    SET v_end_time = NOW();
    SELECT CONCAT('>> Load Duration: ', TIMESTAMPDIFF(SECOND, v_start_time, v_end_time), ' seconds') AS log;
    SELECT '>> -------------' AS log;

    -- Loading silver.erp_px_cat_g1v2
    SET v_start_time = NOW();
    SELECT '>> Truncating Table: silver.erp_px_cat_g1v2'    AS log;
    TRUNCATE TABLE silver.erp_px_cat_g1v2;
    SELECT '>> Inserting Data Into: silver.erp_px_cat_g1v2' AS log;
    INSERT INTO silver.erp_px_cat_g1v2 (
        id,
        cat,
        subcat,
        maintenance
    )
    SELECT
        id,
        cat,
        subcat,
        maintenance
    FROM bronze.erp_px_cat_g1v2;
    SET v_end_time = NOW();
    SELECT CONCAT('>> Load Duration: ', TIMESTAMPDIFF(SECOND, v_start_time, v_end_time), ' seconds') AS log;
    SELECT '>> -------------' AS log;

    SET v_batch_end = NOW();
    SELECT '==========================================' AS log;
    SELECT 'Loading Silver Layer is Completed'         AS log;
    SELECT CONCAT('   - Total Load Duration: ', TIMESTAMPDIFF(SECOND, v_batch_start, v_batch_end), ' seconds') AS log;
    SELECT '==========================================' AS log;

END $$

DELIMITER ;
