# Data Catalog — Gold Layer

## Overview
The Gold layer (`ecommerce_lh.03_gold`) represents business-ready data structured as a Star Schema, consisting of dimension and fact tables/views for Databricks AI/BI reporting and analytics. Monetary values are retained in local currency (`unit_price_currency`) with no FX conversion applied, and dimension joins use `LEFT JOIN`s with audit flags to preserve revenue reconciliation.

---

## 1. `ecommerce_lh.03_gold.fact_order_items`
**Purpose:** Stores order line-item transactional data linking to customer, product, and date dimensions for commercial and basket reporting.  
**Grain:** Composite key `(order_id, item_sequence)` — one row per line item in an order.  
**Known Data Quality Caveat:** Baseline of **207** orphan customer rows (**102** distinct `customer_id`s across **121** orders) where `is_missing_customer_dim = TRUE` due to upstream customer extract gaps.

| Column Name | Data Type | Description |
| :--- | :--- | :--- |
| `order_id` | `STRING` | Business identifier for the order (part of composite grain with `item_sequence`). |
| `item_sequence` | `INT` | Line-item sequence number within an order (part of composite grain with `order_id`). |
| `date_key` | `DATE` | Foreign key linking to `ecommerce_lh.03_gold.dim_date.date_key`. |
| `order_timestamp` | `TIMESTAMP` | Timestamp when the order occurred. |
| `customer_id` | `STRING` | Foreign key linking to `ecommerce_lh.03_gold.dim_customer.customer_id` (`LEFT JOIN`). |
| `product_id` | `STRING` | Foreign key linking to `ecommerce_lh.03_gold.dim_product.product_id` (`LEFT JOIN`). |
| `channel` | `STRING` | Sales/acquisition channel for the line item. |
| `coupon_code` | `STRING` | Promotional or discount coupon code applied, if any. |
| `unit_price_currency` | `STRING` | Local currency code for pricing/amounts; no FX conversion is applied (always group rollups by this column). |
| `discount` | `INT` | Discount rate/value associated with the line item. |
| `gross_amount` | `DECIMAL` | Gross line-item amount before discounts and tax, in `unit_price_currency`. |
| `discount_amount` | `DECIMAL` | Monetary discount applied to the line item, in `unit_price_currency`. |
| `net_amount` | `DECIMAL` | Net line-item amount after discounts and before tax, in `unit_price_currency`. |
| `tax_amount` | `DECIMAL` | Tax amount for the line item, in `unit_price_currency`. |
| `total_amount` | `DECIMAL` | Total line-item amount including tax, in `unit_price_currency`. |
| `is_missing_date_dim` | `BOOLEAN` | Audit flag indicating `date_key` did not match a row in `dim_date`. |
| `is_missing_customer_dim` | `BOOLEAN` | Audit flag indicating `customer_id` did not match a row in `dim_customer` (baseline: 207 rows). |
| `is_missing_product_dim` | `BOOLEAN` | Audit flag indicating `product_id` did not match a row in `dim_product`. |

---

## 2. `ecommerce_lh.03_gold.dim_customer`
**Purpose:** Stores cleaned customer profile and geographic attributes for segmentation and reporting.  
**Grain:** One row per `customer_id`.

| Column Name | Data Type | Description |
| :--- | :--- | :--- |
| `customer_id` | `STRING` | Primary/business identifier uniquely identifying each customer in the dimension. |
| `phone` | `STRING` | Standardized customer phone contact value. |
| `country_code` | `STRING` | Standardized country code for the customer. |
| `country` | `STRING` | Customer country name; BI reports should map unmatched fact rows to `Unknown / Unregistered`. |
| `state` | `STRING` | State, province, or region attribute from cleaned customer data. |

---

## 3. `ecommerce_lh.03_gold.dim_product`
**Purpose:** Stores product attributes denormalized with brand and category context for reporting.  
**Grain:** One row per `product_id`.

| Column Name | Data Type | Description |
| :--- | :--- | :--- |
| `product_id` | `STRING` | Primary/business identifier uniquely identifying each product in the dimension. |
| `sku` | `STRING` | Stock keeping unit identifier. |
| `brand_code` | `STRING` | Code identifying the product's brand. |
| `brand_name` | `STRING` | Denormalized brand name from `02_silver.brands`. |
| `category_code` | `STRING` | Code identifying the product's category. |
| `category_name` | `STRING` | Denormalized category name from `02_silver.category`. |
| `color` | `STRING` | Product color attribute. |
| `size` | `STRING` | Product size attribute. |
| `material` | `STRING` | Material composition of the product. |
| `length_cm` | `DECIMAL` | Product length in centimeters. |
| `width_cm` | `DECIMAL` | Product width in centimeters. |
| `weight_grams` | `DECIMAL` | Product weight in grams. |
| `rating_count` | `INT` | Count of customer ratings associated with the product. |

---

## 4. `ecommerce_lh.03_gold.dim_date`
**Purpose:** Calendar dimension supporting time-series filtering and aggregations across orders.  
**Grain:** One row per `date_key`.

| Column Name | Data Type | Description |
| :--- | :--- | :--- |
| `date_key` | `DATE` | Primary key calendar date linking to `fact_order_items.date_key`. |
| `year` | `INT` | Calendar year. |
| `day_name` | `STRING` | Name of the day of the week (e.g., `Monday`). |
| `quarter` | `INT` | Calendar quarter (`1`–`4`). |
| `week_of_year` | `INT` | Week number within the year. |
