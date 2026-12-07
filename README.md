# mysql-lock-lab：MySQL 8.4 事务、行锁与隔离级别最小复现集

不混杂业务脚手架，只用 **2–3 个终端 + 纯 SQL（每个实验 ≤ 30 分钟）** 亲手复现并验证 InnoDB 线上最核心的 5 类并发与事务现场。

## 环境前置

本机运行 MySQL 8.4（`nightbite-mysql` 容器监听 `127.0.0.1:3306`）。在仓库根目录初始化任一实验并打开交互式会话（直接复用容器环境变量，不暴露明文密码）：

```sh
cd ~/SideProjects/mysql-lock-lab
# 1. 初始化当前实验数据（仅操作独立库 mysql_lock_lab）
docker exec -i nightbite-mysql sh -c 'mysql -uroot -p"$MYSQL_ROOT_PASSWORD"' < 01-lock-waits/setup.sql

# 2. 在 2–3 个终端分别打开交互会话
docker exec -it nightbite-mysql sh -c 'mysql -uroot -p"$MYSQL_ROOT_PASSWORD" mysql_lock_lab'
```

> **提示**：若执行 `setup.sql` 时终端卡住不动，说明前序某个交互会话里还有未结束的事务正持有表的元数据锁（MDL）；切回旧会话执行 `ROLLBACK;` 或 `COMMIT;` 即可放行。

## 实验目录（3 必做 + 2 可选，总计 ≤ 3 小时）

| 编号 | 主题 | 类型 | 要回答的工程问题 |
|---|---|---|---|
| [01-lock-waits](01-lock-waits/README.md) | 行锁等待与阻塞者现场定位 | **必做 ①** | 应用请求 30s 超时（早于 InnoDB 默认 50s 锁超时）但 CPU 正常时，如何快速抓出持锁会话并恢复？ |
| [02-tx-crash-window](02-tx-crash-window/README.md) | 跨语句崩溃窗口与单事务原子性对照 | **必做 ②** | 「先改库存、后改订单状态」在中途崩溃并重跑后，不同事务与条件写法会对总库存产生什么影响？ |
| [03-isolation-read-phenomena](03-isolation-read-phenomena/README.md) | `REPEATABLE READ` 与 `READ COMMITTED` 读现象对照 | **必做 ③** | 并发事务已提交修改后，本事务内的普通 `SELECT`、`SELECT ... FOR UPDATE` 与 `UPDATE` 各自会读到什么？ |
| [04-deadlock-1213-inspector](04-deadlock-1213-inspector/README.md) | 反向加锁与 `SHOW ENGINE INNODB STATUS` 现场解读 | 可选 ① | 两个事务交叉更新两行时会发生什么？如何从 InnoDB 状态日志读出持锁、等锁与回滚对象？ |
| [05-skip-locked-queue](05-skip-locked-queue/README.md) | `FOR UPDATE`、`NOWAIT` 与 `SKIP LOCKED` 并发扫表对照 | 可选 ② | 多进程同时拉取待处理记录时，三种锁定读子句及索引选择会带来什么行为差异？ |

## 通关出口（隔天闭卷 2 问）

必做实验完成后隔天合上笔记，在终端独立完成：
1. **Q1（锁等待盲排）**：陪练先摆好 A/B 阻塞现场（调大锁等待超时），你只操作会话 C，独立查出阻塞方连接 ID（可用 `sys.innodb_lock_waits` 或 `performance_schema.data_lock_waits`）。*（若未过：补做 `01`，不阻断进入 `v2`）*
2. **Q2（跨语句崩溃窗口审雷）**：面对一段全新的多语句更新代码，指出在任意一行后进程崩溃时数据库会留下哪些已提交状态。*（若未过：暂停进入 `v2`，重做 `02` 后隔天复测）*
