CREATE DATABASE IF NOT EXISTS mysql_lock_lab;
USE mysql_lock_lab;

DROP TABLE IF EXISTS products;
DROP TABLE IF EXISTS orders;

CREATE TABLE products (
    sku VARCHAR(64) PRIMARY KEY,
    stock INT NOT NULL
) ENGINE=InnoDB;

CREATE TABLE orders (
    id BIGINT PRIMARY KEY,
    sku VARCHAR(64) NOT NULL,
    qty INT NOT NULL,
    status VARCHAR(16) NOT NULL
) ENGINE=InnoDB;

INSERT INTO products (sku, stock) VALUES ('fried-rice', 10);
INSERT INTO orders (id, sku, qty, status) VALUES (1, 'fried-rice', 3, 'pending');
-- 初始不变量：stock(10) + pending_qty(3) = 13
