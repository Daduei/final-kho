"""TPC-H pipeline: dlt loads staging, dbt builds the star schema, dbt tests it."""

from datetime import datetime

from airflow.providers.standard.operators.bash import BashOperator
from airflow.sdk import DAG

with DAG(
    "tpch_elt",
    schedule="@daily",
    start_date=datetime(2026, 12, 1),
    max_active_runs=1,  # every run rewrites the same tables
):
    load = BashOperator(
        task_id="dlt_load_staging",
        bash_command="/opt/elt/bin/python /opt/airflow/ingest/load_staging.py",
    )
    transform = BashOperator(task_id="dbt_run", bash_command="dbt run")
    test = BashOperator(task_id="dbt_test", bash_command="dbt test")

    load >> transform >> test
