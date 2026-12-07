CREATE DATABASE IF NOT EXISTS mysql_lock_lab;
USE mysql_lock_lab;

DROP TABLE IF EXISTS orders;
CREATE TABLE orders (
    id BIGINT PRIMARY KEY,
    sku VARCHAR(64) NOT NULL,
    qty INT NOT NULL,
    status VARCHAR(16) NOT NULL
) ENGINE=InnoDB;

INSERT INTO orders (id, sku, qty, status) VALUES
    (1, 'fried-rice', 2, 'pending'),
    (2, 'noodles', 1, 'pending');
