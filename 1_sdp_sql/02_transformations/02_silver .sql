-- ============================================================
-- Load Bronze Tables into Silver Layer                      ==
-- ============================================================
-- Silver Layer: order_items (cleaned & typed fact stream)   ==
-- ============================================================
-- STREAMING TABLE: order_items                              ==
-- ============================================================
USE CATALOG ecommerce_lh;
CREATE OR REFRESH STREAMING TABLE ecommerce_lh.02_silver.order_items (
    CONSTRAINT valid_keys EXPECT (order_id IS NOT NULL AND item_sequence IS NOT NULL) ON VIOLATION DROP ROW,
    CONSTRAINT non_negative_quantity EXPECT (quantity IS NULL OR quantity >= 0),
    CONSTRAINT non_negative_price EXPECT (unit_price IS NULL OR unit_price >= 0)
)
COMMENT 'Cleaned order_items stream with safe type casting and basic quality check expectations.'
AS SELECT
    TRY_CAST(dt AS DATE)                                                       AS order_date,
    TRY_CAST(order_ts AS TIMESTAMP)                                            AS order_timestamp,
    UPPER(TRIM(customer_id))                                                   AS customer_id,
    TRIM(order_id)                                                             AS order_id,
    TRY_CAST(item_seq AS INT)                                                  AS item_sequence,
    TRIM(product_id)                                                           AS product_id,

    -- Normalize non-numeric value before casting
    CASE
        WHEN LOWER(TRIM(quantity)) = 'two' THEN 2
        ELSE TRY_CAST(TRIM(quantity) AS INT)
    END                                                                        AS quantity,
    UPPER(TRIM(unit_price_currency))                                           AS unit_price_currency,

    -- Strip common currency formatting before casting
    TRY_CAST(REGEXP_REPLACE(TRIM(unit_price), '[$,]', '') AS DECIMAL(18, 2)) AS unit_price,
    TRY_CAST(REGEXP_REPLACE(TRIM(discount_pct), '%', '') AS DECIMAL(5, 2))    AS discount_pct,
    TRY_CAST(REGEXP_REPLACE(TRIM(tax_amount), '[$,]', '') AS DECIMAL(18, 2)) AS tax_amount,

    LOWER(TRIM(channel))                                                       AS channel,
    NULLIF(TRIM(coupon_code), '')                                              AS coupon_code,
    source_file
FROM STREAM ecommerce_lh.01_bronze.order_items;

-- ============================================================
-- Silver Layer: products (cleaned & typed dimension MV)     ==
-- ============================================================
-- MATERIALIZED VIEW: products                               ==
-- ============================================================

CREATE OR REFRESH MATERIALIZED VIEW ecommerce_lh.02_silver.products (
    CONSTRAINT valid_product_id EXPECT (product_id IS NOT NULL) ON VIOLATION DROP ROW,
    CONSTRAINT non_negative_rating_count EXPECT (rating_count IS NULL OR rating_count >= 0)
)
COMMENT 'Cleaned products dimension with normalized units, uppercase codes, and safe numeric casts.'
AS SELECT
    TRIM(product_id)                                               AS product_id,
    UPPER(TRIM(sku))                                               AS sku,
    NULLIF(UPPER(TRIM(category_code)), '')                         AS category_code,
    NULLIF(UPPER(TRIM(brand_code)), '')                            AS brand_code,
    NULLIF(INITCAP(TRIM(color)), '')                               AS color,
    TRIM(size)                                                     AS size,
    CASE
        WHEN LOWER(TRIM(material)) = 'coton'   THEN 'Cotton'
        WHEN LOWER(TRIM(material)) = 'ruber'   THEN 'Rubber'
        WHEN LOWER(TRIM(material)) = 'alumium' THEN 'Aluminum'
        ELSE NULLIF(INITCAP(TRIM(material)), '')
    END                                                            AS material,
    TRY_CAST(
        REGEXP_REPLACE(LOWER(TRIM(weight_grams)), 'g$', '')
        AS DECIMAL(10, 2)
    )                                                              AS weight_grams,
    TRY_CAST(REPLACE(TRIM(length_cm), ',', '.') AS DECIMAL(10, 2)) AS length_cm,
    TRY_CAST(TRIM(width_cm) AS DECIMAL(10, 2))                     AS width_cm,
    TRY_CAST(TRIM(height_cm) AS DECIMAL(10, 2))                    AS height_cm,
    TRY_CAST(TRIM(rating_count) AS INT)                            AS rating_count,
    source_file
FROM ecommerce_lh.01_bronze.products
QUALIFY ROW_NUMBER() OVER (
    PARTITION BY TRIM(product_id)
    ORDER BY source_file DESC
) = 1;

-- ============================================================
-- Silver Layer: customers (cleaned & typed dimension MV)    ==
-- ============================================================
-- MATERIALIZED VIEW: customers                              ==
-- ============================================================

CREATE OR REFRESH MATERIALIZED VIEW ecommerce_lh.02_silver.customers (
    CONSTRAINT valid_customer_id EXPECT (customer_id IS NOT NULL) ON VIOLATION DROP ROW
)
COMMENT 'Cleaned customer dimension with normalized IDs, phone formatting, and trimmed attributes.'
AS SELECT
    NULLIF(UPPER(TRIM(customer_id)), '')                           AS customer_id,
    NULLIF(REGEXP_REPLACE(TRIM(phone), r'\.0$', ''), '')           AS phone,
    NULLIF(UPPER(TRIM(country_code)), '')                          AS country_code,
    NULLIF(INITCAP(TRIM(country)), '')                             AS country,
    NULLIF(UPPER(TRIM(state)), '')                                 AS state,
    source_file
FROM ecommerce_lh.01_bronze.customers
QUALIFY ROW_NUMBER() OVER (
    PARTITION BY NULLIF(UPPER(TRIM(customer_id)), '')
    ORDER BY source_file DESC
) = 1;

-- ============================================================
-- Silver Layer: brands (cleaned & typed dimension MV)       ==
-- ============================================================
-- MATERIALIZED VIEW: brands                                 ==
-- ============================================================

CREATE OR REFRESH MATERIALIZED VIEW ecommerce_lh.02_silver.brands (
    CONSTRAINT valid_brand_code EXPECT (brand_code IS NOT NULL) ON VIOLATION DROP ROW
)
COMMENT 'Cleaned brands dimension with stripped key noise and standardized category codes.'
AS SELECT
    brand_code,
    brand_name,
    category_code,
    source_file
FROM (
    SELECT
        NULLIF(REGEXP_REPLACE(UPPER(TRIM(brand_code)), '[@*!]', ''), '') AS brand_code,
        NULLIF(TRIM(brand_name), '')                                     AS brand_name,
        CASE UPPER(TRIM(category_code))
            WHEN 'BOOKS'   THEN 'BKS'
            WHEN 'GROCERY' THEN 'GRCY'
            WHEN 'TOYS'    THEN 'TOY'
            ELSE NULLIF(UPPER(TRIM(category_code)), '')
        END                                                              AS category_code,
        source_file
    FROM ecommerce_lh.01_bronze.brands
)
QUALIFY ROW_NUMBER() OVER (
    PARTITION BY brand_code
    ORDER BY source_file DESC
) = 1;

-- ============================================================
-- Silver Layer: category (cleaned & typed dimension MV)     ==
-- ============================================================
-- MATERIALIZED VIEW: category                               ==
-- ============================================================

CREATE OR REFRESH MATERIALIZED VIEW ecommerce_lh.02_silver.category (
    CONSTRAINT valid_category_code EXPECT (category_code IS NOT NULL) ON VIOLATION DROP ROW
)
COMMENT 'Cleaned and deduplicated category dimension with standardized codes.'
AS SELECT
    NULLIF(UPPER(TRIM(category_code)), '') AS category_code,
    NULLIF(TRIM(category_name), '')        AS category_name,
    source_file
FROM ecommerce_lh.01_bronze.category
QUALIFY ROW_NUMBER() OVER (
    PARTITION BY NULLIF(UPPER(TRIM(category_code)), '')
    ORDER BY source_file DESC
) = 1;

-- ============================================================
-- Silver Layer: date (cleaned & typed dimension MV)         ==
-- ============================================================
-- MATERIALIZED VIEW: date                                   ==
-- ============================================================

CREATE OR REFRESH MATERIALIZED VIEW ecommerce_lh.02_silver.date (
    CONSTRAINT valid_date EXPECT (date_key IS NOT NULL) ON VIOLATION DROP ROW
)
COMMENT 'Cleaned and deduplicated date dimension (dd-MM-yyyy parsed to DATE).'
AS SELECT
    TO_DATE(TRIM(date), 'dd-MM-yyyy')         AS date_key,
    TRY_CAST(TRIM(year) AS INT)               AS year,
    INITCAP(TRIM(day_name))                   AS day_name,
    TRY_CAST(TRIM(quarter) AS INT)            AS quarter,
    ABS(TRY_CAST(TRIM(week_of_year) AS INT))  AS week_of_year,
    source_file
FROM ecommerce_lh.01_bronze.date
QUALIFY ROW_NUMBER() OVER (
    PARTITION BY TO_DATE(TRIM(date), 'dd-MM-yyyy')
    ORDER BY source_file DESC
) = 1;

