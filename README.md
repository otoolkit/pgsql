# PgSQLToolbox

[![OToolkit 官网](https://img.shields.io/badge/🌐-OToolkit%20官网-0d7a5f)](https://otoolkit.github.io/)

离线可用、可交互、可扩展的 PostgreSQL 运维工具箱。

> 当前版本 **0.3.0**：在 0.2.0 诊断能力基础上新增 WAL/vacuum/角色审计、pg_dump 逻辑备份（manifest+sha256）与恢复演练/执行保护。

> 统一官网：[OToolkit 工具箱矩阵](https://otoolkit.github.io/toolboxes/) · 人工使用：[离线使用指南](https://otoolkit.github.io/usage/) · 可选 AI：[AI 使用指南](https://otoolkit.github.io/ai-guide/) / [llms.txt](https://otoolkit.github.io/llms.txt) · 所属组织：[OToolkit](https://github.com/otoolkit)

> 离线、无 AI 也能完整使用：直接运行 `pgsqltoolbox` 进入交互菜单，`pgsqltoolbox --help` / `doctor` / `cheat` 均随包提供。

## 快速开始

    ./bin/pgsqltoolbox --help
    ./bin/pgsqltoolbox version
    ./bin/pgsqltoolbox doctor
    ./bin/pgsqltoolbox llms

    ./bin/pgsqltoolbox instance add demo --host 127.0.0.1
    ./bin/pgsqltoolbox instance use demo
    ./bin/pgsqltoolbox instance validate demo
    ./bin/pgsqltoolbox info
    ./bin/pgsqltoolbox ping

    ./bin/pgsqltoolbox status --json
    ./bin/pgsqltoolbox databases --json
    ./bin/pgsqltoolbox tables --json
    ./bin/pgsqltoolbox activity --json
    ./bin/pgsqltoolbox locks --json
    ./bin/pgsqltoolbox replication --json
    ./bin/pgsqltoolbox slots --json
    ./bin/pgsqltoolbox settings max_connections --json
    ./bin/pgsqltoolbox related --json

    ./bin/pgsqltoolbox wal --json
    ./bin/pgsqltoolbox vacuum --json
    ./bin/pgsqltoolbox roles --json
    ./bin/pgsqltoolbox backup create
    ./bin/pgsqltoolbox backup verify DIR
    ./bin/pgsqltoolbox restore DIR --apply --yes

## 命令

| 命令 | 说明 |
|---|---|
| `version` | 打印工具箱、API 与 ShellKit 版本 |
| `doctor` | 运行环境与工具链自检 |
| `llms` | 打印离线 AI 参考（docs/llms.txt） |
| `ai [guide\|commands\|recipes]` | AI Agent 机器接口 |
| `cheat [list\|show TOPIC]` | 离线命令速查 |
| `instance` | 实例配置管理（list/path/show/add/use/current/remove/validate） |
| `info [-i NAME]` | 工具箱与实例概况（只读） |
| `ping [-i NAME]` | 实例连通性/可用性探测 |
| `health [scope] [--json]` | 基础健康巡检（退出码 1 表示有 FAIL） |
| `status [-i NAME] [--json]` | 实例基础状态（版本、主备角色、运行时长、连接数） |
| `databases [-i NAME] [--json]` | 列出数据库、属主与大小 |
| `tables [DB] [--limit N] [--json]` | 列出表、近似行数与大小 |
| `activity [--full] [--limit N] [--json]` | 会话与活动 SQL（默认不取 SQL，--full 脱敏显示） |
| `locks [-i NAME] [--json]` | 查看等待锁的会话 |
| `replication [-i NAME] [--json]` | 查看复制连接与延迟 |
| `slots [-i NAME] [--json]` | 查看复制槽 |
| `settings [PATTERN] [--limit N] [--json]` | 查看 pg_settings（模式过滤） |
| `related [--json]` | OToolkit 生态相关工具箱与联动提示 |
| `wal [-i NAME] [--json]` | WAL 位点与归档配置 |
| `vacuum [--limit N] [--json]` | 表死元组与 vacuum 状态 |
| `roles [--json]` | 角色与权限属性（不读取口令哈希） |
| `backup [create\|list\|verify DIR]` | pg_dump 逻辑备份（manifest + sha256） |
| `restore DIR [--apply --yes]` | 恢复演练/落盘（生产需 --confirm-production NAME） |
| `extend` | 扩展管理（list/path/new/doc） |
| `embed` | 嵌出基础库到其他工程（to DIR / api） |
| `api` | 打印公开 API |

## 安全约定

- 全部新命令均为只读查询；连接通过 `psql`，超时由 `PGTB_CONNECT_TIMEOUT` / `PGTB_QUERY_TIMEOUT` 控制。
- 凭证只通过 `PGPASSFILE` 环境变量指向实例配置的凭证文件，不出现在命令行参数或日志中；`tls_mode` 映射为 `PGSSLMODE`。
- 库名/变量模式做字符校验，防止 SQL 注入；`activity` 默认不查 SQL 文本，`--full` 输出前自动脱敏 password/token/secret 字面量。
- 外部客户端查找顺序：`$OTOOLKIT_DEPS_DIR/bin` → `<home>/deps/bin` → `PGTB_DEPS_DIR/bin` → `PATH`。
- `backup` 通过 `pg_dump` 生成 plain SQL + manifest + sha256；`restore` 默认演练，落盘需 `--apply --yes`，生产实例（PGTB_ENV=production/prod/online）还需 `--confirm-production NAME`，执行前校验备份完整性。

## 与 OToolkit 生态联动

- 离线依赖：`otoolkit/deps` v0.1.0 提供 `psql`/`pg_dump`/`pg_restore`/`pg_basebackup` 等客户端；设置 `OTOOLKIT_DEPS_DIR` 后可被优先发现。
- 相关工具箱：`mysql`/`redis`（数据库巡检对比）、`linux`（宿主机巡检）、`prometheus`（指标采集与告警）；运行 `pgsqltoolbox related --json` 查看安装状态。
- 跨项目文档：[工具箱矩阵](https://otoolkit.github.io/toolboxes/) · [离线使用指南](https://otoolkit.github.io/usage/) · [AI 指南](https://otoolkit.github.io/ai-guide/)。

## 典型使用场景

1. 实例体检：`status --json` + `databases --json` + `tables --json --limit 20` 快速了解版本、角色与库表规模。
2. 故障排查：`activity --json` 查看长会话（必要时 `--full` 脱敏查看 SQL），`locks --json` 定位锁等待。
3. 复制巡检：`replication --json` 看延迟，`slots --json` 找失活槽位；`settings max_connections` 核对关键参数。
4. 容量与安全：`wal --json`、`vacuum --json` 查看 WAL 与死元组；`roles --json` 审计角色属性。
5. 备份恢复：`backup create` → `backup verify DIR` → `restore DIR --apply --yes`（生产加 `--confirm-production`）。
6. 生态联动：`related --json` 输出建议配合的 mysql/redis/linux/prometheus/deps。

## 实例配置

实例配置保存在 `~/.pgsqltoolbox/instances/<name>.conf`，只使用 `KEY=VALUE`，不 `source`。
示例：

    PGTB_ENGINE=pgsql
    PGTB_ENV=production
    PGTB_HOST=10.10.20.11
    PGTB_PORT=5432
    PGTB_USER=monitor
    PGTB_DATABASE=postgres
    PGTB_CREDENTIAL_FILE=/etc/pgsqltoolbox/credentials/pgpass
    PGTB_TLS_MODE=verify-full

配置文件只保存凭证文件引用，不在命令行传明文口令。

## 工程结构

    bin/pgsqltoolbox             入口
    lib/bootstrap.sh       基础层入口（embed / use_toolbox 引用这一层）
    lib/pgsql.sh        领域 API（pgsql_*）
    lib/pgsql_query.sh  领域查询辅助层（psql 封装/脱敏/TSV→JSON）
    lib/registry.sh        命令元数据（pgtb_cmd）
    lib/app.sh             应用装配层
    lib/interactive.sh     交互菜单 + REPL
    commands/*.sh          子命令（文件末尾 pgtb_cmd 注册）
    ext/                   扩展
    docs/llms.txt          离线 AI 参考
    tests/                 测试
    vendor/shellkit/       ShellKit 1.15.0 副本

## 命名约定

- 仓库 / CLI: `pgsqltoolbox`
- 产品名: `PgSQLToolbox`
- 工程变量前缀: `PGTB_*`；命令注册: `pgtb_cmd`；领域 API: `pgsql_*`
- 数据目录: `~/.pgsqltoolbox/`；日志: `~/.local/share/pgsqltoolbox/logs`

## 开发

    make test        # 全部测试
    make lint        # shellcheck（装了才跑）
    make fmt         # shfmt 只检查不改
    make version     # 打印版本
    make completion  # 输出 bash 补全脚本

贡献前请先读 `AGENTS.md`。
