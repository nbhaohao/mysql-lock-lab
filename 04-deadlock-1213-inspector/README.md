# 实验 04（可选）：反向加锁与 `SHOW ENGINE INNODB STATUS` 现场解读

> **预计用时**：25 分钟 · **需要终端**：2 个 MySQL 会话。

## 1. 先写预测（动手前先填）

- 会话 A 先扣 `'dumplings'`，会话 B 先扣 `'noodles'`；接着 A 去扣 `'noodles'`，B 再去扣 `'dumplings'`。
- **预测 1**：当 B 敲下第二条 `UPDATE` 时，InnoDB 需要等默认锁超时（`innodb_lock_wait_timeout = 50s`）还是立刻返回错误？
  - 我的预测：`TODO`
- **预测 2**：报错的那一方，它此前在当前事务里已经执行成功的第一条 `UPDATE` 还会保留在事务里，还是整笔事务被自动回滚？（对比实验 01 的 `ERROR 1205` 锁等待超时！）
  - 我的预测：`TODO`

## 2. 复现与现场解剖

1. 宿主机初始化：`docker exec -i nightbite-mysql sh -c 'mysql -uroot -p"$MYSQL_ROOT_PASSWORD"' < 04-deadlock-1213-inspector/setup.sql`
2. 会话 A：`BEGIN; UPDATE products SET stock = stock - 1 WHERE sku = 'dumplings';`
3. 会话 B：`BEGIN; UPDATE products SET stock = stock - 1 WHERE sku = 'noodles';`
4. 会话 A：`UPDATE products SET stock = stock - 1 WHERE sku = 'noodles';`（记录现象）
5. 会话 B：`UPDATE products SET stock = stock - 1 WHERE sku = 'dumplings';`（记录两边终端现象与耗时）
6. 在任一会话执行 `SHOW ENGINE INNODB STATUS\G`，找到 `LATEST DETECTED DEADLOCK` 段落，读出 `(1) TRANSACTION` 与 `(2) TRANSACTION` 各自 **HOLDS THE LOCK(S)**、**WAITING FOR THIS LOCK TO BE GRANTED** 以及末尾的 **`WE ROLL BACK TRANSACTION (...)`**。
   > 注：InnoDB 默认挑选修改行数/undo 权重较小的事务作为回滚牺牲品；本实验两边各改 1 行权重相等，哪一方被回滚以日志实测为准。
7. 在报错的那一方执行 `SELECT * FROM products;`，验证它的第一条修改是否已被整笔回滚；随后在另一方执行 `ROLLBACK;` 收尾。
8. 修复验证：宿主机重跑 `setup.sql`；两会话均按固定字典序（先 `'dumplings'` 再 `'noodles'`）加锁并依次 `COMMIT;`，核对最终两行库存均为 `18`。

## 3. 实测观察与一句话结论（亲手填）

- 第 5 步敲下后返回错误的耗时与错误码：`TODO`
- `LATEST DETECTED DEADLOCK` 中被选为牺牲品回滚的是哪个事务，它的第一条修改是否还存在：`TODO`
- 一句话对比死锁错误与 `ERROR 1205`（锁等待超时）在回滚范围上的本质差异（做完对照下方 §17.7.5.3 与 §17.17）：`TODO`

## 4. 权威参考（做完对照一手原文）

- MySQL 8.4 Reference Manual §17.7.5 [*Deadlocks in InnoDB*](https://dev.mysql.com/doc/refman/8.4/en/innodb-deadlocks.html)
- MySQL 8.4 Reference Manual §17.7.5.2 [*Deadlock Detection*](https://dev.mysql.com/doc/refman/8.4/en/innodb-deadlock-detection.html)
- MySQL 8.4 Reference Manual §17.7.5.3 [*How to Minimize and Handle Deadlocks*](https://dev.mysql.com/doc/refman/8.4/en/innodb-deadlocks-handling.html)
