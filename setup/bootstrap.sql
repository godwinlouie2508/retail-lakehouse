-- One-time setup. Run in the Databricks SQL editor.
-- If CREATE CATALOG fails with a storage error, create retail_dev and retail_prod in
-- Catalog Explorer (Create > Catalog, default storage), then run the remaining statements.
CREATE CATALOG IF NOT EXISTS retail_dev;
CREATE CATALOG IF NOT EXISTS retail_prod;

CREATE SCHEMA IF NOT EXISTS retail_dev.landing;
CREATE SCHEMA IF NOT EXISTS retail_dev.bronze;
CREATE SCHEMA IF NOT EXISTS retail_prod.landing;
CREATE SCHEMA IF NOT EXISTS retail_prod.bronze;

CREATE VOLUME IF NOT EXISTS retail_dev.landing.files;
CREATE VOLUME IF NOT EXISTS retail_dev.landing.checkpoints;
CREATE VOLUME IF NOT EXISTS retail_prod.landing.files;
CREATE VOLUME IF NOT EXISTS retail_prod.landing.checkpoints;
