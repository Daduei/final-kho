"""TPC-H pipeline: dlt loads staging, dbt builds the star schema, dbt tests it."""

import json
import os
from datetime import datetime
from pathlib import Path
from urllib.parse import quote
from urllib.request import Request, urlopen

from airflow.providers.standard.operators.bash import BashOperator
from airflow.sdk import DAG

# The checkout this file is in, so dlt and dbt run the same commit as the DAG.
REPO = Path(__file__).parents[2]


def alert_telegram(context):
    """Tell the group chat which task failed. Without a token (CI, other machines) do nothing."""
    token, chat_id = os.getenv("TELEGRAM_BOT_TOKEN"), os.getenv("TELEGRAM_CHAT_ID")
    if not (token and chat_id):
        return
    ti = context["ti"]
    text = (
        f"❌ DAG {ti.dag_id} bị lỗi\nTask: {ti.task_id}\nLượt chạy: {ti.run_id}\n"
        f"{os.environ['AIRFLOW_URL']}/dags/{ti.dag_id}/runs/{quote(ti.run_id, safe='')}"
    )
    request = Request(
        f"https://api.telegram.org/bot{token}/sendMessage",
        data=json.dumps({"chat_id": chat_id, "text": text}).encode(),
        headers={"Content-Type": "application/json"},
    )
    urlopen(request, timeout=10).close()


with DAG(
    "tpch_elt",
    schedule="@daily",
    start_date=datetime(2026, 12, 1),
    max_active_runs=1,  # every run rewrites the same tables
    # On the tasks, not the DAG: they run one after another, so a failed run sends one message.
    default_args={"on_failure_callback": alert_telegram},
):
    load = BashOperator(
        task_id="dlt_load_staging",
        bash_command=f"/opt/elt/bin/python {REPO}/ingest/load_staging.py",
    )
    transform = BashOperator(task_id="dbt_run", bash_command="dbt run", cwd=f"{REPO}/dbt")
    test = BashOperator(task_id="dbt_test", bash_command="dbt test", cwd=f"{REPO}/dbt")

    load >> transform >> test
