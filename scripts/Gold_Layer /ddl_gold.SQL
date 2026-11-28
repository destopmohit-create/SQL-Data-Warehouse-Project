/*
================================================================================
DDL Script: Build Gold Layer Views
================================================================================

Script Purpose:
    This script creates the Gold Layer views in the Data Warehouse.
    The Gold Layer contains the final Fact and Dimension views organized
    using a Star Schema model.

    These views combine and transform data from the Silver Layer to provide
    structured, enriched, and business-ready information for analysis.

Usage:
    - Provides Fact and Dimension views for analytical queries.
    - Supports business reporting and data analysis.
    - Allows users to access consolidated data from the Silver Layer.

================================================================================
*/
USE DataWarehouse;
GO

-- ======================================================
-- DROP EXISTING VIEWS
-- ======================================================

-- Drop fact view first because it depends on dimension views

IF OBJECT_ID('gold.fact_Sales','V') IS NOT NULL
    DROP VIEW gold.fact_Sales;
GO

IF OBJECT_ID('gold.dim_Customers','V') IS NOT NULL
    DROP VIEW gold.dim_Customers;
GO

IF OBJECT_ID('gold.dim_product','V') IS NOT NULL
    DROP VIEW gold.dim_product;
GO


-- ======================================================
-- DIMENSION: CUSTOMERS
-- ======================================================

CREATE VIEW gold.dim_Customers AS
SELECT
    ROW_NUMBER() OVER(ORDER BY cst_id) AS Customer_key,
    ci.cst_id AS Customer_id,
    ci.cst_key AS Customer_Number,
    ci.cst_firstname AS First_name,
    ci.cst_lastname AS Last_name,
    la.cntry AS Country,
    ci.cst_martial_status AS Martial_Status,

    CASE
        WHEN ci.cst_gndr != 'n/a' THEN ci.cst_gndr
        ELSE COALESCE(ca.gen,'n/a')
    END AS Gender,

    ca.bdate AS BirthDate,
    ci.cst_create_date AS Create_Date

FROM silver.crm_cust_info ci

LEFT JOIN silver.erp_cust_az12 ca
    ON ci.cst_key = ca.cid

LEFT JOIN silver.erp_loc_a101 la
    ON ci.cst_key = la.cid;
GO


-- ======================================================
-- DIMENSION: PRODUCTS
-- ======================================================

CREATE VIEW gold.dim_product AS
SELECT
    ROW_NUMBER() OVER(ORDER BY pn.prd_start_dt,pn.prd_key) AS Product_key,
    pn.prd_id AS Product_id,
    pn.prd_key AS Product_number,
    pn.prd_name AS Product_name,
    pn.cat_id AS Category_id,
    pc.cat AS Category,
    pc.subcat AS Subcategory,
    pc.maintaince AS Maintaince,
    pn.prd_cost AS Cost,
    pn.prd_line AS Product_line,
    pn.prd_start_dt AS Start_date

FROM silver.crm_prd_info pn

LEFT JOIN silver.erp_pax_cat_g1v2 pc
    ON pn.cat_id = pc.id

WHERE prd_end_dt IS NULL;
GO


-- ======================================================
-- FACT: SALES
-- ======================================================

CREATE VIEW gold.fact_Sales AS
SELECT
    sd.sls_ord_num AS Order_number,
    pr.Product_key AS Product_key,
    cu.Customer_key AS Customer_key,
    sd.sls_order_dt AS Order_date,
    sd.sls_ship_dt AS Ship_date,
    sd.sls_due_dt AS Due_date,
    sd.sls_sales AS Sales,
    sd.sls_quantity AS Quantity,
    sd.sls_price AS Price

FROM silver.crm_sales_details sd

LEFT JOIN gold.dim_product pr
    ON sd.sls_prd_key = pr.Product_number

LEFT JOIN gold.dim_Customers cu
    ON sd.sls_cust_id = cu.Customer_id;
GO
