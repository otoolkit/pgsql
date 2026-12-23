#!/usr/bin/env bash
#
# tables 子命令：列出当前库或指定库中的表与近似行数/大小（只读）。

cmd_tables() {
  local __inst="" __json=0 __limit=20 __db="" __out=""
  cli_opt_init
  cli_opt __inst --instance -i 1
  cli_opt __limit --limit 1
  cli_opt __json --json
  cli_opts "$@" || return $?
  app_conf_load || return $?
  pgsql_instance_load "$__inst" || return $?
  __db=${SK_OPTS_LEFT[0]:-}
  if [ -n "$__db" ]; then
    pgsql_identifier_ok "$__db" || { log_error "库名非法: $__db"; return "$SK_USAGE"; }
    PGTB_I_DB="$__db"
  fi
  pgsql_is_number "$__limit" || { log_error "limit 必须为非负整数: $__limit"; return "$SK_USAGE"; }
  __out=$(pgsql_query "SELECT n.nspname, c.relname, c.reltuples::bigint, pg_size_pretty(pg_total_relation_size(c.oid)) FROM pg_class c JOIN pg_namespace n ON n.oid=c.relnamespace WHERE c.relkind IN ('r','p') AND n.nspname NOT IN ('pg_catalog','information_schema') ORDER BY pg_total_relation_size(c.oid) DESC LIMIT $__limit") || return $?
  if [ "$__json" = "1" ]; then
    printf '%s\n' "$__out" | pgsql_tsv_lines_to_json schema table estimate_rows size
  else
    printf 'SCHEMA\tTABLE\tESTIMATE_ROWS\tSIZE\n'
    printf '%s\n' "$__out" | awk 'NF'
  fi
  return 0
}

pgtb_cmd tables "列出表与近似行数/大小（只读）" "tables [DB] [--limit N] [-i INSTANCE] [--json]" \
  --group "巡检与诊断" --risk low
