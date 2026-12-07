# 实验 04（可选）：制造死锁 `Error 1213` 并读懂 `SHOW ENGINE INNODB STATUS`

> **预计用时**：25 分钟 · **需要终端**：2 个 MySQL 会话。

## 1. 先写预测（动手前先填）

- 会话 A 先扣 `'dumplings'`，会话 B 先扣 `'noodles'`；接着 A 去扣 `'noodles'`（卡住），B 再去扣 `'dumplings'`。
- **预测**：当 B 敲下第二条 `UPDATE` 时，InnoDB 需要等锁超时（50 秒）还是立刻报错？A 和 B 谁会成功、谁会被回滚？
  - 我的预测：`TODO`

## 2. 复现与现场解剖

1. 宿主机初始化：`docker exec -i nightbite-mysql mysql -uroot -pnightbite < 04-deadlock-1213-inspector/setup.sql`
2. 会话 A：`BEGIN; UPDATE products SET stock = stock - 1 WHERE sku = 'dumplings';`
3. 会话 B：`BEGIN; UPDATE products SET stock = stock - 1 WHERE sku = 'noodles';`
4. 会话 A：`UPDATE products SET stock = stock - 1 WHERE sku = 'noodles';`（进入锁等待）
5. 会话 B：`UPDATE products SET stock = stock - 1 WHERE sku = 'dumplings';`（其中一个会话立即收到 `ERROR 1213 (40001)`，另一个解除等待！）
6. 在任一会话执行 `SHOW ENGINE INNODB STATUS\G`，找到 `LATEST DETECTED DEADLOCK` 段落，读出 `(1) TRANSACTION` 与 `(2) TRANSACTION` 各自 **HOLDS THE LOCK(S)**、**WAITING FOR THIS LOCK TO BE GRANTED** 以及最后的 **`WE ROLL BACK TRANSACTION (...)`**。
7. 修复验证：先在两边显式 `ROLLBACK;` 收尾并在宿主机重新运行 `setup.sql` 重置数据；随后两会话都按字典序（先 `'dumplings'` 再 `'noodles'`）执行并依次 `COMMIT;`，确认退化为单向排队等待、0 死锁。

## 3. 实测观察（亲手填）

- 触发 1213 的耗时（秒回还是等超时）：`TODO`
- `LATEST DETECTED DEADLOCK` 中被选为牺牲品回滚的是哪个事务：`TODO`
