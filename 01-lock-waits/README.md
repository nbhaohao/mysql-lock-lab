# 实验 01（必做）：用 `SHOW PROCESSLIST` 与 `data_lock_waits` 抓出阻塞者

> **预计用时**：25 分钟 · **需要终端**：3 个 MySQL 会话（A 持锁、B 被堵、C 排查）。

## 1. 先写预测（动手前先填）

- 会话 A 执行 `BEGIN; SELECT * FROM orders WHERE id = 1 FOR UPDATE;` 不提交；会话 B 执行 `UPDATE orders SET status = 'cancelled' WHERE id = 1 AND status = 'pending';`。
- **预测 1**：此时会话 B 会立刻返回还是卡住？如果会话 B 改更 `id = 2` 呢？
  - 我的预测：`TODO`
- **预测 2**：会话 C 跑 `SHOW PROCESSLIST;` 时，会话 A 和会话 B 的 `Command` / `State` 分别是什么？
  - 我的预测：`TODO`

## 2. 复现步骤

先在宿主机终端初始化测试库：
```sh
docker exec -i nightbite-mysql mysql -uroot -pnightbite < 01-lock-waits/setup.sql
```

在**会话 A**（`docker exec -it nightbite-mysql mysql -uroot -pnightbite mysql_lock_lab`）持锁不提交：
```sql
SELECT CONNECTION_ID() AS session_a_conn_id;
BEGIN;
SELECT * FROM orders WHERE id = 1 FOR UPDATE;
```

切到**会话 B**（看到卡住不动）：
```sql
SELECT CONNECTION_ID() AS session_b_conn_id;
UPDATE orders SET status = 'cancelled' WHERE id = 1 AND status = 'pending';
```

切到**会话 C**（线上排障视角，假设你不知道是谁锁的）：
```sql
SHOW PROCESSLIST;
SELECT
  r.trx_mysql_thread_id AS waiting_conn_id,
  r.trx_query           AS waiting_sql,
  b.trx_mysql_thread_id AS blocking_conn_id,
  b.trx_state           AS blocking_trx_state
FROM performance_schema.data_lock_waits w
JOIN information_schema.innodb_trx b ON b.trx_id = w.BLOCKING_ENGINE_TRANSACTION_ID
JOIN information_schema.innodb_trx r ON r.trx_id = w.REQUESTING_ENGINE_TRANSACTION_ID\G

SELECT ENGINE_TRANSACTION_ID, OBJECT_NAME, INDEX_NAME, LOCK_TYPE, LOCK_MODE, LOCK_STATUS, LOCK_DATA
FROM performance_schema.data_locks
WHERE OBJECT_SCHEMA = 'mysql_lock_lab';
```

最后在会话 C 执行 `KILL <blocking_conn_id>;`，观察会话 B 的变化与 `SELECT * FROM orders WHERE id = 1;` 的结果。

## 3. 实测观察与一句话结论（亲手填）

- `SHOW PROCESSLIST` 中持锁但空闲的会话 A 显示为：`TODO`
- `data_lock_waits` 抓出的阻塞关系：`TODO`
- `KILL` 掉会话 A 后，会话 B 的结果与 `id = 1` 最终状态：`TODO`
