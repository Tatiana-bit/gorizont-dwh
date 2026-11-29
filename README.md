# DWH и ELT-пайплайн для розничной сети «Горизонт»

## 1. Архитектура решения

```mermaid
flowchart LR
    subgraph Sources ["Источники данных"]
        CSV["sales_YYYYMMDD.csv<br/>(Кассы)"]
        PG["loyalty_db<br/>(PostgreSQL)"]
        JSON["hr.json<br/>(ERP API)"]
    end

    subgraph Airflow ["Apache Airflow (ELT T+1)"]
        EL1["el_sales_csv"]
        EL2["el_loyalty_pg"]
        EL3["el_hr_json"]
        DBT_RUN["dbt run"]
        DBT_TEST["dbt test"]
    end

    subgraph DWH ["PostgreSQL DWH"]
        STG["Staging (stg)<br/>Хранение: 30 дней"]
        CORE["Core / Data Vault 2.0 (core)<br/>Hubs, Links, Satellites (SCD2)"]
        MARTS["Marts / Star Schema (marts)<br/>dim_*, fct_sales_daily"]
    end

    BI["Metabase BI"]

    CSV --> EL1
    PG --> EL2
    JSON --> EL3
    EL1 & EL2 & EL3 --> STG
    STG --> DBT_RUN --> CORE --> MARTS
    MARTS --> DBT_TEST
    MARTS --> BI
```

### Обоснование выбора инструментов
* **СУБД (PostgreSQL 15):** Обеспечивает ACID-транзакционность, надёжную работу `ON CONFLICT` / `MERGE` для инкрементальной загрузки Data Vault и поддержку оконных функций.
* **Оркестрация (Apache Airflow):** Позволяет организовать параллельное извлечение данных из 3 разнородных источников за `execution_date - 1 day` с логированием пропусков при отсутствии файлов.
* **Трансформация и Data Quality (dbt):** Версионирование SQL-моделей, встроенные тесты качества (`unique`, `not_null`, `relationships`, `accepted_values`, `dbt_utils`) и автоматическая генерация Data Lineage.
* **BI (Metabase):** Быстрое подключение к витринам `marts` и построение управленческих дашбордов.

*(Примечание: модель `hub_customer` в слое `core` соответствует сущности `HUB_CLIENT` из спецификации DDS).*

## 2. Глоссарий терминов
* **Средний чек (`avg_transaction_amount`):** Отношение общей суммы выручки по всем уникальным чекам, содержащим анализируемый товар за выбранный день в конкретном магазине, к количеству таких уникальных чеков:
  $$\text{Средний чек} = \frac{\sum \text{Общая сумма чека}}{\text{Количество уникальных чеков}}$$
* **Сопоставимые продажи (LFL — Like-for-Like продажи):** Сравнение выручки магазинов за два аналогичных периода времени, при котором из расчёта исключаются магазины, открытые или закрытые в течение сравниваемых периодов.

## 3. Политика хранения данных (Data Retention Policy)
* **Staging (`stg`):** **30 календарных дней** — достаточно для разбора инцидентов и перезапуска пайплайнов без перегрузки хранилища.
* **Core (`core`):** **Бессрочно** с сохранением полной историчности изменений атрибутов по принципу **SCD Type 2** (новые версии атрибутов записываются в сателлиты с новой меткой `load_date` без перезаписи истории).
* **Marts (`marts`):** **5 лет** согласно регламенту финансовой и управленческой отчётности.

## 4. Визуализация и Data Lineage

### Граф зависимостей (dbt docs)
![Data Lineage](docs/lineage.png)

### BI-дашборд (Metabase)
![BI Dashboard](docs/dashboard.png)
