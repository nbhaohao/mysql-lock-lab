# 实验 05（可选）：`FOR UPDATE` 排队阻塞 vs `FOR UPDATE SKIP LOCKED` 并发抢单

> **预计用时**：20 分钟 · **需要终端**：2 个 MySQL 会话（模拟两个并发扫表器进程）。

## 1. 先写预测（动手前先填）

- 库里 1、2、3 号单都已超时。扫表进程 A 开启事务拿走第 1 笔：`SELECT id FROM orders WHERE status='pending' ORDER BY expires_at, id LIMIT 1 FOR UPDATE SKIP LOCKED;`（尚未提交）。
- **预测**：此时扫表进程 B 执行①普通 `FOR UPDATE` vs ②`FOR UPDATE SKIP LOCKED`，分别会发生什么、返回哪笔 `id`？
  - 我的预测：`TODO`

## 2. 复现步骤

会话 A（领走 1 号单并持锁）：
```sql
SOURCE 05-skip-locked-queue/setup.sql;
BEGIN;
SELECT id FROM orders WHERE status = 'pending' ORDER BY expires_at ASC, id ASC LIMIT 1 FOR UPDATE SKIP LOCKED;
```

会话 B 对比两种写法：
```sql
USE mysql_lock_lab;
BEGIN;
-- ① 试试不带 SKIP LOCKED（观察卡住，按 Ctrl+C 中断查询）：
SELECT id FROM orders WHERE status = 'pending' ORDER BY expires_at ASC, id ASC LIMIT 1 FOR UPDATE;

-- ② 换成带 SKIP LOCKED（观察 0 等待返回哪一行！）：
SELECT id FROM orders WHERE status = 'pending' ORDER BY expires_at ASC, id ASC LIMIT 1 FOR UPDATE SKIP LOCKED;
ROLLBACK;
```
最后两边 `ROLLBACK;` 收尾。

## 3. 实测观察（亲手填）

- 普通 `FOR UPDATE` 的现象：`TODO`
- `FOR UPDATE SKIP LOCKED` 返回的 `id` 与耗时：`TODO`
