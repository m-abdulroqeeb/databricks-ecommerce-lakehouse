# Databricks E-Commerce Lakehouse (Unity Catalog & Spark Declarative Pipelines)

[![LinkedIn](https://img.shields.io/badge/LinkedIn-0A66C2?style=for-the-badge&logo=linkedin&logoColor=white)](https://linkedin.com/in/muhammad-abdulroqeeb)
![Databricks](https://img.shields.io/badge/Databricks-FF3621?style=for-the-badge&logo=databricks&logoColor=white)
![Architecture](https://img.shields.io/badge/Architecture-Medallion%20%7C%20Star%20Schema-blue?style=for-the-badge)

An end-to-end Databricks Lakehouse pipeline ingesting multi-entity e-commerce CSV extracts into Unity Catalog (`ecommerce_lh`) via **Spark Declarative Pipelines**, standardizing data across Bronze and Silver, and serving a Star Schema with post-run reconciliation checks.

---

## 📌 Executive Summary & Problem Statement

Raw e-commerce extracts across daily order files and reference tables often arrive with inconsistent formatting, duplicates, and referential gaps. In this project:
- `order_items` spans 92 daily CSV files (`2025-08-01` to `2025-10-31`) with non-numeric quantities (e.g., `'Two'`), currency symbols (`$`, `,`), and percentage strings (`%`).
- Reference entities contain dirty keys, casing drift, duplicate rows, malformed dates (`dd-MM-yyyy`), negative week numbers, and unit suffixes/comma decimals (e.g., `305g`, `22,2`, `VOLT@`).
- Unmatched customer records exist upstream, so silently dropping them with an inner join would distort revenue reporting.

To address this, I implemented the **Medallion Architecture** (`01_bronze` ➔ `02_silver` ➔ `03_gold`) under Unity Catalog with explicit `EXPECT` constraints, `LEFT JOIN` audit flags, and a dedicated post-run reconciliation script.

---

## 🏗️ Data Architecture & Pipeline Design

![Spark Declarative Pipeline DAG](docs/pipeline_dag.png)

The pipeline is organized into three Unity Catalog schemas inside `ecommerce_lh`:

1. **Bronze Layer (`01_bronze`) — Incremental Ingestion & Lineage**
   - Streams CSV files from `/Volumes/ecommerce_lh/01_bronze/raw_sources/` (`brands`, `category`, `customers`, `date`, `order_items`, `products`) via `STREAM READ_FILES` with `INFERCOLUMNTYPES => false`.
   - Captures file-level lineage (`_metadata.file_path AS source_file`) for traceability.
2. **Silver Layer (`02_silver`) — Standardization & Quality Assurance**
   - Cleanses and deduplicates entities using streaming tables (`order_items`) and materialized views (`customers`, `products`, `brands`, `category`, `date`) with `QUALIFY ROW_NUMBER()`.
   - Applies safe casting, string/unit normalization, and declarative `EXPECT` data quality rules.
3. **Gold Layer (`03_gold`) — Dimensional Modeling & Auditability**
   - Materializes a **Star Schema** (`fact_order_items`, `dim_customer`, `dim_product`, `dim_date`) with derived financial amounts (`gross_amount`, `discount_amount`, `net_amount`, `tax_amount`, `total_amount`).
   - Preserves dimension-lookup audit flags (`is_missing_date_dim`, `is_missing_customer_dim`, `is_missing_product_dim`) and keeps monetary measures grouped by `unit_price_currency` (no FX conversion applied).

![Gold Star Schema ERD](docs/star_schema_erd.png)

---

## 📁 Repository Structure

```text
databricks-ecommerce-lakehouse/
├── 1_sdp_sql/
│   ├── 00_setup/
│   │   └── init_lakehouse.ipynb
│   ├── 01_exploration/
│   │   └── 01_exploring_the_data.ipynb
│   ├── 02_transformations/
│   │   ├── 01_bronze.sql
│   │   ├── 02_silver.sql
│   │   └── 03_gold.sql
│   └── 03_check/
│       └── reconciliation.sql
|__ datasets/
│   ├── brands/
│   ├── category/
│   ├── customers/
│   ├── date/
│   ├── order_items/
│   └── products/
├── docs/
│   ├── naming_conventions.md
│   ├── data_catalog.md
│   ├── star_schema_erd.png
│   ├── Integration_model.png
│   └── pipeline_dag.png
└── README.md
```

---

## 🚀 Quick Start: Pipeline Execution & Validation

Follow these steps to provision and run the lakehouse in Databricks:

### 1. Catalog, Schema & Volume Setup
Run `1_sdp_sql/00_setup/init_lakehouse.ipynb` to initialize `ecommerce_lh`, its `01_bronze` / `02_silver` / `03_gold` schemas, and the `raw_sources` volume, then land the CSV extracts under `/Volumes/ecommerce_lh/01_bronze/raw_sources/`.

### 2. Raw Profiling (Optional)
Run `1_sdp_sql/01_exploration/01_exploring_the_data.ipynb` to inspect schemas with `inferSchema => false`, file counts, and raw anomalies.

### 3. Pipeline Deployment & Refresh
Configure and run a Databricks Spark Declarative Pipeline over:
- `1_sdp_sql/02_transformations/01_bronze.sql`
- `1_sdp_sql/02_transformations/02_silver.sql`
- `1_sdp_sql/02_transformations/03_gold.sql`

### 4. Reconciliation & Quality Audit
Run `1_sdp_sql/03_check/reconciliation.sql` after refresh to validate:
- Layer-to-layer row counts across Bronze, Silver, and Gold.
- Primary-key and composite-grain uniqueness (`(order_id, item_sequence)`, `customer_id`, `product_id`, `date_key`).
- Orphan foreign-key baselines (documented baseline: 207 orphan customer rows across 102 distinct `customer_id`s and 121 orders) and currency-grouped financial totals.

---

## 📈 Key Deliverables & Engineering Decisions

- **Auditability Over Silent Drops:** Used `LEFT JOIN`s with `is_missing_*_dim` flags in `fact_order_items` so upstream customer gaps are tracked explicitly rather than silently removing revenue.
- **Currency-Safe Financials:** Retained `unit_price_currency` alongside derived line totals so rollups are never blended across currencies without FX rates.
- **Standards & Catalog Docs:** Documented naming rules and Gold-layer definitions in `docs/naming_conventions.md` and `docs/data_catalog.md`, plus integration context in `docs/Integration_model.png`.

---

## 👤 About the Author

**Muhammad Abdulroqeeb** — Aspiring Data Engineer with a background in Information & Communication Science. Focused on SQL, dimensional modeling, Lakehouse pipelines, and auditable data systems.

*License: Distributed under the MIT License.*
