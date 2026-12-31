-- 03_gold/dim_customer.sql
CREATE OR REFRESH MATERIALIZED VIEW ecommerce_lh.03_gold.dim_customer
COMMENT 'Gold customer dimension (Type 1 current state).'
AS
SELECT
  customer_id,
  phone,
  country_code,
  country,
  state
FROM ecommerce_lh.02_silver.customers;

-- 03_gold/dim_product.sql
CREATE OR REFRESH MATERIALIZED VIEW ecommerce_lh.03_gold.dim_product
COMMENT 'Gold denormalized product dimension integrating brands and category.'
AS
SELECT
  p.product_id,
  p.sku,
  p.brand_code,
  b.brand_name,
  p.category_code,
  c.category_name,
  p.color,
  p.size,
  p.material,
  p.length_cm,
  p.width_cm,
  p.height_cm,
  p.weight_grams,
  p.rating_count
FROM ecommerce_lh.02_silver.products p
LEFT JOIN ecommerce_lh.02_silver.brands b
  ON p.brand_code = b.brand_code
LEFT JOIN ecommerce_lh.02_silver.category c
  ON p.category_code = c.category_code;

-- 03_gold/dim_date.sql
CREATE OR REFRESH MATERIALIZED VIEW ecommerce_lh.03_gold.dim_date
COMMENT 'Gold calendar date dimension keyed directly on DATE.'
AS
SELECT
  date_key,
  year,
  day_name,
  quarter,
  week_of_year
FROM ecommerce_lh.02_silver.date;

-- 03_gold/fact_order_items.sql
CREATE OR REFRESH MATERIALIZED VIEW ecommerce_lh.03_gold.fact_order_items (
    CONSTRAINT valid_fact_grain EXPECT (order_id IS NOT NULL AND item_sequence IS NOT NULL) ON VIOLATION DROP ROW,
    CONSTRAINT valid_date_key EXPECT (date_key IS NOT NULL),
    CONSTRAINT non_negative_total EXPECT (total_amount IS NULL OR total_amount >= 0)
)
COMMENT 'Gold order item fact table at (order_id, item_sequence) grain with derived line amounts and dimension FKs.'
AS
WITH src AS (
    SELECT
        order_date,
        order_timestamp,
        customer_id,
        order_id,
        item_sequence,
        product_id,
        quantity,
        unit_price_currency,
        unit_price,
        discount_pct,
        tax_amount,
        channel,
        coupon_code,
        source_file
    FROM ecommerce_lh.02_silver.order_items
    QUALIFY ROW_NUMBER() OVER (
        PARTITION BY order_id, item_sequence
        ORDER BY order_timestamp DESC, source_file DESC
    ) = 1
)
SELECT
    s.order_id,
    s.item_sequence,
    s.order_date                                                                          AS date_key,
    s.order_timestamp,
    s.customer_id,
    s.product_id,
    s.channel,
    s.coupon_code,
    s.unit_price_currency,
    s.quantity,
    s.unit_price,
    s.discount_pct,
    CAST(COALESCE(s.quantity, 0) * COALESCE(s.unit_price, 0) AS DECIMAL(18, 2))           AS gross_amount,
    CAST(
        COALESCE(s.quantity, 0) * COALESCE(s.unit_price, 0) * (COALESCE(s.discount_pct, 0) / 100.0)
        AS DECIMAL(18, 2)
    )                                                                                     AS discount_amount,
    CAST(
        (COALESCE(s.quantity, 0) * COALESCE(s.unit_price, 0))
        * (1 - (COALESCE(s.discount_pct, 0) / 100.0))
        AS DECIMAL(18, 2)
    )                                                                                     AS net_amount,
    CAST(COALESCE(s.tax_amount, 0) AS DECIMAL(18, 2))                                     AS tax_amount,
    CAST(
        (COALESCE(s.quantity, 0) * COALESCE(s.unit_price, 0))
        * (1 - (COALESCE(s.discount_pct, 0) / 100.0))
        + COALESCE(s.tax_amount, 0)
        AS DECIMAL(18, 2)
    )                                                                                     AS total_amount,
    CASE WHEN d.date_key IS NULL THEN TRUE ELSE FALSE END                                 AS is_missing_date_dim,
    CASE WHEN c.customer_id IS NULL THEN TRUE ELSE FALSE END                              AS is_missing_customer_dim,
    CASE WHEN p.product_id IS NULL THEN TRUE ELSE FALSE END                               AS is_missing_product_dim,
    s.source_file
FROM src s
LEFT JOIN ecommerce_lh.03_gold.dim_date d
    ON s.order_date = d.date_key
LEFT JOIN ecommerce_lh.03_gold.dim_customer c
    ON s.customer_id = c.customer_id
LEFT JOIN ecommerce_lh.03_gold.dim_product p
    ON s.product_id = p.product_id;




