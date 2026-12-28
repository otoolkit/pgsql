#!/usr/bin/env bash
#
# status 子命令：实例基础状态（版本、角色、运行时长、连接数）。

cmd_status() {
  local __inst="" __json=0 __out="" __ver="" __rec="" __up="" __max="" __conn="" __enc="" __role=""
  cli_opt_init
  cli_opt __inst --instance -i 1
  cli_opt __json --json
  cli_opts "$@" || return $?
  app_conf_load || return $?
  pgsql_instance_load "$__inst" || return $?
  __out=$(pgsql_query "SELECT current_setting('server_version'), pg_is_in_recovery(), COALESCE(round(extract(epoch from now()-pg_postmaster_start_time()))::bigint,0), current_setting('max_connections'), (SELECT count(*) FROM pg_stat_activity), COALESCE(current_setting('server_encoding'),'')") || return $?
  IFS=$'\037' read -r __ver __rec __up __max __conn __enc < <(printf '%s\n' "$__out" | tr $'\t' $'\037')
  case "$__rec" in t | true | on | 1) __role="standby"; __rec="true" ;; *) __role="primary"; __rec="false" ;; esac
  if [ "$__json" = "1" ]; then
    printf '{"instance":"%s","version":"%s","role":"%s","in_recovery":%s,"uptime_seconds":%s,"max_connections":%s,"connections":%s,"encoding":"%s"}\n' \
      "$(pgsql_json_escape "$PGTB_I_NAME")" "$(pgsql_json_escape "$__ver")" "$__role" "$__rec" \
      "${__up:-0}" "${__max:-0}" "${__conn:-0}" "$(pgsql_json_escape "$__enc")"
  else
    printf 'instance: %s\n' "$PGTB_I_NAME"
    printf 'version: %s\n' "$__ver"
    printf 'role: %s\n' "$__role"
    printf 'uptime_seconds: %s\n' "$__up"
    printf 'max_connections: %s\n' "$__max"
    printf 'connections: %s\n' "$__conn"
    printf 'encoding: %s\n' "$__enc"
  fi
  return 0
}

pgtb_cmd status "实例基础状态（只读）" "status [-i INSTANCE] [--json]" \
  --group "巡检与诊断" --risk low
