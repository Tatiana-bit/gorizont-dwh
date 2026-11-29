import os
import json
import logging
import pandas as pd
from datetime import datetime, timedelta
from airflow import DAG
from airflow.operators.python import PythonOperator
from airflow.operators.bash import BashOperator
from airflow.providers.postgres.hooks.postgres import PostgresHook

default_args = {
    'owner': 'data_engineer',
    'depends_on_past': False,
    'retries': 1,
    'retry_delay': timedelta(minutes=5),
}

def extract_load_sales(**context):
    target_date = (context['logical_date'] - timedelta(days=1)).strftime('%Y%m%d')
    load_dt = (context['logical_date'] - timedelta(days=1)).strftime('%Y-%m-%d')
    file_path = f"/opt/airflow/data/sales_{target_date}.csv"

    # Обработка отсутствия файла: логируем пропуск, не падаем
    if not os.path.exists(file_path):
        logging.warning(f"Файл {file_path} не найден. Пропуск загрузки продаж за {load_dt}.")
        return

    df = pd.read_csv(file_path)
    if df.empty:
        logging.warning(f"Файл {file_path} пуст.")
        return

    pg_hook = PostgresHook(postgres_conn_id='dwh_postgres')
    conn = pg_hook.get_conn()
    cur = conn.cursor()

    insert_sql = """
        INSERT INTO stg.sales (transaction_id, product_id, amount, quantity, store_id, datetime, load_date)
        VALUES (%s, %s, %s, %s, %s, %s, %s)
        ON CONFLICT (transaction_id, product_id, datetime) DO UPDATE SET
            amount = EXCLUDED.amount,
            quantity = EXCLUDED.quantity,
            store_id = EXCLUDED.store_id,
            load_date = EXCLUDED.load_date;
    """
    records = [
        (row['transaction_id'], row['product_id'], row['amount'], row['quantity'], row['store_id'], row['datetime'], load_dt)
        for _, row in df.iterrows()
    ]
    cur.executemany(insert_sql, records)
    conn.commit()
    cur.close()
    conn.close()
    logging.info(f"Загружено {len(records)} строк из {file_path}")

def extract_load_loyalty(**context):
    load_dt = (context['logical_date'] - timedelta(days=1)).strftime('%Y-%m-%d')
    pg_hook = PostgresHook(postgres_conn_id='dwh_postgres')
    conn = pg_hook.get_conn()
    cur = conn.cursor()

    cur.execute("""
        INSERT INTO stg.loyalty_clients (client_id, full_name, birth_date, phone, email, registration_date, load_date)
        SELECT client_id, full_name, birth_date, phone, email, registration_date, %s::date
        FROM loyalty_src.clients
        WHERE registration_date = %s::date
        ON CONFLICT (client_id) DO UPDATE SET
            full_name = EXCLUDED.full_name,
            phone = EXCLUDED.phone,
            email = EXCLUDED.email,
            load_date = EXCLUDED.load_date;
    """, (load_dt, load_dt))

    cur.execute("""
        INSERT INTO stg.loyalty_cards (card_id, client_id, card_number, issue_date, status, load_date)
        SELECT card_id, client_id, card_number, issue_date, status, %s::date
        FROM loyalty_src.cards
        WHERE issue_date = %s::date
        ON CONFLICT (card_id) DO UPDATE SET
            status = EXCLUDED.status,
            load_date = EXCLUDED.load_date;
    """, (load_dt, load_dt))

    cur.execute("""
        INSERT INTO stg.loyalty_transactions (loyalty_transaction_id, card_id, points, transaction_date, store_id, source_transaction_id, load_date)
        SELECT loyalty_transaction_id, card_id, points, transaction_date, store_id, source_transaction_id, %s::date
        FROM loyalty_src.transactions
        WHERE DATE(transaction_date) = %s::date
        ON CONFLICT (loyalty_transaction_id) DO UPDATE SET
            points = EXCLUDED.points,
            load_date = EXCLUDED.load_date;
    """, (load_dt, load_dt))

    conn.commit()
    cur.close()
    conn.close()
    logging.info(f"Инкремент loyalty_db за {load_dt} успешно загружен.")

def extract_load_hr(**context):
    load_dt = (context['logical_date'] - timedelta(days=1)).strftime('%Y-%m-%d')
    file_path = "/opt/airflow/data/hr.json"

    if not os.path.exists(file_path):
        logging.warning(f"Файл {file_path} не найден. Пропуск загрузки HR.")
        return

    with open(file_path, 'r', encoding='utf-8') as f:
        data = json.load(f)

    if not data:
        logging.warning("Файл hr.json пуст.")
        return

    pg_hook = PostgresHook(postgres_conn_id='dwh_postgres')
    conn = pg_hook.get_conn()
    cur = conn.cursor()

    insert_sql = """
        INSERT INTO stg.hr (employee_id, full_name, position, store_id, hire_date, termination_date, load_date)
        VALUES (%s, %s, %s, %s, %s, %s, %s)
        ON CONFLICT (employee_id, load_date) DO UPDATE SET
            position = EXCLUDED.position,
            store_id = EXCLUDED.store_id,
            termination_date = EXCLUDED.termination_date;
    """
    records = [
        (item['employee_id'], item['full_name'], item['position'], item['store_id'], item['hire_date'], item.get('termination_date'), load_dt)
        for item in data
    ]
    cur.executemany(insert_sql, records)
    conn.commit()
    cur.close()
    conn.close()
    logging.info(f"Загружено {len(records)} записей сотрудников за {load_dt}.")

with DAG(
    dag_id='gorizont_elt_pipeline',
    default_args=default_args,
    description='Ежедневный ELT пайплайн сети Горизонт (T+1)',
    schedule_interval='0 3 * * *',
    start_date=datetime(2026, 1, 1),
    catchup=False,
) as dag:

    el_sales = PythonOperator(task_id='el_sales_csv', python_callable=extract_load_sales)
    el_loyalty = PythonOperator(task_id='el_loyalty_pg', python_callable=extract_load_loyalty)
    el_hr = PythonOperator(task_id='el_hr_json', python_callable=extract_load_hr)

    dbt_transform = BashOperator(
        task_id='dbt_run_models',
        bash_command='cd /opt/airflow/dbt_gorizont && dbt deps --profiles-dir . && dbt run --profiles-dir .'
    )

    dbt_test = BashOperator(
        task_id='dbt_test_dq',
        bash_command='cd /opt/airflow/dbt_gorizont && dbt test --profiles-dir .'
    )

    [el_sales, el_loyalty, el_hr] >> dbt_transform >> dbt_test
