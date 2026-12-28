#!/usr/bin/env bash
#
# wal 子命令：查看 WAL 位点与归档配置（只读）。

cmd_wal() {
  local __inst="" __json=0 __out="" __lsn="" __file="" __archive="" __level="" __max=""
  cli_opt_init
  cli_opt __inst --instance -i 1
  cli_opt __json --json
  cli_opts "$@" || return $?
  app_conf_load || return $?
  pgsql_instance_load "$__inst" || return $?
  __out=$(pgsql_query "SELECT pg_current_wal_lsn(), COALESCE(pg_walfile_name(pg_current_wal_lsn()),''), current_setting('archive_mode'), current_setting('wal_level'), current_setting('max_wal_size')") || return $?
  IFS=$'\037' read -r __lsn __file __archive __level __max < <(printf '%s\n' "$__out" | tr $'\t' $'\037')
  if [ "$__json" = "1" ]; then
    printf '{"instance":"%s","current_lsn":"%s","wal_file":"%s","archive_mode":"%s","wal_level":"%s","max_wal_size":"%s"}\n' \
      "$(pgsql_json_escape "$PGTB_I_NAME")" "$(pgsql_json_escape "$__lsn")" "$(pgsql_json_escape "$__file")" \
      "$(pgsql_json_escape "$__archive")" "$(pgsql_json_escape "$__level")" "$(pgsql_json_escape "$__max")"
  else
    printf 'instance: %s\n' "$PGTB_I_NAME"
    printf 'current_lsn: %s\n' "$__lsn"
    printf 'wal_file: %s\n' "$__file"
    printf 'archive_mode: %s\n' "$__archive"
    printf 'wal_level: %s\n' "$__level"
    printf 'max_wal_size: %s\n' "$__max"
  fi
  return 0
}

pgtb_cmd wal "查看 WAL 位点与归档配置（只读）" "wal [-i INSTANCE] [--json]" \
  --group "巡检与诊断" --risk low
