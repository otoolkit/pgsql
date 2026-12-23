#!/usr/bin/env bash
#
# restore 子命令：从逻辑备份恢复（默认演练；--apply --yes 落盘，生产实例需 --confirm-production）。

cmd_restore() {
  local __inst="" __json=0 __apply=0 __yes=0 __confirm="" __dir="" __env=""
  cli_opt_init
  cli_opt __inst --instance -i 1
  cli_opt __apply --apply
  cli_opt __yes --yes -y
  cli_opt __confirm --confirm-production 1
  cli_opt __json --json
  cli_opts "$@" || return $?
  app_conf_load || return $?
  pgsql_instance_load "$__inst" || return $?
  __dir=${SK_OPTS_LEFT[0]:-}
  [ -n "$__dir" ] || { log_error "用法: pgsqltoolbox restore BACKUP_DIR [--apply --yes]"; return "$SK_USAGE"; }
  pgsql_backup_verify "$__dir" || return $?
  __env="$PGTB_I_ENV"
  if [ "$__apply" != "1" ]; then
    if [ "$__json" = "1" ]; then
      printf '{"applied":false,"instance":"%s","database":"%s","backup":"%s"}\n' \
        "$(pgsql_json_escape "$PGTB_I_NAME")" "$(pgsql_json_escape "${PGTB_I_DB:-}")" "$(pgsql_json_escape "$__dir")"
    else
      printf 'mode: dry-run\n'
      printf 'instance: %s\n' "$PGTB_I_NAME"
      printf 'database: %s\n' "${PGTB_I_DB:-}"
      printf 'backup: %s\n' "$__dir"
      printf '%s\n' '加 --apply --yes 才会执行恢复（生产实例还需 --confirm-production NAME）'
    fi
    return 0
  fi
  [ "$__yes" = "1" ] || { log_error "危险操作需显式 --yes: restore $__dir"; return "$SK_PRECOND"; }
  case "$__env" in
    production | prod | online)
      if [ "$__confirm" != "$PGTB_I_NAME" ]; then
        log_error "生产实例恢复需 --confirm-production $PGTB_I_NAME"
        return "$SK_PRECOND"
      fi
      ;;
  esac
  pgsql_run_sql_file "$__dir/dump.sql" || return $?
  log_ok "SQL 已恢复到实例: $PGTB_I_NAME"
  if [ "$__json" = "1" ]; then
    printf '{"applied":true,"instance":"%s","database":"%s","backup":"%s"}\n' \
      "$(pgsql_json_escape "$PGTB_I_NAME")" "$(pgsql_json_escape "${PGTB_I_DB:-}")" "$(pgsql_json_escape "$__dir")"
  else
    printf 'applied: %s -> %s\n' "$__dir" "$PGTB_I_NAME"
  fi
  return 0
}

pgtb_cmd restore "从逻辑备份恢复（默认演练；--apply --yes 落盘）" "restore BACKUP_DIR [-i INSTANCE] [--apply] [--yes] [--confirm-production NAME] [--json]" \
  --group "备份与恢复" --risk high
