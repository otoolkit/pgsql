# PgSQLToolbox

[![OToolkit 官网](https://img.shields.io/badge/🌐-OToolkit%20官网-0d7a5f)](https://otoolkit.github.io/)

离线可用、可交互、可扩展的 PostgreSQL 运维工具箱。

> 当前版本 **0.1.0（骨架）**：公共工程骨架、实例配置、基础巡检/探测、扩展与嵌入接口已就绪。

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
| `extend` | 扩展管理（list/path/new/doc） |
| `embed` | 嵌出基础库到其他工程（to DIR / api） |
| `api` | 打印公开 API |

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
