#!/usr/bin/env bash
#
# databases 子命令：列出数据库、属主与大小（只读）。

cmd_databases() {
  local __inst="" __json=0 __out=""
  cli_opt_init
  cli_opt __inst --instance -i 1
  cli_opt __json --json
  cli_opts "$@" || return $?
  app_conf_load || return $?
  pgsql_instance_load "$__inst" || return $?
  __out=$(pgsql_query "SELECT datname, COALESCE(pg_get_userbyid(datdba),''), pg_size_pretty(pg_database_size(datname)), datallowconn FROM pg_database WHERE NOT datistemplate ORDER BY pg_database_size(datname) DESC") || return $?
  if [ "$__json" = "1" ]; then
    printf '%s\n' "$__out" | pgsql_tsv_lines_to_json name owner size allowconn
  else
    printf 'NAME\tOWNER\tSIZE\tALLOW_CONN\n'
    printf '%s\n' "$__out" | awk 'NF'
  fi
  return 0
}

pgtb_cmd databases "列出数据库、属主与大小（只读）" "databases [-i INSTANCE] [--json]" \
  --group "巡检与诊断" --risk low
