CREATE DATABASE IF NOT EXISTS mysql_lock_lab;
USE mysql_lock_lab;

DROP TABLE IF EXISTS products;
CREATE TABLE products (
    sku VARCHAR(64) PRIMARY KEY,
    stock INT NOT NULL
) ENGINE=InnoDB;

INSERT INTO products (sku, stock) VALUES
    ('dumplings', 20),
    ('noodles', 20);
