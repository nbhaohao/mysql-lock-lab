CREATE DATABASE IF NOT EXISTS mysql_lock_lab;
USE mysql_lock_lab;

DROP TABLE IF EXISTS orders;
CREATE TABLE orders (
    id BIGINT PRIMARY KEY,
    status VARCHAR(16) NOT NULL
) ENGINE=InnoDB;

INSERT INTO orders (id, status) VALUES (1, 'pending');
