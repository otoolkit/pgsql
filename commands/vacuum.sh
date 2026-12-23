#!/usr/bin/env bash
#
# vacuum 子命令：查看表死元组与 vacuum 状态（只读）。

cmd_vacuum() {
  local __inst="" __json=0 __limit=20 __out=""
  cli_opt_init
  cli_opt __inst --instance -i 1
  cli_opt __limit --limit 1
  cli_opt __json --json
  cli_opts "$@" || return $?
  app_conf_load || return $?
  pgsql_instance_load "$__inst" || return $?
  pgsql_is_number "$__limit" || { log_error "limit 必须为非负整数: $__limit"; return "$SK_USAGE"; }
  __out=$(pgsql_query "SELECT schemaname, relname, n_live_tup, n_dead_tup, COALESCE(round(100.0*n_dead_tup/NULLIF(n_live_tup+n_dead_tup,0),1),0), COALESCE(last_vacuum::text,''), COALESCE(last_autovacuum::text,'') FROM pg_stat_user_tables ORDER BY n_dead_tup DESC LIMIT $__limit") || return $?
  if [ "$__json" = "1" ]; then
    printf '%s\n' "$__out" | pgsql_tsv_lines_to_json schema table live_rows dead_rows dead_pct last_vacuum last_autovacuum
  else
    printf 'SCHEMA\tTABLE\tLIVE\tDEAD\tDEAD_PCT\tLAST_VACUUM\tLAST_AUTOVACUUM\n'
    printf '%s\n' "$__out" | awk 'NF'
  fi
  return 0
}

pgtb_cmd vacuum "查看表死元组与 vacuum 状态（只读）" "vacuum [--limit N] [-i INSTANCE] [--json]" \
  --group "巡检与诊断" --risk low
