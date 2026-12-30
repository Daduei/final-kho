FROM apache/airflow:3.4.1-python3.12
# dlt and dbt live in their own venv so their pins never clash with Airflow's.
USER root
RUN install -d -o airflow -g root /opt/elt
USER airflow
COPY requirements.txt /tmp/requirements.txt
RUN uv venv /opt/elt && uv pip install --no-cache --python /opt/elt/bin/python -r /tmp/requirements.txt
ENV PATH=$PATH:/opt/elt/bin
