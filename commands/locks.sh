#!/usr/bin/env bash
#
# locks 子命令：查看等待锁的会话（只读）。

cmd_locks() {
  local __inst="" __json=0 __out=""
  cli_opt_init
  cli_opt __inst --instance -i 1
  cli_opt __json --json
  cli_opts "$@" || return $?
  app_conf_load || return $?
  pgsql_instance_load "$__inst" || return $?
  __out=$(pgsql_query "SELECT pid, COALESCE(usename,''), COALESCE(wait_event_type,''), COALESCE(wait_event,''), COALESCE(state,''), COALESCE(round(extract(epoch from now()-query_start))::bigint,-1) FROM pg_stat_activity WHERE wait_event_type = 'Lock' ORDER BY query_start") || return $?
  if [ "$__json" = "1" ]; then
    printf '%s\n' "$__out" | pgsql_tsv_lines_to_json pid user wait_type wait_event state seconds
  else
    printf 'PID\tUSER\tWAIT_TYPE\tWAIT_EVENT\tSTATE\tSECONDS\n'
    printf '%s\n' "$__out" | awk 'NF'
  fi
  return 0
}

pgtb_cmd locks "查看等待锁的会话（只读）" "locks [-i INSTANCE] [--json]" \
  --group "巡检与诊断" --risk low
