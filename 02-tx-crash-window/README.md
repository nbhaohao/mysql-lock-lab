# 实验 02（必做）：跨语句崩溃窗口与单事务原子性对照

> **预计用时**：25 分钟 · **需要终端**：2 个 MySQL 会话（A 模拟扫表进程、B 观察不变量与模拟崩溃）。
> **初始不变量**：`fried-rice` 库存 `10` + 1 号 `pending` 订单 `qty=3` → 总库存恒为 **`13`**。

## 1. 先写预测（动手前先填）

- 写法甲（默认 `autocommit=1`，未显式 `BEGIN`）：先执行 `UPDATE products SET stock = stock + 3 WHERE sku = 'fried-rice';`，此时进程突然崩溃退出（未执行第二句 `UPDATE orders SET status = 'expired' WHERE id = 1;`）。
- **预测 1**：进程崩溃瞬间，数据库里 `stock` 和 `orders.status` 分别是多少？不变量 `stock + pending_qty` 变成了多少？
  - 我的预测：`TODO`
- **预测 2**：进程重启后再次扫出 `status = 'pending'` 的订单并执行同样两句，最终 `stock` 会变成多少？
  - 我的预测：`TODO`
- **预测 3**：如果加了 `BEGIN ... COMMIT` 包住两句，但不检查 `UPDATE orders ... WHERE status = 'pending'` 的生效行数就无条件执行 `stock + 3`，重复跑两次这笔事务会发生什么？
  - 我的预测：`TODO`

## 2. 复现对照

### 对照组 A（未显式开启事务，中途崩溃）
宿主机初始化：`docker exec -i nightbite-mysql sh -c 'mysql -uroot -p"$MYSQL_ROOT_PASSWORD"' < 02-tx-crash-window/setup.sql`

会话 A（进入 `mysql_lock_lab`）：
```sql
SELECT CONNECTION_ID() AS worker_conn_id;
-- 执行第 1 句后停下，切到会话 B 用 KILL <worker_conn_id>; 模拟进程崩溃：
UPDATE products SET stock = stock + 3 WHERE sku = 'fried-rice';
```

会话 B 执行 `KILL <worker_conn_id>;` 后检查现场，并模拟重启后的下一轮重扫：
```sql
SELECT * FROM products;
SELECT * FROM orders;
-- 模拟重启后再次扫到仍为 pending 的 1 号单：
UPDATE products SET stock = stock + 3 WHERE sku = 'fried-rice';
UPDATE orders SET status = 'expired' WHERE id = 1;
SELECT * FROM products; -- 记录总库存与 13 的偏差
```

### 对照组 B（单事务包裹，在 `COMMIT` 前崩溃）
宿主机重新初始化：`docker exec -i nightbite-mysql sh -c 'mysql -uroot -p"$MYSQL_ROOT_PASSWORD"' < 02-tx-crash-window/setup.sql`

**在会话 A 重新拿新连接 ID**（原连接已被 `KILL`，敲第一条查询触发自动重连）：
```sql
SELECT CONNECTION_ID() AS worker_conn_id;
BEGIN;
UPDATE orders SET status = 'expired' WHERE id = 1 AND status = 'pending';
UPDATE products SET stock = stock + 3 WHERE sku = 'fried-rice';
-- 停在 COMMIT 前，切到会话 B 验证锁与回滚！
```

切到会话 B，在 `KILL` **前后**分别验证行锁与数据（区分「未提交看不见但持锁」与「已回滚释放锁」）：
```sql
-- ① KILL 前：普通 SELECT 看到什么？FOR UPDATE NOWAIT 报什么？
SELECT * FROM products;
SELECT * FROM products WHERE sku = 'fried-rice' FOR UPDATE NOWAIT;

-- ② 模拟进程崩溃：
KILL <新 worker_conn_id>;

-- ③ KILL 后：再次执行同样两条查询（记得最后 ROLLBACK 释放会话 B 自己的锁）：
BEGIN;
SELECT * FROM products WHERE sku = 'fried-rice' FOR UPDATE NOWAIT;
SELECT * FROM orders;
ROLLBACK;
```

### 对照组 C（包了事务，但不判断订单状态更新生效行数）
在会话 B 连续执行**两遍**下面同一笔完整事务，记录第二次 `UPDATE orders` 的 `Rows matched` 与最终 `products.stock`：
```sql
BEGIN;
UPDATE orders SET status = 'expired' WHERE id = 1 AND status = 'pending';
UPDATE products SET stock = stock + 3 WHERE sku = 'fried-rice';
COMMIT;
-- 原样再跑第 2 遍，然后查 SELECT * FROM products;
```

## 3. 实测观察与一句话结论（亲手填）

- 对照组 A 崩溃重跑后的最终 `stock`：`TODO`
- 对照组 B 在 `KILL` 前后 `FOR UPDATE NOWAIT` 的差异，以及 `KILL` 后的 `stock` / `orders.status`：`TODO`
- 对照组 C 跑完两遍后的 `stock`，以及为什么包了事务仍必须先判条件 `UPDATE` 生效行数：`TODO`

## 4. 权威参考（做完对照一手原文）

- MySQL 8.4 Reference Manual §17.7.2.2 [*autocommit, Commit, and Rollback*](https://dev.mysql.com/doc/refman/8.4/en/innodb-autocommit-commit-rollback.html)
- MySQL 8.4 Reference Manual §15.3.1 [*START TRANSACTION, COMMIT, and ROLLBACK Statements*](https://dev.mysql.com/doc/refman/8.4/en/commit.html)
- Martin Kleppmann, *Designing Data-Intensive Applications (DDIA)* 第 1 版 Ch.7 *Transactions › The Meaning of ACID › Atomicity*
