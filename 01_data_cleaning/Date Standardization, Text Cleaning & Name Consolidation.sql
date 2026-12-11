-- ============================================================================
-- 4. DATE VALIDATION, PARSING & DATA TYPE CONVERSION
-- ============================================================================
-- Preview raw order and shipping date strings
SELECT `order date (DateOrders)`, `shipping date (DateOrders)`
FROM `chain_data_analyst_cleaning`
LIMIT 10;

-- Test whether non-empty order dates match %d/%m/%Y (expected to fail if format is %m/%d/%Y %H:%i)
SELECT
    `order date (DateOrders)` AS raw_val,
    STR_TO_DATE(`order date (DateOrders)`, '%d/%m/%Y') AS parsed_val
FROM `chain_data_analyst_cleaning`
WHERE `order date (DateOrders)` IS NOT NULL
  AND `order date (DateOrders)` != ''
  AND STR_TO_DATE(`order date (DateOrders)`, '%d/%m/%Y') IS NULL
LIMIT 20;

-- Preview order dates parsed using %m/%d/%Y %H:%i before updating
SELECT
    `order date (DateOrders)` AS raw_date,
    STR_TO_DATE(`order date (DateOrders)`, '%m/%d/%Y %H:%i') AS sql_date
FROM `chain_data_analyst_cleaning`
LIMIT 20;

-- Convert order date strings to MySQL DATETIME format and alter column type
UPDATE `chain_data_analyst_cleaning`
SET `order date (DateOrders)` = STR_TO_DATE(TRIM(`order date (DateOrders)`), '%m/%d/%Y %H:%i')
WHERE `order date (DateOrders)` IS NOT NULL
  AND TRIM(`order date (DateOrders)`) != '';

ALTER TABLE `chain_data_analyst_cleaning`
MODIFY COLUMN `order date (DateOrders)` DATETIME;

-- Preview parsed shipping dates and check for any unparseable non-empty strings
SELECT
    `shipping date (DateOrders)` AS raw_ship_date,
    STR_TO_DATE(TRIM(`shipping date (DateOrders)`), '%m/%d/%Y %H:%i') AS parsed_ship_date
FROM `chain_data_analyst_cleaning`
LIMIT 20;

SELECT
    `shipping date (DateOrders)` AS raw_ship_date
FROM `chain_data_analyst_cleaning`
WHERE `shipping date (DateOrders)` IS NOT NULL
  AND TRIM(`shipping date (DateOrders)`) != ''
  AND STR_TO_DATE(TRIM(`shipping date (DateOrders)`), '%m/%d/%Y %H:%i') IS NULL
LIMIT 20;

-- Convert shipping date strings to MySQL DATETIME format and alter column type
UPDATE `chain_data_analyst_cleaning`
SET `shipping date (DateOrders)` = STR_TO_DATE(TRIM(`shipping date (DateOrders)`), '%m/%d/%Y %H:%i')
WHERE `shipping date (DateOrders)` IS NOT NULL
  AND TRIM(`shipping date (DateOrders)`) != '';

ALTER TABLE `chain_data_analyst_cleaning`
MODIFY COLUMN `shipping date (DateOrders)` DATETIME;


-- ============================================================================
-- 5. WHITESPACE & TEXT STANDARDIZATION
-- ============================================================================
-- Inspect leading/trailing whitespace across key text columns before cleaning
SELECT
    `Shipping Mode`,
    `Order Status`,
    `Delivery Status`,
    `Market`,
    `Customer Segment`,
    `Category Name`,
    `Product Name`
FROM `chain_data_analyst_cleaning`
WHERE
    `Shipping Mode` != TRIM(`Shipping Mode`)
    OR `Order Status` != TRIM(`Order Status`)
    OR `Delivery Status` != TRIM(`Delivery Status`)
    OR `Market` != TRIM(`Market`)
    OR `Customer Segment` != TRIM(`Customer Segment`)
    OR `Category Name` != TRIM(`Category Name`)
    OR `Product Name` != TRIM(`Product Name`)
LIMIT 25;

-- Trim leading/trailing spaces and collapse repeated internal whitespace
UPDATE `chain_data_analyst_cleaning`
SET
    `Type` = REGEXP_REPLACE(TRIM(`Type`), '[[:space:]]+', ' '),
    `Shipping Mode` = REGEXP_REPLACE(TRIM(`Shipping Mode`), '[[:space:]]+', ' '),
    `Order Status` = REGEXP_REPLACE(TRIM(`Order Status`), '[[:space:]]+', ' '),
    `Delivery Status` = REGEXP_REPLACE(TRIM(`Delivery Status`), '[[:space:]]+', ' '),
    `Market` = REGEXP_REPLACE(TRIM(`Market`), '[[:space:]]+', ' '),
    `Customer Segment` = REGEXP_REPLACE(TRIM(`Customer Segment`), '[[:space:]]+', ' '),
    `Category Name` = REGEXP_REPLACE(TRIM(`Category Name`), '[[:space:]]+', ' '),
    `Department Name` = REGEXP_REPLACE(TRIM(`Department Name`), '[[:space:]]+', ' '),
    `Product Name` = REGEXP_REPLACE(TRIM(`Product Name`), '[[:space:]]+', ' '),
    `Order City` = REGEXP_REPLACE(TRIM(`Order City`), '[[:space:]]+', ' '),
    `Order State` = REGEXP_REPLACE(TRIM(`Order State`), '[[:space:]]+', ' '),
    `Order Country` = REGEXP_REPLACE(TRIM(`Order Country`), '[[:space:]]+', ' '),
    `Order Region` = REGEXP_REPLACE(TRIM(`Order Region`), '[[:space:]]+', ' '),
    `Customer City` = REGEXP_REPLACE(TRIM(`Customer City`), '[[:space:]]+', ' '),
    `Customer State` = REGEXP_REPLACE(TRIM(`Customer State`), '[[:space:]]+', ' '),
    `Customer Country` = REGEXP_REPLACE(TRIM(`Customer Country`), '[[:space:]]+', ' '),
    `Customer Fname` = REGEXP_REPLACE(TRIM(`Customer Fname`), '[[:space:]]+', ' '),
    `Customer Lname` = REGEXP_REPLACE(TRIM(`Customer Lname`), '[[:space:]]+', ' ');


-- ============================================================================
-- 6. CONSOLIDATE CUSTOMER NAME & AUDIT DATA QUALITY
-- ============================================================================
-- Preview combined full name before creating the column
SELECT
    `Customer Fname`,
    `Customer Lname`,
    TRIM(CONCAT_WS(' ', NULLIF(TRIM(`Customer Fname`), ''), NULLIF(TRIM(`Customer Lname`), ''))) AS `Customer Full Name`
FROM `chain_data_analyst_cleaning`
LIMIT 20;

-- Create and populate Customer Full Name, turning empty strings into NULL
ALTER TABLE `chain_data_analyst_cleaning`
ADD COLUMN `Customer Full Name` VARCHAR(150);

UPDATE `chain_data_analyst_cleaning`
SET `Customer Full Name` = NULLIF(
    TRIM(CONCAT_WS(' ', NULLIF(TRIM(`Customer Fname`), ''), NULLIF(TRIM(`Customer Lname`), ''))),
    ''
);

-- Confirm full name population count before dropping separate name columns
SELECT
    COUNT(*) AS total_rows,
    SUM(CASE WHEN `Customer Full Name` IS NOT NULL AND `Customer Full Name` != '' THEN 1 ELSE 0 END) AS populated_names
FROM `chain_data_analyst_cleaning`;

ALTER TABLE `chain_data_analyst_cleaning`
    DROP COLUMN `Customer Fname`,
    DROP COLUMN `Customer Lname`;

-- Audit logical anomalies, negative values, discount bounds, and profit extremes
SELECT
    SUM(CASE WHEN `shipping date (DateOrders)` < `order date (DateOrders)` THEN 1 ELSE 0 END) AS ship_before_order,
    SUM(CASE WHEN `Order Item Quantity` <= 0 THEN 1 ELSE 0 END) AS non_pos_qty,
    SUM(CASE WHEN `Product Price` <= 0 THEN 1 ELSE 0 END) AS non_pos_price,
    SUM(CASE WHEN `Days for shipping (real)` < 0 THEN 1 ELSE 0 END) AS neg_real_ship_days,
    SUM(CASE WHEN `Days for shipment (scheduled)` < 0 THEN 1 ELSE 0 END) AS neg_sched_ship_days,
    SUM(CASE WHEN `Order Item Discount Rate` < 0 OR `Order Item Discount Rate` > 1 THEN 1 ELSE 0 END) AS invalid_discount_rate,
    MIN(`Benefit Per Order`) AS min_profit,
    MAX(`Benefit Per Order`) AS max_profit
FROM `chain_data_analyst_cleaning`;

-- Audit missing/blank values across key fields
SELECT
    COUNT(*) AS total_rows,
    SUM(CASE WHEN `Customer Zipcode` IS NULL THEN 1 ELSE 0 END) AS missing_cust_zip,
    SUM(CASE WHEN `Customer Full Name` IS NULL THEN 1 ELSE 0 END) AS missing_cust_name,
    SUM(CASE WHEN `Order City` IS NULL OR TRIM(`Order City`) = '' THEN 1 ELSE 0 END) AS missing_order_city,
    SUM(CASE WHEN `Product Name` IS NULL OR TRIM(`Product Name`) = '' THEN 1 ELSE 0 END) AS missing_product_name
FROM `chain_data_analyst_cleaning`;

-- Final check of key categorical domains and row/order ID counts
SELECT DISTINCT `Order Status` FROM `chain_data_analyst_cleaning`;
SELECT DISTINCT `Delivery Status` FROM `chain_data_analyst_cleaning`;
SELECT DISTINCT `Shipping Mode` FROM `chain_data_analyst_cleaning`;
SELECT DISTINCT `Type` FROM `chain_data_analyst_cleaning`;
SELECT DISTINCT `Market` FROM `chain_data_analyst_cleaning`;
SELECT DISTINCT `Customer Segment` FROM `chain_data_analyst_cleaning`;

SELECT
    COUNT(*) AS total_rows,
    COUNT(`order id`) AS total_id
FROM `chain_data_analyst_cleaning`;
