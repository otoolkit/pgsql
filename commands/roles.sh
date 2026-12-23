#!/usr/bin/env bash
#
# roles 子命令：查看角色与权限属性（不读取口令哈希，只读）。

cmd_roles() {
  local __inst="" __json=0 __out=""
  cli_opt_init
  cli_opt __inst --instance -i 1
  cli_opt __json --json
  cli_opts "$@" || return $?
  app_conf_load || return $?
  pgsql_instance_load "$__inst" || return $?
  __out=$(pgsql_query "SELECT rolname, rolsuper, rolcanlogin, rolcreaterole, rolcreatedb, COALESCE(rolvaliduntil::text,'') FROM pg_roles ORDER BY rolname") || return $?
  if [ "$__json" = "1" ]; then
    printf '%s\n' "$__out" | pgsql_tsv_lines_to_json name superuser can_login create_role create_db valid_until
  else
    printf 'NAME\tSUPERUSER\tCAN_LOGIN\tCREATE_ROLE\tCREATE_DB\tVALID_UNTIL\n'
    printf '%s\n' "$__out" | awk 'NF'
  fi
  return 0
}

pgtb_cmd roles "查看角色与权限属性（只读）" "roles [-i INSTANCE] [--json]" \
  --group "安全审计" --risk low
