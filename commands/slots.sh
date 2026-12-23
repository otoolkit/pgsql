#!/usr/bin/env bash
#
# slots 子命令：查看复制槽（只读）。

cmd_slots() {
  local __inst="" __json=0 __out=""
  cli_opt_init
  cli_opt __inst --instance -i 1
  cli_opt __json --json
  cli_opts "$@" || return $?
  app_conf_load || return $?
  pgsql_instance_load "$__inst" || return $?
  __out=$(pgsql_query "SELECT slot_name, slot_type, active, COALESCE(plugin,''), COALESCE(restart_lsn::text,'') FROM pg_replication_slots ORDER BY slot_name") || return $?
  if [ "$__json" = "1" ]; then
    printf '%s\n' "$__out" | pgsql_tsv_lines_to_json slot_name slot_type active plugin restart_lsn
  else
    printf 'SLOT\tTYPE\tACTIVE\tPLUGIN\tRESTART_LSN\n'
    printf '%s\n' "$__out" | awk 'NF'
  fi
  return 0
}

pgtb_cmd slots "查看复制槽（只读）" "slots [-i INSTANCE] [--json]" \
  --group "巡检与诊断" --risk low
