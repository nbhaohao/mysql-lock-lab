# 实验 03（必做）：`REPEATABLE READ` 与 `READ COMMITTED` 读现象对照

> **预计用时**：30 分钟 · **需要终端**：2 个 MySQL 会话（A 观察事务、B 并发提交支付）。

## 1. 先写预测（动手前先填）

- 在 MySQL 默认隔离级别 **`REPEATABLE READ`** 下：
  1. 会话 A `BEGIN;` 后先执行一次普通 `SELECT status FROM orders WHERE id = 1;`，读到 `'pending'`；
  2. 会话 B 执行 `UPDATE orders SET status = 'paid' WHERE id = 1;` 并已提交；
  3. 会话 A 尚未提交，依次执行普通 `SELECT status FROM orders WHERE id = 1;`、`SELECT status FROM orders WHERE id = 1 FOR UPDATE;` 与条件 `UPDATE ... WHERE id = 1 AND status = 'pending'`。
- **预测 1**：第 3 步里，会话 A 的**普通 `SELECT`** 读到什么？紧接着的 **`SELECT ... FOR UPDATE`** 又读到什么？两者一致吗？
  - 我的预测：`TODO`
- **预测 2**：把会话 A 的隔离级别改成 **`READ COMMITTED`** 重做一遍，第 3 步的普通 `SELECT` 会读到什么？
  - 我的预测：`TODO`
- **预测 3**：回到 `REPEATABLE READ`，如果会话 A `BEGIN;` 后**不执行**第 1 步的 `SELECT`，等会话 B 提交 `'paid'` 之后再执行会话 A 的第一次普通 `SELECT`，会读到 `'pending'` 还是 `'paid'`？
  - 我的预测：`TODO`

## 2. 复现步骤

### 第一轮：默认 `REPEATABLE READ`
宿主机初始化：`docker exec -i nightbite-mysql sh -c 'mysql -uroot -p"$MYSQL_ROOT_PASSWORD"' < 03-isolation-read-phenomena/setup.sql`

会话 A：
```sql
SET SESSION TRANSACTION ISOLATION LEVEL REPEATABLE READ;
BEGIN;
SELECT status FROM orders WHERE id = 1; -- T1：首次普通查询
```

会话 B（并发完成支付）：
```sql
UPDATE orders SET status = 'paid' WHERE id = 1;
```

切回会话 A 依次执行并记录每次输出：
```sql
SELECT status FROM orders WHERE id = 1;                                      -- T3a：记录读到的值
SELECT status FROM orders WHERE id = 1 FOR UPDATE;                           -- T3b：记录读到的值
UPDATE orders SET status = 'cancelled' WHERE id = 1 AND status = 'pending';  -- T3c：记录 Rows matched / Changed
COMMIT;
```

### 第二轮：切 `READ COMMITTED` 对照
宿主机重新初始化：`docker exec -i nightbite-mysql sh -c 'mysql -uroot -p"$MYSQL_ROOT_PASSWORD"' < 03-isolation-read-phenomena/setup.sql`

在会话 A 切换当前会话隔离级别：
```sql
SET SESSION TRANSACTION ISOLATION LEVEL READ COMMITTED;
BEGIN;
SELECT status FROM orders WHERE id = 1; -- T1
```
让会话 B 执行 `UPDATE orders SET status = 'paid' WHERE id = 1;`，再切回会话 A 执行：
```sql
SELECT status FROM orders WHERE id = 1;            -- T3a：记录读到的值
SELECT status FROM orders WHERE id = 1 FOR UPDATE; -- T3b：记录读到的值
COMMIT; -- 务必提交结束事务，避免残留元数据锁阻塞后续实验 setup.sql
```

### 第三轮：两个 1 分钟关键变体（验证快照建立时机与无条件覆盖）
1. **快照何时建立**：宿主机重跑 `setup.sql`。会话 A 执行 `SET SESSION TRANSACTION ISOLATION LEVEL REPEATABLE READ; BEGIN;`（**先不跑 `SELECT`**）；会话 B 执行 `UPDATE orders SET status = 'paid' WHERE id = 1;`；再切回会话 A 跑第一次 `SELECT status FROM orders WHERE id = 1; COMMIT;`。
2. **无条件 `UPDATE` 覆盖风险**：宿主机重跑 `setup.sql`。会话 A 在 `REPEATABLE READ` 下 `BEGIN; SELECT status FROM orders WHERE id = 1;`（看到 `'pending'`）；会话 B 提交 `'paid'`；会话 A 不带 `AND status = 'pending'` 直接执行 `UPDATE orders SET status = 'cancelled' WHERE id = 1; COMMIT;`，查 `SELECT * FROM orders;` 看 `'paid'` 是否被静默覆盖。

## 3. 实测观察与一句话结论（亲手填）

- `REPEATABLE READ` 下 `T3a`（普通 `SELECT`）与 `T3b`（`FOR UPDATE`）分别读到：`TODO`
- `READ COMMITTED` 下 `T3a` 读到：`TODO`
- 第三轮变体 1（`BEGIN` 后未读、等 B 提交后首次 `SELECT`）读到什么，说明快照建立在什么时刻：`TODO`
- 第三轮变体 2 中，无条件 `UPDATE` 对已提交 `'paid'` 造成了什么后果：`TODO`

## 4. 权威参考（做完对照一手原文）

- MySQL 8.4 Reference Manual §17.7.2.1 [*Transaction Isolation Levels*](https://dev.mysql.com/doc/refman/8.4/en/innodb-transaction-isolation-levels.html)
- MySQL 8.4 Reference Manual §17.7.2.3 [*Consistent Nonlocking Reads*](https://dev.mysql.com/doc/refman/8.4/en/innodb-consistent-read.html)
- MySQL 8.4 Reference Manual §17.7.2.4 [*Locking Reads*](https://dev.mysql.com/doc/refman/8.4/en/innodb-locking-reads.html)
