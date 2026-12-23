#!/usr/bin/env bash
#
# ai 子命令 —— 给 AI agent 的机器接口。动作：guide（默认）| commands | recipes

cmd_ai() {
  local __action=""
  cli_opt_init
  cli_opts "$@" || return $?
  __action=${SK_OPTS_LEFT[0]:-guide}
  case "$__action" in
    guide) ai_guide || return $? ;;
    commands) ai_commands || return $? ;;
    recipes) ai_recipes || return $? ;;
    *)
      pgsql_suggest_action "$__action" guide commands recipes
      return "$SK_USAGE"
      ;;
  esac
  return 0
}

ai_guide() {
  cat <<'EOF'
# PgSQLToolbox AI 使用指南

- 机器可读命令清单: pgsqltoolbox ai commands
- 任务配方: pgsqltoolbox ai recipes
- 完整离线参考: pgsqltoolbox llms
- 优先只读命令；变更类命令必须显式 --apply/--yes 并经过确认。
- stdout 只输出数据；日志与进度在 stderr。
- --json 输出为单行合法 JSON；巡检命令退出码 1 表示有 FAIL 项。
- 退出码: 0 成功 / 1 一般错误或巡检 FAIL / 2 用法错 / 3 前置不满足 / 4 网络失败 / 5 校验失败。
EOF
  return 0
}

ai_commands() {
  local __i=0 __total=0
  __total=${#PGTB_REG_NAME[@]}
  printf '# name\tgroup\trisk\trequires\tusage\tdesc\n'
  while [ "$__i" -lt "$__total" ]; do
    printf '%s\t%s\t%s\t%s\t%s\t%s\n' \
      "${PGTB_REG_NAME[$__i]}" "${PGTB_REG_GROUP[$__i]}" \
      "${PGTB_REG_RISK[$__i]}" "${PGTB_REG_REQUIRES[$__i]}" \
      "${PGTB_REG_USAGE[$__i]}" "${PGTB_REG_DESC[$__i]}"
    __i=$((__i + 1))
  done
  return 0
}

ai_recipes() {
  cat <<'EOF'
# task	command	note
一屏概况	pgsqltoolbox info	只读；输出当前实例与客户端信息
健康巡检	pgsqltoolbox health all --json	退出码 1=有 FAIL 项；stdout 单行 JSON
注册实例	pgsqltoolbox instance add prod-pgsql --host 10.0.0.31 --port 5432	文件写入 ~/.pgsqltoolbox/instances
连通性探测	pgsqltoolbox ping -i prod-pgsql	缺少客户端或实例返回 3
实例校验	pgsqltoolbox instance validate prod-pgsql	检查必填字段与端口
离线速查	pgsqltoolbox cheat show locks	输出锁等待排查 SQL
状态总览	pgsqltoolbox status --json	版本/角色/连接数
库表清单	pgsqltoolbox databases --json / tables --json	库大小与表规模
会话排查	pgsqltoolbox activity --json / activity --full --json	--full 自动脱敏 SQL
锁等待	pgsqltoolbox locks --json	等待锁的会话
复制状态	pgsqltoolbox replication --json / slots --json	复制延迟与槽位
参数查询	pgsqltoolbox settings max_connections --json	pg_settings 过滤
生态联动	pgsqltoolbox related --json	mysql/redis/linux/prometheus/deps
WAL 状态	pgsqltoolbox wal --json	WAL 位点与归档配置
VACUUM 状态	pgsqltoolbox vacuum --json	死元组与 vacuum 时间
角色审计	pgsqltoolbox roles --json	角色属性，不读口令哈希
逻辑备份	pgsqltoolbox backup create	pg_dump + manifest + sha256
备份校验	pgsqltoolbox backup verify DIR	sha256 与 manifest 校验
恢复保护	pgsqltoolbox restore DIR --apply --yes	默认演练；生产需 --confirm-production
EOF
  return 0
}

pgtb_cmd ai "AI 机器接口（guide/commands/recipes）" "ai [guide|commands|recipes]" \
  --group "扩展与基础" --risk low
