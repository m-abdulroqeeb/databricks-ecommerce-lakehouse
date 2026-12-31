-- =============================================================================
-- Post-run reconciliation & data quality audit for ecommerce_lh
-- Run AFTER 01_bronze, 02_silver, and 03_gold have refreshed.
-- Expected result: 0 duplicates, 0 unexpected drops, 0 unexpected orphan FKs.
-- =============================================================================

-- -----------------------------------------------------------------------------
-- 1. ROW-COUNT RECONCILIATION (Bronze -> Silver -> Gold)
-- -----------------------------------------------------------------------------
SELECT 'order_items' AS entity, '01_bronze' AS layer, COUNT(*) AS row_count
FROM ecommerce_lh.01_bronze.order_items
UNION ALL
SELECT 'order_items', '02_silver', COUNT(*)
FROM ecommerce_lh.02_silver.order_items
UNION ALL
SELECT 'fact_order_items', '03_gold', COUNT(*)
FROM ecommerce_lh.03_gold.fact_order_items

UNION ALL
SELECT 'customers', '01_bronze', COUNT(*)
FROM ecommerce_lh.01_bronze.customers
UNION ALL
SELECT 'customers', '02_silver', COUNT(*)
FROM ecommerce_lh.02_silver.customers
UNION ALL
SELECT 'dim_customer', '03_gold', COUNT(*)
FROM ecommerce_lh.03_gold.dim_customer

UNION ALL
SELECT 'products', '01_bronze', COUNT(*)
FROM ecommerce_lh.01_bronze.products
UNION ALL
SELECT 'products', '02_silver', COUNT(*)
FROM ecommerce_lh.02_silver.products
UNION ALL
SELECT 'dim_product', '03_gold', COUNT(*)
FROM ecommerce_lh.03_gold.dim_product

UNION ALL
SELECT 'date', '01_bronze', COUNT(*)
FROM ecommerce_lh.01_bronze.date
UNION ALL
SELECT 'date', '02_silver', COUNT(*)
FROM ecommerce_lh.02_silver.date
UNION ALL
SELECT 'dim_date', '03_gold', COUNT(*)
FROM ecommerce_lh.03_gold.dim_date

UNION ALL
SELECT 'brands', '01_bronze', COUNT(*)
FROM ecommerce_lh.01_bronze.brands
UNION ALL
SELECT 'brands', '02_silver', COUNT(*)
FROM ecommerce_lh.02_silver.brands

UNION ALL
SELECT 'category', '01_bronze', COUNT(*)
FROM ecommerce_lh.01_bronze.category
UNION ALL
SELECT 'category', '02_silver', COUNT(*)
FROM ecommerce_lh.02_silver.category
ORDER BY entity, layer;


-- -----------------------------------------------------------------------------
-- 2. PRIMARY KEY & GRAIN UNIQUENESS (Each query should return 0 rows)
-- -----------------------------------------------------------------------------

-- 2a. fact_order_items grain: (order_id, item_sequence)
SELECT order_id, item_sequence, COUNT(*) AS dup_count
FROM ecommerce_lh.03_gold.fact_order_items
GROUP BY order_id, item_sequence
HAVING COUNT(*) > 1;

-- 2b. dim_customer PK: customer_id
SELECT customer_id, COUNT(*) AS dup_count
FROM ecommerce_lh.03_gold.dim_customer
GROUP BY customer_id
HAVING COUNT(*) > 1;

-- 2c. dim_product PK: product_id
SELECT product_id, COUNT(*) AS dup_count
FROM ecommerce_lh.03_gold.dim_product
GROUP BY product_id
HAVING COUNT(*) > 1;

-- 2d. dim_date PK: date_key
SELECT date_key, COUNT(*) AS dup_count
FROM ecommerce_lh.03_gold.dim_date
GROUP BY date_key
HAVING COUNT(*) > 1;


-- -----------------------------------------------------------------------------
-- 3. REFERENTIAL INTEGRITY / ORPHAN FOREIGN KEYS
--    Uses is_missing_*_dim flags from fact_order_items.
--    Target: 0; current baseline is 207 rows (102 distinct customer_ids,
--    121 orders) from confirmed upstream customer extract gaps.
-- -----------------------------------------------------------------------------
SELECT
    COUNT(*)                             AS total_fact_rows,
    COUNT_IF(is_missing_date_dim)        AS missing_date_rows,
    COUNT_IF(is_missing_customer_dim)    AS missing_customer_rows,
    COUNT_IF(is_missing_product_dim)     AS missing_product_rows
FROM ecommerce_lh.03_gold.fact_order_items;

-- -----------------------------------------------------------------------------
-- 4. FINANCIAL & CURRENCY SANITY CHECKS
--    Grouped by unit_price_currency (no FX conversion applied in this project)
-- -----------------------------------------------------------------------------
SELECT
    unit_price_currency,
    COUNT(*)                                           AS line_items,
    SUM(quantity)                                      AS total_units,
    SUM(gross_amount)                                  AS gross_total,
    SUM(discount_amount)                               AS discount_total,
    SUM(net_amount)                                    AS net_total,
    SUM(tax_amount)                                    AS tax_total,
    SUM(total_amount)                                  AS grand_total,
    COUNT_IF(quantity < 0 OR total_amount < 0)         AS negative_rows,
    COUNT_IF(total_amount IS NULL)                     AS null_total_rows
FROM ecommerce_lh.03_gold.fact_order_items
GROUP BY unit_price_currency
ORDER BY unit_price_currency;