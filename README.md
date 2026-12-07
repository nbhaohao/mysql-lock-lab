# mysql-lock-lab：MySQL 8.4 事务、行锁与隔离级别最小复现集

不混杂业务脚手架，只用 **2–3 个终端 + 纯 SQL（每个实验 ≤ 30 分钟）** 亲手复现线上最常踩的 5 类 InnoDB 并发与事务现场。

## 环境前置

本机运行 MySQL 8.4（例如 `nightbite-mysql` 容器监听 `127.0.0.1:3306`）。在仓库根目录初始化任一实验并进入交互式会话（无需宿主机额外装 `mysql` 客户端，也不会踩容器内找不到宿主机相对路径的 `SOURCE` 坑）：

```sh
cd ~/SideProjects/mysql-lock-lab
# 1. 初始化当前实验数据（仅操作独立库 mysql_lock_lab）
docker exec -i nightbite-mysql mysql -uroot -pnightbite < 01-lock-waits/setup.sql

# 2. 在 2–3 个终端分别打开交互会话
docker exec -it nightbite-mysql mysql -uroot -pnightbite mysql_lock_lab
```

> 若宿主机已安装 `mysql-client`（如 `/opt/homebrew/opt/mysql-client/bin/mysql`），也可直接在仓库根目录执行 `mysql --protocol=TCP -h127.0.0.1 -P3306 -uroot -p` 后使用 `SOURCE 01-lock-waits/setup.sql;`。

## 实验目录（3 必做 + 2 可选，总计 ≤ 3 小时）

| 编号 | 主题 | 类型 | 解决的核心工程问题 |
|---|---|---|---|
| [01-lock-waits](01-lock-waits/README.md) | 行锁阻塞与 `data_lock_waits` 现场定位 | **必做 ①** | 请求卡死 30s 超时但 CPU 正常时，如何 30 秒内抓出持锁阻塞会话并恢复 |
| [02-tx-crash-window](02-tx-crash-window/README.md) | 跨语句崩溃窗口 vs 单事务原子提交 | **必做 ②** | 为什么「先还库存、后改订单状态」不包事务会在崩溃重跑后导致库存无限膨胀 |
| [03-isolation-read-phenomena](03-isolation-read-phenomena/README.md) | `REPEATABLE READ` vs `READ COMMITTED` 快照读与当前读 | **必做 ③** | 同一事务内普通 `SELECT` 看到的旧值，为什么到 `UPDATE` / `FOR UPDATE` 时突然变了 |
| [04-deadlock-1213-inspector](04-deadlock-1213-inspector/README.md) | 反向加锁死锁（Error 1213）与死锁日志解读 | 可选 ① | 亲手制造 `Error 1213`，从 `SHOW ENGINE INNODB STATUS` 读懂谁持有什么锁、谁被回滚 |
| [05-skip-locked-queue](05-skip-locked-queue/README.md) | `FOR UPDATE` 阻塞排队 vs `FOR UPDATE SKIP LOCKED` 并发抢单 | 可选 ② | 多进程定时扫表 / 任务队列如何避免单笔慢事务拖死整个扫表器 |

## 通关出口（闭卷 2 问）

隔天合上笔记，在终端独立完成：
1. 面对一个卡住的更新会话，30 秒内用 SQL 找出阻塞它的连接 ID；
2. 指出一段「跨语句无事务更新」代码在任意一行后进程崩溃时，数据库里会留下哪些已提交脏状态。
