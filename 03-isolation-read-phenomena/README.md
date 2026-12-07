# 实验 03（必做）：`REPEATABLE READ` vs `READ COMMITTED` 的快照读与当前读

> **预计用时**：30 分钟 · **需要终端**：2 个 MySQL 会话（A 观察事务、B 并发提交支付）。

## 1. 先写预测（动手前先填）

- 在 MySQL 默认隔离级别 **`REPEATABLE READ`** 下：
  1. 会话 A `BEGIN;` 后先执行一次普通 `SELECT status FROM orders WHERE id = 1;`，读到 `'pending'`；
  2. 会话 B 执行 `UPDATE orders SET status = 'paid' WHERE id = 1;` 并已提交；
  3. 会话 A 还没提交，再次执行普通 `SELECT status FROM orders WHERE id = 1;`，接着又执行一次 `SELECT status FROM orders WHERE id = 1 FOR UPDATE;`（或 `UPDATE ... WHERE id = 1 AND status = 'pending'`）。
- **预测 1**：第 3 步里，会话 A 的**普通 `SELECT`** 读到什么？紧接着的 **`SELECT ... FOR UPDATE`** 又读到什么？两者一样吗？
  - 我的预测：`TODO`
- **预测 2**：如果把会话 A 的隔离级别改成 **`READ COMMITTED`** 重做一遍，普通 `SELECT` 的结果会有什么不同？
  - 我的预测：`TODO`

## 2. 复现步骤

### 第一轮：默认 `REPEATABLE READ`
宿主机初始化：`docker exec -i nightbite-mysql mysql -uroot -pnightbite < 03-isolation-read-phenomena/setup.sql`

会话 A：
```sql
SET SESSION TRANSACTION ISOLATION LEVEL REPEATABLE READ;
BEGIN;
SELECT status FROM orders WHERE id = 1; -- T1：首次快照读
```

会话 B（并发完成支付）：
```sql
UPDATE orders SET status = 'paid' WHERE id = 1;
```

切回会话 A 对比**快照读**与**当前读**：
```sql
SELECT status FROM orders WHERE id = 1;            -- T3a：普通 SELECT（MVCC 快照读）
SELECT status FROM orders WHERE id = 1 FOR UPDATE; -- T3b：锁定读（当前读！）
UPDATE orders SET status = 'cancelled' WHERE id = 1 AND status = 'pending'; -- 看 Rows matched / Changed！
COMMIT;
```

### 第二轮：切 `READ COMMITTED` 对照
宿主机重新初始化：`docker exec -i nightbite-mysql mysql -uroot -pnightbite < 03-isolation-read-phenomena/setup.sql`

在会话 A **将隔离级别替换为 `READ COMMITTED`**（注意不要再跑上面的 `REPEATABLE READ` 语句）：
```sql
SET SESSION TRANSACTION ISOLATION LEVEL READ COMMITTED;
BEGIN;
SELECT status FROM orders WHERE id = 1; -- T1
```
再让会话 B 执行 `UPDATE orders SET status = 'paid' WHERE id = 1;`，切回会话 A 执行 `T3a` 与 `T3b` 对比输出。

## 3. 实测观察与一句话结论（亲手填）

- `REPEATABLE READ` 下 `T3a`（普通 `SELECT`）与 `T3b`（`FOR UPDATE`）分别读到：`TODO`
- `READ COMMITTED` 下 `T3a` 读到：`TODO`
- 为什么在 `REPEATABLE READ` 下「先普通 `SELECT` 判断 `status == 'pending'`，再无条件 `UPDATE`」照样会覆盖别人已提交的 `'paid'`：`TODO`
