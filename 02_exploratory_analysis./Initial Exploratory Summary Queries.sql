-- ============================================================================
-- INITIAL EXPLORATORY SUMMARIES (POST-CLEANING)
-- ============================================================================
-- Summarize distinct orders and sales metrics by Category, Department, and Market
SELECT
    `Category Name`,
    `Department Name`,
    `Market`,
    COUNT(DISTINCT `Order ID`) AS total_orders,
    ROUND(SUM(`Sales`), 2) AS total_sales,
    ROUND(AVG(`Sales`), 2) AS avg_sales,
    ROUND(MAX(`Sales`), 2) AS max_sales
FROM `chain_data_analyst_cleaning`
GROUP BY
    `Category Name`,
    `Department Name`,
    `Market`
ORDER BY total_sales DESC;

-- Summarize distinct orders and sales metrics by Market
SELECT
    `Market`,
    COUNT(DISTINCT `Order ID`) AS total_orders,
    ROUND(SUM(`Sales`), 2) AS total_sales,
    ROUND(AVG(`Sales`), 2) AS avg_sales
FROM `chain_data_analyst_cleaning`
GROUP BY `Market`
ORDER BY total_sales DESC;
