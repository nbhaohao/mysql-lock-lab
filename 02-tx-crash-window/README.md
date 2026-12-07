# 实验 02（必做）：跨语句崩溃窗口 vs 单事务原子提交

> **预计用时**：25 分钟 · **需要终端**：2 个 MySQL 会话（A 模拟扫表进程、B 观察不变量与杀死进程）。
> **初始不变量**：`fried-rice` 库存 `10` + 1 号 `pending` 订单 `qty=3` → 总库存恒为 **`13`**。

## 1. 先写预测（动手前先填）

- 错误写法（默认 `autocommit=1`，未显式 `BEGIN`）：先执行 `UPDATE products SET stock = stock + 3 WHERE sku = 'fried-rice';`，此时进程突然崩溃退出（还没来得及执行 `UPDATE orders SET status = 'expired' WHERE id = 1;`）。
- **预测 1**：进程崩溃瞬间，数据库里 `stock` 和 `orders.status` 分别是多少？不变量 `stock + pending_qty` 变成了多少？
  - 我的预测：`TODO`
- **预测 2**：进程重启后再次扫表（查找 `status = 'pending'` 的订单并执行同样逻辑），会发生什么？
  - 我的预测：`TODO`

## 2. 复现对照

### 对照组 A（复现无事务崩溃膨胀）
先在宿主机初始化：`docker exec -i nightbite-mysql mysql -uroot -pnightbite < 02-tx-crash-window/setup.sql`

会话 A（进入 `mysql_lock_lab`）：
```sql
SELECT CONNECTION_ID() AS worker_conn_id;
-- 模拟扫表第 1 句（autocommit=1 下立即落盘提交！）
UPDATE products SET stock = stock + 3 WHERE sku = 'fried-rice';
-- 停在这里！不要跑第 2 句，切到会话 B 用 KILL <worker_conn_id>; 模拟进程崩溃！
```

会话 B 杀死会话 A 后检查现场，并模拟进程重启后的下一轮重扫：
```sql
SELECT * FROM products;
SELECT * FROM orders;
-- 模拟重启后再次扫到仍为 pending 的 1 号单：
UPDATE products SET stock = stock + 3 WHERE sku = 'fried-rice';
UPDATE orders SET status = 'expired' WHERE id = 1;
SELECT * FROM products; -- 核对总库存偏离 13 多少！
```

### 对照组 B（单事务原子回滚修复）
重新在宿主机初始化：`docker exec -i nightbite-mysql mysql -uroot -pnightbite < 02-tx-crash-window/setup.sql`

**重新打开会话 A**（原连接已被 `KILL`，务必重新 `SELECT CONNECTION_ID()` 拿新 ID）：
```sql
SELECT CONNECTION_ID() AS worker_conn_id;
BEGIN;
UPDATE orders SET status = 'expired' WHERE id = 1 AND status = 'pending';
UPDATE products SET stock = stock + 3 WHERE sku = 'fried-rice';
-- 再次停在 COMMIT 前，让会话 B 执行 KILL <新 worker_conn_id>;！
```

会话 B 再次检查 `products` 与 `orders`，核对 `stock + pending_qty` 是否仍严格等于 **`13`**。

## 3. 实测观察与一句话结论（亲手填）

- 对照组 A 崩溃后 `stock` 与 `orders.status`：`TODO`
- 对照组 B 在 `COMMIT` 前被 `KILL` 后 `stock` 与 `orders.status`：`TODO`
- 为什么即使包了事务，也推荐先条件 `UPDATE orders ... WHERE status='pending'` 判生效行数再改库存：`TODO`
