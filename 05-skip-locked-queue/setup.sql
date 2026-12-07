CREATE DATABASE IF NOT EXISTS mysql_lock_lab;
USE mysql_lock_lab;

DROP TABLE IF EXISTS orders;
CREATE TABLE orders (
    id BIGINT PRIMARY KEY,
    status VARCHAR(16) NOT NULL,
    expires_at DATETIME NOT NULL,
    INDEX idx_status_expires (status, expires_at)
) ENGINE=InnoDB;

INSERT INTO orders (id, status, expires_at) VALUES
    (1, 'pending', '2026-01-01 00:00:00'),
    (2, 'pending', '2026-01-01 00:00:01'),
    (3, 'pending', '2026-01-01 00:00:02');
