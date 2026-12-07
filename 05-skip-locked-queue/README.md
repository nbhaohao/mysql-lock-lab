# 实验 05（可选）：`FOR UPDATE`、`NOWAIT` 与 `SKIP LOCKED` 并发扫表对照

> **预计用时**：25 分钟 · **需要终端**：2 个 MySQL 会话（模拟两个并发扫表器进程）。

## 1. 先写预测（动手前先填）

- 库里 `1`、`2`、`3` 号单均为 `status = 'pending'` 且 `expires_at <= NOW()`。扫表进程 A 开启事务执行：
  `SELECT id FROM orders WHERE status = 'pending' AND expires_at <= NOW() ORDER BY expires_at ASC, id ASC LIMIT 1 FOR UPDATE SKIP LOCKED;`（尚未提交）。
- **预测 1**：此时扫表进程 B 开启事务，依次尝试带 ① `FOR UPDATE NOWAIT`、② 普通 `FOR UPDATE`、③ `FOR UPDATE SKIP LOCKED` 的同一查询，三者分别会发生什么、返回哪笔 `id`？
  - 我的预测：`TODO`
- **预测 2**：如果这张表**没有** `(status, expires_at)` 复合索引（或优化器选了全表扫描），进程 A 跑完 `LIMIT 1 FOR UPDATE` 后，进程 B 的 `SKIP LOCKED` 还能拿到 `id = 2` 吗？
  - 我的预测：`TODO`

## 2. 复现步骤

先在宿主机初始化：
```sh
docker exec -i nightbite-mysql sh -c 'mysql -uroot -p"$MYSQL_ROOT_PASSWORD"' < 05-skip-locked-queue/setup.sql
```

在**会话 A** 先用 `EXPLAIN` 确认查询走了复合索引 `idx_status_expires`（无全表扫 `ALL` 与 `Using filesort`），再领走第一笔记录并保持事务开启：
```sql
EXPLAIN SELECT id FROM orders FORCE INDEX (idx_status_expires)
WHERE status = 'pending' AND expires_at <= NOW()
ORDER BY expires_at ASC, id ASC LIMIT 1;

BEGIN;
SELECT id FROM orders FORCE INDEX (idx_status_expires)
WHERE status = 'pending' AND expires_at <= NOW()
ORDER BY expires_at ASC, id ASC LIMIT 1 FOR UPDATE SKIP LOCKED;
```

切到**会话 B** 依次对比三种锁定读写法：
```sql
BEGIN;
-- ① NOWAIT：记录报错码与耗时
SELECT id FROM orders FORCE INDEX (idx_status_expires)
WHERE status = 'pending' AND expires_at <= NOW()
ORDER BY expires_at ASC, id ASC LIMIT 1 FOR UPDATE NOWAIT;

-- ② 普通 FOR UPDATE：记录现象（若进入等待，按 Ctrl+C 中断当前查询）
SELECT id FROM orders FORCE INDEX (idx_status_expires)
WHERE status = 'pending' AND expires_at <= NOW()
ORDER BY expires_at ASC, id ASC LIMIT 1 FOR UPDATE;

-- ③ FOR UPDATE SKIP LOCKED：记录返回的 id 与耗时
SELECT id FROM orders FORCE INDEX (idx_status_expires)
WHERE status = 'pending' AND expires_at <= NOW()
ORDER BY expires_at ASC, id ASC LIMIT 1 FOR UPDATE SKIP LOCKED;
ROLLBACK;
```

**附加对比（验证无索引全表扫对 `SKIP LOCKED` 的影响）**：
1. 会话 A 先 `ROLLBACK;`，然后改用 `IGNORE INDEX (idx_status_expires)` 执行上面的 `BEGIN; SELECT ... LIMIT 1 FOR UPDATE SKIP LOCKED;`；
2. 切到会话 B 同样带 `IGNORE INDEX (idx_status_expires)` 执行 `SELECT ... LIMIT 1 FOR UPDATE SKIP LOCKED;`，记录返回行数，最后两边均 `ROLLBACK;` 收尾。

## 3. 实测观察与一句话结论（亲手填）

- 走索引时 `NOWAIT`、普通 `FOR UPDATE`、`SKIP LOCKED` 三者的现象与返回 `id`：`TODO`
- `IGNORE INDEX` 强制全表扫时，会话 B 的 `SKIP LOCKED` 返回了什么，为什么：`TODO`
- 对照下方官方手册，为什么 `SKIP LOCKED` 返回的是一份不一致视图、只适合任务/票务抢单队列而不能用于常规报表或总额统计：`TODO`

## 4. 权威参考（做完对照一手原文）

- MySQL 8.4 Reference Manual §17.7.2.4 [*Locking Reads — NOWAIT and SKIP LOCKED*](https://dev.mysql.com/doc/refman/8.4/en/innodb-locking-reads.html#innodb-locking-reads-nowait-skip-locked)
