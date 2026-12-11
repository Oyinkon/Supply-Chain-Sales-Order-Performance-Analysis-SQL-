-- ============================================================================
-- 1. DATABASE SELECTION & STAGING TABLE CREATION
-- ============================================================================
USE workfirst;

-- Disable safe updates so bulk UPDATE/DELETE operations can run in MySQL Workbench
SET SQL_SAFE_UPDATES = 0;

-- Inspect raw source data before making any changes
SELECT *
FROM `chain_data_analyst_new`;

-- Create a staging copy so the raw source table remains untouched
CREATE TABLE `chain_data_analyst_cleaning`
LIKE `chain_data_analyst_new`;

INSERT INTO `chain_data_analyst_cleaning`
SELECT *
FROM `chain_data_analyst_new`;

-- Verify staging table row copy
SELECT *
FROM `chain_data_analyst_cleaning`;


-- ============================================================================
-- 2. INITIAL CATEGORICAL & DUPLICATE INSPECTION
-- ============================================================================
-- Check distinct values across core categorical columns
SELECT DISTINCT `delivery status` FROM `chain_data_analyst_cleaning`;
SELECT DISTINCT `Order Status` FROM `chain_data_analyst_cleaning`;
SELECT DISTINCT `Shipping Mode` FROM `chain_data_analyst_cleaning`;
SELECT DISTINCT `Type` FROM `chain_data_analyst_cleaning`;
SELECT DISTINCT `Market` FROM `chain_data_analyst_cleaning`;

-- Flag exact full-row duplicates across all attributes (row_num > 1 indicates duplicates)
WITH DUPLICATE_CTE AS (
    SELECT *,
        ROW_NUMBER() OVER (
            PARTITION BY
                `Type`,
                `Shipping Mode`,
                `shipping date (DateOrders)`,
                `Sales per customer`,
                `Sales`,
                `Product Status`,
                `Product Price`,
                `Product Name`,
                `Product Image`,
                `Product Description`,
                `Product Category Id`,
                `Product Card Id`,
                `Order Zipcode`,
                `Order Status`,
                `Order State`,
                `Order Region`,
                `Order Profit Per Order`,
                `Order Item Total`,
                `Order Item Quantity`,
                `Order Item Profit Ratio`,
                `Order Item Product Price`,
                `Order Item Id`,
                `Order Item Discount Rate`,
                `Order Item Discount`,
                `Order Item Cardprod Id`,
                `Order Id`,
                `order date (DateOrders)`,
                `Order Customer Id`,
                `Order Country`,
                `Order City`,
                `Market`,
                `Longitude`,
                `Latitude`,
                `Late_delivery_risk`,
                `Department Name`,
                `Department Id`,
                `Delivery Status`,
                `Days for shipping (real)`,
                `Days for shipment (scheduled)`,
                `Customer Zipcode`,
                `Customer Street`,
                `Customer State`,
                `Customer Segment`,
                `Customer Password`,
                `Customer Lname`,
                `Customer Id`,
                `Customer Fname`,
                `Customer Email`,
                `Customer Country`,
                `Customer City`,
                `Category Name`,
                `Category Id`,
                `Benefit per order`
        ) AS row_num
    FROM `chain_data_analyst_cleaning`
)
SELECT *
FROM DUPLICATE_CTE
WHERE row_num > 1;

-- Check if Order Item Id appears more than once (multi-line or duplicate item records)
SELECT `Order Item Id`, COUNT(*) AS item_count
FROM `chain_data_analyst_cleaning`
GROUP BY `Order Item Id`
HAVING COUNT(*) > 1;


-- ============================================================================
-- 3. DROP REDUNDANT OR NON-ESSENTIAL COLUMNS
-- ============================================================================
-- Remove redundant fields, PII/contact details, coordinates, and unused IDs/descriptions
ALTER TABLE `chain_data_analyst_cleaning`
    DROP COLUMN `Order Profit Per Order`,
    DROP COLUMN `Order Item Cardprod Id`,
    DROP COLUMN `Product Category Id`,
    DROP COLUMN `Product Description`,
    DROP COLUMN `Product Image`,
    DROP COLUMN `Sales per customer`,
    DROP COLUMN `Customer Email`,
    DROP COLUMN `Customer Street`,
    DROP COLUMN `Longitude`,
    DROP COLUMN `Latitude`,
    DROP COLUMN `Order Customer Id`,
    DROP COLUMN `Order Zipcode`,
    DROP COLUMN `Customer Password`;
