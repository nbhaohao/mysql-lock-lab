# 实验 01（必做）：行锁等待与阻塞者现场定位

> **预计用时**：25 分钟 · **需要终端**：3 个 MySQL 会话（A 持锁、B 更新、C 排查）。

## 1. 先写预测（动手前先填）

- 会话 A 执行 `BEGIN; SELECT * FROM orders WHERE id = 1 FOR UPDATE;` 不提交；会话 B 执行 `UPDATE orders SET status = 'cancelled' WHERE id = 1 AND status = 'pending';`。
- **预测 1**：此时会话 B 会立刻返回还是进入等待？如果会话 B 改更 `id = 2` 呢？
  - 我的预测：`TODO`
- **预测 2**：会话 C 跑 `SHOW PROCESSLIST;` 时，会话 A 和会话 B 的 `Command` / `State` / `Info` 分别是什么？
  - 我的预测：`TODO`
- **预测 3**：当会话 C 执行 `KILL <会话 A 的连接 ID>;` 后，会话 B 会发生什么？`id = 1` 最终是什么状态？
  - 我的预测：`TODO`

## 2. 复现步骤

先在宿主机终端初始化测试库：
```sh
docker exec -i nightbite-mysql sh -c 'mysql -uroot -p"$MYSQL_ROOT_PASSWORD"' < 01-lock-waits/setup.sql
```

在**会话 A**（`docker exec -it nightbite-mysql sh -c 'mysql -uroot -p"$MYSQL_ROOT_PASSWORD" mysql_lock_lab'`）执行并停住不提交：
```sql
SELECT CONNECTION_ID() AS session_a_conn_id;
BEGIN;
SELECT * FROM orders WHERE id = 1 FOR UPDATE;
```

切到**会话 B**（先调大当前会话锁超时上限，避免排查完前触发 InnoDB 默认 50s 锁超时 `ERROR 1205` 导致现场消失）：
```sql
SELECT CONNECTION_ID() AS session_b_conn_id;
SET SESSION innodb_lock_wait_timeout = 600;
UPDATE orders SET status = 'cancelled' WHERE id = 1 AND status = 'pending'; -- 记录现象
```

切到**会话 C**（线上排障视角，假设你不知道是谁持锁）：
```sql
-- ① 先看进程列表（留意谁在跑 SQL、谁没跑 SQL）：
SHOW PROCESSLIST;

-- ② 线上实战一键速查视图（直接给出阻塞方 PID 与 KILL 语句）：
SELECT waiting_pid, waiting_query, blocking_pid, blocking_query, sql_kill_blocking_connection
FROM sys.innodb_lock_waits\G

-- ③ 底层三表关联拆解（看清阻塞事务何时开始、当前是否在执行语句）：
SELECT
  r.trx_mysql_thread_id AS waiting_conn_id,
  r.trx_query           AS waiting_sql,
  b.trx_mysql_thread_id AS blocking_conn_id,
  b.trx_state           AS blocking_trx_state,
  b.trx_started         AS blocking_trx_started,
  b.trx_query           AS blocking_current_sql
FROM performance_schema.data_lock_waits w
JOIN information_schema.innodb_trx b ON b.trx_id = w.BLOCKING_ENGINE_TRANSACTION_ID
JOIN information_schema.innodb_trx r ON r.trx_id = w.REQUESTING_ENGINE_TRANSACTION_ID\G

SELECT ENGINE_TRANSACTION_ID, OBJECT_NAME, INDEX_NAME, LOCK_TYPE, LOCK_MODE, LOCK_STATUS, LOCK_DATA
FROM performance_schema.data_locks
WHERE OBJECT_SCHEMA = 'mysql_lock_lab';
```

最后在会话 C 执行 `KILL <blocking_conn_id>;`，记录会话 B 的输出并查 `SELECT * FROM orders WHERE id = 1;`。
> 注：会话 A 被 `KILL` 后连接已断开；若在会话 A 窗口继续敲下一条 SQL，`mysql` 客户端会自动重连并分配新的 `CONNECTION_ID()`。

## 3. 实测观察与一句话结论（亲手填）

- `SHOW PROCESSLIST` 与 `innodb_trx` 中，持锁者会话 A 的 `Command` 与 `blocking_current_sql` 显示为：`TODO`
- `sys.innodb_lock_waits` / `data_lock_waits` 抓出的阻塞关系：`TODO`
- `KILL` 掉会话 A 后，会话 B 的结果与 `id = 1` 最终状态：`TODO`

## 4. 权威参考（做完对照一手原文）

- MySQL 8.4 Reference Manual §30.4.3.9 [*The innodb_lock_waits and x$innodb_lock_waits Views*](https://dev.mysql.com/doc/refman/8.4/en/sys-innodb-lock-waits.html)
- MySQL 8.4 Reference Manual §17.15.2.1 [*Using InnoDB Transaction and Locking Information*](https://dev.mysql.com/doc/refman/8.4/en/innodb-information-schema-examples.html)
- MySQL 8.4 Reference Manual §29.12.13.2 [*The data_lock_waits Table*](https://dev.mysql.com/doc/refman/8.4/en/performance-schema-data-lock-waits-table.html)
