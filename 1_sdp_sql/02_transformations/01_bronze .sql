-- Ingest Files into Bronze Tables
-- =================================================================
-- Incrementally Load raw brands from CSV                         ==
-- =================================================================
CREATE OR REFRESH STREAMING TABLE ecommerce_lh.01_bronze.brands
COMMENT 'Brands data streamed in from csv files.'
AS SELECT *,
    _metadata.file_path AS source_file
    FROM
    STREAM READ_FILES('/Volumes/ecommerce_lh/01_bronze/raw_sources/brands/*.csv', FORMAT => 'csv',
    HEADER => true, INFERCOLUMNTYPES => false);

-- =================================================================
-- Incrementally load raw category from CSV                       ==
-- ================================================================= 
CREATE OR REFRESH STREAMING TABLE ecommerce_lh.01_bronze.category
COMMENT 'Category data streamed in from csv files.'
AS SELECT *,
    _metadata.file_path AS source_file
    FROM
    STREAM READ_FILES('/Volumes/ecommerce_lh/01_bronze/raw_sources/category/*.csv', FORMAT => 'csv',
    HEADER => true, INFERCOLUMNTYPES => false);

-- =================================================================
-- Incrementally load raw customers from CSV                       ==
-- ================================================================= 
CREATE OR REFRESH STREAMING TABLE ecommerce_lh.01_bronze.customers
COMMENT 'Customers data streamed in from csv files.'
AS SELECT *,
    _metadata.file_path AS source_file
    FROM
    STREAM READ_FILES('/Volumes/ecommerce_lh/01_bronze/raw_sources/customers/*.csv', FORMAT => 'csv',
    HEADER => true, INFERCOLUMNTYPES => false);

-- =================================================================
-- Incrementally load raw date from CSV                       ==
-- ================================================================= 
CREATE OR REFRESH STREAMING TABLE ecommerce_lh.01_bronze.date
COMMENT 'Date data streamed in from csv files.'
AS SELECT *,
    _metadata.file_path AS source_file
    FROM
    STREAM READ_FILES('/Volumes/ecommerce_lh/01_bronze/raw_sources/date/*.csv', FORMAT => 'csv',
    HEADER => true, INFERCOLUMNTYPES => false);

-- =================================================================
-- Incrementally load order items from CSV                       ==
-- ================================================================= 
CREATE OR REFRESH STREAMING TABLE ecommerce_lh.01_bronze.order_items
COMMENT 'Order items data streamed in from csv files.'
AS SELECT *,
    _metadata.file_path AS source_file
    FROM
    STREAM READ_FILES('/Volumes/ecommerce_lh/01_bronze/raw_sources/order_items/*.csv', FORMAT => 'csv',
    HEADER => true, INFERCOLUMNTYPES => false);

-- =================================================================
-- Incrementally load raw products from CSV                       ==
-- ================================================================= 
CREATE OR REFRESH STREAMING TABLE ecommerce_lh.01_bronze.products
COMMENT 'Product data streamed in from csv files.'
AS SELECT *,
    _metadata.file_path AS source_file
    FROM
    STREAM READ_FILES('/Volumes/ecommerce_lh/01_bronze/raw_sources/products/*.csv', FORMAT => 'csv',
    HEADER => true, INFERCOLUMNTYPES => false);
