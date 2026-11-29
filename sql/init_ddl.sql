CREATE SCHEMA IF NOT EXISTS loyalty_src;
CREATE SCHEMA IF NOT EXISTS stg;
CREATE SCHEMA IF NOT EXISTS core;
CREATE SCHEMA IF NOT EXISTS marts;

CREATE TABLE IF NOT EXISTS loyalty_src.clients (
    client_id INTEGER PRIMARY KEY,
    full_name VARCHAR(255),
    birth_date DATE,
    phone VARCHAR(20),
    email VARCHAR(255),
    registration_date DATE
);

CREATE TABLE IF NOT EXISTS loyalty_src.cards (
    card_id INTEGER PRIMARY KEY,
    client_id INTEGER REFERENCES loyalty_src.clients(client_id),
    card_number VARCHAR(50),
    issue_date DATE,
    status VARCHAR(20)
);

CREATE TABLE IF NOT EXISTS loyalty_src.transactions (
    loyalty_transaction_id INTEGER PRIMARY KEY,
    card_id INTEGER REFERENCES loyalty_src.cards(card_id),
    points INTEGER,
    transaction_date TIMESTAMP,
    store_id VARCHAR(50),
    source_transaction_id VARCHAR(100)
);

CREATE TABLE IF NOT EXISTS stg.sales (
    transaction_id VARCHAR(100),
    product_id VARCHAR(50),
    amount NUMERIC(10,2),
    quantity NUMERIC(10,3),
    store_id VARCHAR(50),
    datetime TIMESTAMP,
    load_date DATE,
    CONSTRAINT uq_stg_sales UNIQUE (transaction_id, product_id, datetime)
);

CREATE TABLE IF NOT EXISTS stg.hr (
    employee_id INTEGER,
    full_name VARCHAR(255),
    position VARCHAR(100),
    store_id VARCHAR(50),
    hire_date DATE,
    termination_date DATE,
    load_date DATE,
    CONSTRAINT uq_stg_hr UNIQUE (employee_id, load_date)
);

CREATE TABLE IF NOT EXISTS stg.loyalty_clients (
    client_id INTEGER PRIMARY KEY,
    full_name VARCHAR(255),
    birth_date DATE,
    phone VARCHAR(20),
    email VARCHAR(255),
    registration_date DATE,
    load_date DATE
);

CREATE TABLE IF NOT EXISTS stg.loyalty_cards (
    card_id INTEGER PRIMARY KEY,
    client_id INTEGER,
    card_number VARCHAR(50),
    issue_date DATE,
    status VARCHAR(20),
    load_date DATE
);

CREATE TABLE IF NOT EXISTS stg.loyalty_transactions (
    loyalty_transaction_id INTEGER PRIMARY KEY,
    card_id INTEGER,
    points INTEGER,
    transaction_date TIMESTAMP,
    store_id VARCHAR(50),
    source_transaction_id VARCHAR(100),
    load_date DATE
);

-- Тестовые данные источника loyalty_src за вчерашний день (CURRENT_DATE - 1)
INSERT INTO loyalty_src.clients VALUES (1, 'Петров П.П.', '1990-05-12', '+79990001122', 'p@mail.ru', CURRENT_DATE - INTERVAL '1 day') ON CONFLICT DO NOTHING;
INSERT INTO loyalty_src.cards VALUES (10, 1, 'CARD-999', CURRENT_DATE - INTERVAL '1 day', 'active') ON CONFLICT DO NOTHING;
INSERT INTO loyalty_src.transactions VALUES (100, 10, 50, (CURRENT_DATE - INTERVAL '1 day') + TIME '10:15:00', 'STORE-01', '550e8400-e29b-41d4-a716-446655440001') ON CONFLICT DO NOTHING;
