#!/usr/bin/env bash
#
# activity 子命令：查看数据库会话/活动 SQL（默认不取 SQL 文本，--full 脱敏显示）。

cmd_activity() {
  local __inst="" __json=0 __limit=20 __full=0 __out="" __sql=""
  cli_opt_init
  cli_opt __inst --instance -i 1
  cli_opt __limit --limit 1
  cli_opt __full --full
  cli_opt __json --json
  cli_opts "$@" || return $?
  app_conf_load || return $?
  pgsql_instance_load "$__inst" || return $?
  pgsql_is_number "$__limit" || { log_error "limit 必须为非负整数: $__limit"; return "$SK_USAGE"; }
  __sql="SELECT pid, COALESCE(usename,''), COALESCE(application_name,''), COALESCE(host(client_addr),''), COALESCE(state,''), COALESCE(wait_event_type,''), COALESCE(wait_event,''), COALESCE(round(extract(epoch from now()-query_start))::bigint,-1)"
  if [ "$__full" = "1" ]; then __sql="$__sql, left(query, 160)"; fi
  __sql="$__sql FROM pg_stat_activity WHERE pid <> pg_backend_pid() ORDER BY query_start NULLS LAST LIMIT $__limit"
  __out=$(pgsql_query "$__sql") || return $?
  if [ "$__full" = "1" ]; then __out=$(printf '%s\n' "$__out" | pgsql_redact_sql); fi
  if [ "$__json" = "1" ]; then
    if [ "$__full" = "1" ]; then
      printf '%s\n' "$__out" | pgsql_tsv_lines_to_json pid user app client state wait_type wait_event seconds query
    else
      printf '%s\n' "$__out" | pgsql_tsv_lines_to_json pid user app client state wait_type wait_event seconds
    fi
  else
    if [ "$__full" = "1" ]; then
      printf 'PID\tUSER\tAPP\tCLIENT\tSTATE\tWAIT_TYPE\tWAIT\tSECONDS\tQUERY\n'
    else
      printf 'PID\tUSER\tAPP\tCLIENT\tSTATE\tWAIT_TYPE\tWAIT\tSECONDS\n'
    fi
    printf '%s\n' "$__out" | awk 'NF'
  fi
  return 0
}

pgtb_cmd activity "查看会话与活动 SQL（只读）" "activity [--full] [--limit N] [-i INSTANCE] [--json]" \
  --group "巡检与诊断" --risk low
