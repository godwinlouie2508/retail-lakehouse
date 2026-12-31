# Retail lakehouse

An automated retail data pipeline on Databricks Free Edition, dbt Core and GitHub Actions.

```text
Pull request  -> CI: lint, parse, build changed models in a temporary schema
Merge to main -> CD: deploy and run in dev, then prod (with approval)

CSV files -> Unity Catalog volume -> Databricks job (starts when files arrive)
                                      1. Auto Loader  -> bronze
                                      2. dbt build    -> silver -> gold, with tests
                                      3. Refresh the AI/BI dashboard
```

GitHub Actions tests and deploys the code. The Databricks job runs the data.

| Path | Contents |
|---|---|
| `databricks.yml`, `resources/` | Bundle: job and dashboard for dev and prod |
| `src/ingestion/` | Auto Loader ingestion to bronze |
| `transform/` | dbt project |
| `dashboards/` | Dashboard definition |
| `data/` | Two synthetic batches with deliberate defects |
| `.github/workflows/` | CI, CI cleanup, CD, and a workflow that lands sample files |
| `docs/runbook.md` | What to do when something fails |

## Setup

You need a Databricks Free Edition workspace, the GitHub CLI and Git.

1. **Create catalogs and volumes.** Run `setup/bootstrap.sql` in the Databricks SQL editor.
2. **Collect three values** from Databricks:
   - workspace URL, such as `https://dbc-123.cloud.databricks.com`
   - warehouse ID, from SQL Warehouses > your warehouse > Overview
   - a personal access token with a short lifetime, from Settings > Developer
3. **Create the GitHub repository** without pushing yet:

   ```shell
   git add .
   git commit -m "Initial commit"
   gh repo create retail-lakehouse --public --source .
   ```

4. **Add variables, environments and secrets.** The secret commands prompt for the token.

   ```shell
   gh variable set DATABRICKS_HOST --body "https://your-workspace-url"
   gh variable set DATABRICKS_WAREHOUSE_ID --body "your-warehouse-id"
   gh api -X PUT "repos/{owner}/{repo}/environments/dev"
   gh api -X PUT "repos/{owner}/{repo}/environments/prod"
   gh secret set DATABRICKS_TOKEN --env dev
   gh secret set DATABRICKS_TOKEN --env prod
   ```

5. **Add the approval step.** In Settings > Environments > prod, add yourself as a required
   reviewer. On GitHub's free plan this needs a public repository.
6. **Push.** `git push -u origin main` starts CD. The first run builds empty tables.
7. **Protect `main`.** In Settings > Rules, require a pull request and these checks:
   `Lint, unit tests, dbt parse` and `Build changed models on Databricks`.
8. **Load data.** Run the *Land sample data* workflow with `batch_01`, once for `dev` and once
   for `prod`. Prod starts by itself; triggers are paused in dev, so run the job there by hand.

## Demo

1. Open the prod dashboard and note revenue and rejected rows.
2. Run *Land sample data* with `prod` and `batch_02`. The job starts about a minute after the
   upload ends. October and November appear, and eight customers gain a history row.
3. Open a pull request that breaks a model, for example by removing the `qualify` clause from
   `slv_customers.sql`. CI fails on the unit test and the merge is blocked.

## Design decisions

- **Bronze is all strings.** Bad values reach the warehouse, where dbt quarantines them in
  `slv_quarantine` with a reason instead of dropping them silently.
- **Reruns are safe.** Auto Loader loads each file once. Silver merges on business keys and never
  replaces a row with an older version.
- **Customer history is kept.** `dim_customers` is SCD type 2, and facts join to the version valid
  when the order was placed.
- **Gold has enforced contracts,** so a changed column type fails the build, not the dashboard.
- **Known warnings.** Two relationship tests warn on the sample data: two order lines belong to a
  quarantined order, and one line has an unknown product.

## Local development

```shell
python -m venv .venv
.venv\Scripts\activate
pip install -r requirements-dev.txt
cd transform
dbt deps
dbt build
```

Set the variables in `.env.example` first; dbt does not read `.env` files by itself. The default
`local` target writes to your own schema, `retail_dev.dbt_<DBT_USER>`.

## Limits of this setup

- Free Edition is for non-commercial use, has no SLA, and stops compute when the quota runs out.
- CI and CD use a personal access token. In a paid workspace, use service principals with GitHub
  OIDC and no stored secrets.
- Dev and prod are separate catalogs in one workspace, owned by one user. A company would normally
  separate workspaces and restrict access by group.
