# Naming Conventions

This document outlines the naming conventions used across the Unity Catalog, schemas, tables, columns, audit flags, and repository files in the `ecommerce_lh` lakehouse project.

## General Principles

- **Naming style:** `snake_case`, with words separated by underscores.
- **Language:** English.
- **Reserved keywords:** Avoid SQL reserved keywords as object names (e.g., `order`, `group`, `select`).
- **Catalog scope:** Use fully qualified three-level names (`<catalog>.<schema>.<table>`) in production SQL, reconciliation checks, and documentation.

---

## Catalog & Schema Naming Conventions

### Catalog
One catalog per project domain, kept short and readable for SQL and AI/BI queries.

- **Pattern:** `<domain>_lh`
- **Example:** `ecommerce_lh`

### Schemas (Medallion Layers)
Schemas use numeric prefixes so they sort in pipeline execution order inside Unity Catalog.

- **Pattern:** `<nn>_<layer>`
- **Values:**
  - `01_bronze` — Raw ingested streaming tables
  - `02_silver` — Cleaned, standardized, and deduplicated materialized views
  - `03_gold` — Business-aligned star schema (dimensions and facts)

---

## Table Naming Conventions

### Bronze Layer (`01_bronze`)
Preserve the original source entity name without renaming so lineage back to raw extracts is obvious. (Because this project ingests from a single source extract rather than multiple ERP/CRM systems, no `<sourcesystem>_` prefix is used.)

- **Pattern:** `<entity>`
- **Examples:** `order_items`, `customers`, `products`, `brands`, `category`, `date`

### Silver Layer (`02_silver`)
Same entity name as Bronze so table-to-table comparisons and row-count reconciliation remain straightforward.

- **Pattern:** `<entity>`
- **Examples:** `order_items`, `customers`, `products`, `brands`, `category`, `date`

### Gold Layer (`03_gold`)
Use meaningful, business-aligned names starting with a dimensional-modeling role prefix (`dim_` or `fact_`). Dimension names are singular to match the row grain (one row = one entity).

- **Pattern:** `<category>_<entity>`
  - `dim` — Dimension table
  - `fact` — Fact table
- **Tables:**
  - `dim_customer` — Customer dimension (one row per customer)
  - `dim_product` — Product dimension enriched with `brand_name` and `category_name`
  - `dim_date` — Calendar date dimension (one row per day)
  - `fact_order_items` — Order line-item fact table (grain: `order_id`, `item_sequence`)

---

## Column Naming Conventions

### Keys & Grain
- **Natural / Business Keys (`_id`):** Primary and foreign keys sourced from upstream entities use the `<entity>_id` suffix (e.g., `order_id`, `customer_id`, `product_id`).
- **Date Key (`date_key`):** The `DATE` primary/foreign key linking `fact_order_items` to `dim_date`.
- **Composite Grain:** Fact tables without a single surrogate key document their uniqueness grain explicitly (e.g., `(order_id, item_sequence)` on `fact_order_items`).

### Monetary Measures & Currency
- **Amounts (`_amount`):** All monetary columns use the `_amount` suffix (e.g., `gross_amount`, `discount_amount`, `net_amount`, `tax_amount`, `total_amount`).
- **Currency Context:** Retain `unit_price_currency` alongside measures; no FX conversion is applied, so aggregations must always be grouped by `unit_price_currency`.

### Data Quality & Audit Flags
- **Boolean flags (`is_` prefix):** Row-level integrity flags use `is_missing_<dim>_dim` to flag unmatched `LEFT JOIN` lookups without dropping revenue rows.
  - Examples: `is_missing_date_dim`, `is_missing_customer_dim`, `is_missing_product_dim`
- **Technical / Lineage Metadata:** Keep system-generated lineage fields clearly labeled (e.g., `source_file` for file-origin debugging, or `dwh_` prefixed columns if audit timestamps are added in future versions).

---

## Pipeline Objects, Checks & Repository Files

Pipeline code is organized by implementation track (currently SQL Declarative Pipeline / Lakeflow SQL under `1_sdp_sql/`) and workflow stage rather than top-level medallion folders:

- **Pipeline root:** `1_sdp_sql/` (reserved for future parallel tracks, e.g., `2_pyspark/`).
- **Exploration:** `1_sdp_sql/01_exploration/` — profiling notebooks in `snake_case` (e.g., `01_exploring_the_data`).
- **Transformations:** `1_sdp_sql/02_transformations/` — layer scripts prefixed by execution order (`01_bronze.sql`, `02_silver.sql`, `03_gold.sql`).
- **Post-run audits:** `1_sdp_sql/03_check/` — reconciliation and data quality SQL scripts (e.g., `reconciliation.sql`; singular `check` is an intentional repo exception).
- **Documentation & diagrams:** `docs/` — `snake_case` specs and exports (`naming_conventions.md`, `data_catalog.md`, `star_schema_erd.drawio`, `star_schema_erd.png`).

