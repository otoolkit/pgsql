#!/usr/bin/env bash
#
# replication 子命令：查看复制连接/延迟（只读）。

cmd_replication() {
  local __inst="" __json=0 __out=""
  cli_opt_init
  cli_opt __inst --instance -i 1
  cli_opt __json --json
  cli_opts "$@" || return $?
  app_conf_load || return $?
  pgsql_instance_load "$__inst" || return $?
  __out=$(pgsql_query "SELECT pid, COALESCE(usename,''), COALESCE(application_name,''), COALESCE(host(client_addr),''), COALESCE(state,''), COALESCE(sync_state,''), COALESCE(sent_lsn::text,''), COALESCE(replay_lsn::text,''), COALESCE(round(extract(epoch from replay_lag))::bigint,-1) FROM pg_stat_replication ORDER BY application_name") || return $?
  if [ "$__json" = "1" ]; then
    printf '%s\n' "$__out" | pgsql_tsv_lines_to_json pid user app client state sync_state sent_lsn replay_lsn replay_lag_seconds
  else
    printf 'PID\tUSER\tAPP\tCLIENT\tSTATE\tSYNC\tSENT_LSN\tREPLAY_LSN\tLAG_SECONDS\n'
    printf '%s\n' "$__out" | awk 'NF'
  fi
  return 0
}

pgtb_cmd replication "查看复制连接与延迟（只读）" "replication [-i INSTANCE] [--json]" \
  --group "巡检与诊断" --risk low
