# Runbook

Failure emails go to the user who deployed the job. Start with the failed task in
Jobs & Pipelines > `retail_pipeline`.

| Symptom | Likely cause | Action |
|---|---|---|
| `ingest_bronze` fails: volume or schema not found | Bootstrap not run | Run `setup/bootstrap.sql` |
| `dbt_build` fails on a test | Bad data or a logic error | Open the task log, query the failing rows, fix by pull request |
| `dbt_build` reports a contract error | Gold column type changed | Update the model or its contract in `_gold.yml` |
| Compute unavailable | Free Edition quota used up | Wait for the reset, then repair the run |
| CI or CD gets 401 or 403 | Token expired | Create a token and update both environment secrets |
| Job does not start after an upload | Same file path as before, or trigger paused | Use a new file name, or run the job by hand |

## Rerun
Use **Repair run** to rerun failed tasks. Every step is safe to repeat.

## Roll back code
Revert the commit through a pull request. CD deploys the earlier version. Data already merged into
silver stays; rebuild it if the bad code changed values.

## Rebuild silver and gold from bronze
With the variables from `.env.example` set, from `transform/`:

```shell
dbt build --target prod --full-refresh --exclude-resource-type unit_test
```

Snapshots are not reset by a full refresh, so customer history is kept.

## Reload one entity into bronze
This reads every landed file for that entity again. Delete the folder
`/Volumes/<catalog>/landing/checkpoints/bronze_<entity>`, truncate `<catalog>.bronze.<entity>`,
then run the job.

## Investigate rejected rows
```sql
select * from retail_prod.silver.slv_quarantine order by _ingested_at desc;
```
Correct the data at the source and land it as a new file. Quarantined rows stay as a record.
