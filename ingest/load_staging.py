"""Copy every TPC-H table into the warehouse's staging schema."""

import os
import sys
import tempfile

import dlt
import sqlalchemy as sa
from dlt.sources.sql_database import sql_database

engine = sa.create_engine(os.environ["SOURCE_URL"])
source = sql_database(engine, backend="pyarrow")

# A fresh working directory per run: dlt would otherwise resume a failed load instead of reading the source again.
with tempfile.TemporaryDirectory() as workdir:
    pipeline = dlt.pipeline(
        "tpch",
        pipelines_dir=workdir,
        destination=dlt.destinations.postgres(
            credentials={
                "host": os.environ["DW_HOST"],
                "port": int(os.environ["DW_PORT"]),
                "username": "postgres",
                "password": os.environ["DW_PASSWORD"],
                "database": "dw",
            }
        ),
        dataset_name="staging",
    )
    # shortcut: reloads everything each run, load orders and lineitem by date once the source keeps growing
    print(pipeline.run(source, write_disposition="replace", loader_file_format="csv"))
    loaded = dict(pipeline.dataset().row_counts().fetchall())

with engine.connect() as conn:
    expected = {t: conn.scalar(sa.text(f"select count(*) from {t}")) for t in source.resources}

print("rows in source:", expected)
if loaded != expected:
    sys.exit(f"staging does not match the source: {loaded}")
