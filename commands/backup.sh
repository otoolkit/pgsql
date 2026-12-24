#!/usr/bin/env bash
#
# backup 子命令：PostgreSQL 逻辑备份（pg_dump + manifest + sha256）。

cmd_backup() {
  local __inst="" __json=0 __act="" __bk="" __dumpbin="" __rc=0 __sha="" __root="" __first=1
  cli_opt_init
  cli_opt __inst --instance -i 1
  cli_opt __json --json
  cli_opts "$@" || return $?
  app_conf_load || return $?
  __act=${SK_OPTS_LEFT[0]:-list}
  case "$__act" in
    create)
      pgsql_instance_load "$__inst" || return $?
      __dumpbin=$(pgsql_which "$(pgsql_conf PGTB_DUMP_BIN pg_dump)") || { log_error "缺少客户端: $(pgsql_conf PGTB_DUMP_BIN pg_dump)"; return "$SK_PRECOND"; }
      pgsql_new_backup_dir __bk pgdump || return $?
      local -a __a=()
      __a[0]="-h"; __a[1]="${PGTB_I_HOST:-127.0.0.1}"; __a[2]="-p"; __a[3]="${PGTB_I_PORT:-5432}"
      [ -n "${PGTB_I_USER:-}" ] && { __a[${#__a[@]}]="-U"; __a[${#__a[@]}]="$PGTB_I_USER"; }
      [ -n "${PGTB_I_DB:-}" ] && { __a[${#__a[@]}]="-d"; __a[${#__a[@]}]="$PGTB_I_DB"; }
      __a[${#__a[@]}]="-w"; __a[${#__a[@]}]="--format=plain"; __a[${#__a[@]}]="--no-owner"; __a[${#__a[@]}]="--no-privileges"
      __a[${#__a[@]}]="-f"; __a[${#__a[@]}]="$__bk/dump.sql"
      (
        export PGCONNECT_TIMEOUT="${PGTB_CONNECT_TIMEOUT:-5}"
        if [ -n "${PGTB_I_CRED:-}" ]; then export PGPASSFILE="$PGTB_I_CRED"; fi
        if [ -n "${PGTB_I_TLS:-}" ]; then export PGSSLMODE="$PGTB_I_TLS"; fi
        run_timeout "${PGTB_BACKUP_TIMEOUT:-3600}" "$__dumpbin" ${__a[@]+"${__a[@]}"} </dev/null >/dev/null 2>&1
      ) || __rc=$?
      if [ "$__rc" -ne 0 ] || [ ! -s "$__bk/dump.sql" ]; then
        rm -rf "$__bk"
        log_error "pg_dump 失败（rc=${__rc}）"
        return "$SK_ERR"
      fi
      __sha=$(pgsql_sha256_file "$__bk/dump.sql") || { rm -rf "$__bk"; log_error "缺少 sha256 工具"; return "$SK_PRECOND"; }
      printf '{"instance":"%s","database":"%s","created_at":"%s","archive":"dump.sql","sha256":"%s"}\n' \
        "$(pgsql_json_escape "$PGTB_I_NAME")" "$(pgsql_json_escape "${PGTB_I_DB:-}")" "$(date '+%Y-%m-%dT%H:%M:%S%z')" "$__sha" >"$__bk/manifest.json"
      chmod 600 "$__bk/manifest.json" "$__bk/dump.sql" 2>/dev/null || true
      log_ok "逻辑备份已创建: $__bk"
      printf '%s\n' "$__bk"
      ;;
    list)
      pgsql_backup_root __root
      if [ -d "$__root" ]; then find "$__root" -mindepth 1 -maxdepth 1 -type d -name 'pgdump-*' 2>/dev/null | sort; fi
      ;;
    verify)
      __bk=${SK_OPTS_LEFT[1]:-}
      [ -n "$__bk" ] || { log_error "用法: pgsqltoolbox backup verify DIR"; return "$SK_USAGE"; }
      pgsql_backup_verify "$__bk" || return $?
      log_ok "备份校验通过: $__bk"
      if [ "$__json" = "1" ]; then printf '{"verified":true,"path":"%s"}\n' "$(pgsql_json_escape "$__bk")"; else printf 'ok\n'; fi
      ;;
    *) pgsql_suggest_action "$__act" create list verify; return "$SK_USAGE" ;;
  esac
  return 0
}

pgtb_cmd backup "PostgreSQL 逻辑备份（create/list/verify DIR）" "backup [create|list|verify DIR] [-i INSTANCE] [--json]" \
  --group "备份与恢复" --risk low
