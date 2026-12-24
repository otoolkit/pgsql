#!/usr/bin/env bash
#
# pgsql_query.sh —— PostgreSQL 领域辅助层：实例装载、凭证文件/超时连接、TSV→JSON。

pgsql_which() {
  local __t=${1:-} __base="" __cand=""
  [ -n "$__t" ] || return 1
  case "$__t" in
    */*) [ -x "$__t" ] && { printf '%s\n' "$__t"; return 0; }; return 1 ;;
  esac
  for __base in "${OTOOLKIT_DEPS_DIR:-}" "${PGTB_HOME:-}/deps" "$(pgsql_conf PGTB_DEPS_DIR "")"; do
    [ -n "$__base" ] || continue
    __cand="$__base/bin/$__t"
    if [ -x "$__cand" ]; then printf '%s\n' "$__cand"; return 0; fi
  done
  __cand=$(command -v "$__t" 2>/dev/null) || __cand=""
  if [ -n "$__cand" ]; then printf '%s\n' "$__cand"; return 0; fi
  return 1
}

pgsql_instance_load() {
  local __want=${1:-} __cur="" __name="" __file=""
  if [ -n "$__want" ]; then __name="$__want"; else
    __cur=$(pgsql_instance_current 2>/dev/null) || { log_error "未设置当前实例（pgsqltoolbox instance use NAME）"; return "$SK_PRECOND"; }
    __name="$__cur"
  fi
  __file=$(pgsql_instance_file "$__name") || { log_error "实例名非法: $__name"; return "$SK_USAGE"; }
  [ -r "$__file" ] || { log_error "实例不存在: $__name"; return "$SK_PRECOND"; }
  PGTB_I_NAME="$__name"
  PGTB_I_FILE="$__file"
  PGTB_I_HOST=$(pgsql_profile_get "$__file" PGTB_HOST "127.0.0.1")
  PGTB_I_PORT=$(pgsql_profile_get "$__file" PGTB_PORT "5432")
  PGTB_I_USER=$(pgsql_profile_get "$__file" PGTB_USER "")
  PGTB_I_DB=$(pgsql_profile_get "$__file" PGTB_DATABASE "")
  PGTB_I_CRED=$(pgsql_profile_get "$__file" PGTB_CREDENTIAL_FILE "")
  PGTB_I_TLS=$(pgsql_profile_get "$__file" PGTB_TLS_MODE "")
  PGTB_I_ENV=$(pgsql_profile_get "$__file" PGTB_ENV "")
  return 0
}

# pgsql_query SQL —— 通过 psql 执行只读 SQL，TSV 输出；凭证只通过 PGPASSFILE 传递
pgsql_query() {
  local __sql=${1:-} __bin="" __rc=0 __out="" __host="" __port="" __user="" __db="" __cred="" __tls=""
  local -a __a=()
  [ -n "$__sql" ] || return "$SK_USAGE"
  __bin=$(pgsql_which "$(pgsql_conf PGTB_CLIENT psql)") || { log_error "缺少客户端: $(pgsql_conf PGTB_CLIENT psql)"; return "$SK_PRECOND"; }
  __host=${PGTB_I_HOST:-127.0.0.1}
  __port=${PGTB_I_PORT:-5432}
  __user=${PGTB_I_USER:-}
  __db=${PGTB_I_DB:-}
  __cred=${PGTB_I_CRED:-}
  __tls=${PGTB_I_TLS:-}
  if [ -n "$__cred" ] && [ ! -r "$__cred" ]; then log_error "凭证文件不可读: $__cred"; return "$SK_PRECOND"; fi
  __a[0]="-h"; __a[1]="$__host"; __a[2]="-p"; __a[3]="$__port"
  if [ -n "$__user" ]; then __a[${#__a[@]}]="-U"; __a[${#__a[@]}]="$__user"; fi
  if [ -n "$__db" ]; then __a[${#__a[@]}]="-d"; __a[${#__a[@]}]="$__db"; fi
  __a[${#__a[@]}]="-w"; __a[${#__a[@]}]="-At"; __a[${#__a[@]}]="-F"; __a[${#__a[@]}]=$'\t'
  __a[${#__a[@]}]="-v"; __a[${#__a[@]}]="ON_ERROR_STOP=1"; __a[${#__a[@]}]="-c"; __a[${#__a[@]}]="$__sql"
  __out=$(
    export PGCONNECT_TIMEOUT="${PGTB_CONNECT_TIMEOUT:-5}"
    if [ -n "$__cred" ]; then export PGPASSFILE="$__cred"; fi
    if [ -n "$__tls" ]; then export PGSSLMODE="$__tls"; fi
    run_timeout "${PGTB_QUERY_TIMEOUT:-15}" "$__bin" ${__a[@]+"${__a[@]}"} </dev/null 2>/dev/null
  ) || __rc=$?
  if [ "$__rc" -ne 0 ]; then
    log_error "PostgreSQL 查询失败（rc=${__rc}）"
    return "$SK_NET"
  fi
  printf '%s\n' "$__out"
  return 0
}

# pgsql_redact_sql —— 脱敏 SQL 文本中的口令/密钥字面量
pgsql_redact_sql() {
  sed -E \
    -e "s/([Pp][Aa][Ss][Ss][Ww][Oo][Rr][Dd][[:space:]]*=[[:space:]]*)'[^']*'/\1'?'/g" \
    -e "s/([Tt][Oo][Kk][Ee][Nn][[:space:]]*=[[:space:]]*)'[^']*'/\1'?'/g" \
    -e "s/([Ss][Ee][Cc][Rr][Ee][Tt][[:space:]]*=[[:space:]]*)'[^']*'/\1'?'/g"
}

# pgsql_tsv_lines_to_json —— 从 stdin 读无表头 TSV，KEY1 KEY2 ... 为字段名
pgsql_tsv_lines_to_json() {
  local __keys="$*"
  awk -F '\t' -v keys="$__keys" '
    function esc(s) {
      gsub(/\\/, "\\\\", s)
      gsub(/"/, "\\\"", s)
      gsub(/\r/, " ", s)
      gsub(/\n/, " ", s)
      return s
    }
    BEGIN { n = split(keys, h, " "); printf "[" }
    {
      if (count++ > 0) printf ","
      printf "{"
      for (i = 1; i <= n; i++) {
        v = (i <= NF ? $i : "")
        if (i > 1) printf ","
        printf "\"%s\":\"%s\"", esc(h[i]), esc(v)
      }
      printf "}"
    }
    END { printf "]\n" }
  '
}

pgsql_identifier_ok() {
  case "${1:-}" in '' | *[!A-Za-z0-9_.-]*) return 1 ;; esac
  return 0
}

pgsql_sha256_file() {
  local __f=${1:-}
  [ -r "$__f" ] || return 1
  if command -v sha256sum >/dev/null 2>&1; then sha256sum "$__f" | awk '{print $1}';   elif command -v shasum >/dev/null 2>&1; then shasum -a 256 "$__f" | awk '{print $1}'; else return 1; fi
}

pgsql_backup_manifest_get() {
  local __dir=${1:-} __key=${2:-}
  [ -r "$__dir/manifest.json" ] || return 1
  sed -n 's/.*"'"$__key"'":"\([^"]*\)".*/\1/p' "$__dir/manifest.json" | awk 'NR==1'
}

pgsql_backup_verify() {
  local __dir=${1:-} __expect="" __actual=""
  if [ -z "$__dir" ] || [ ! -d "$__dir" ]; then log_error "备份目录不存在: ${__dir:-<empty>}"; return 3; fi
  if [ ! -r "$__dir/manifest.json" ] || [ ! -r "$__dir/dump.sql" ]; then
    log_error "备份缺少 manifest.json 或 dump.sql: $__dir"; return 3
  fi
  __expect=$(pgsql_backup_manifest_get "$__dir" sha256) || __expect=""
  if [ -z "$__expect" ]; then log_error "备份 manifest 缺少 sha256: $__dir"; return 5; fi
  __actual=$(pgsql_sha256_file "$__dir/dump.sql") || { log_error "缺少 sha256 工具"; return 3; }
  if [ "$__actual" != "$__expect" ]; then log_error "备份 sha256 不匹配: 期望 $__expect 实际 $__actual"; return 5; fi
  return 0
}

pgsql_run_sql_file() {
  local __file=${1:-} __bin="" __rc=0 __host="" __port="" __user="" __db="" __cred="" __tls=""
  local -a __a=()
  [ -r "$__file" ] || { log_error "SQL 文件不可读: $__file"; return "$SK_PRECOND"; }
  __bin=$(pgsql_which "$(pgsql_conf PGTB_CLIENT psql)") || { log_error "缺少客户端: $(pgsql_conf PGTB_CLIENT psql)"; return "$SK_PRECOND"; }
  __host=${PGTB_I_HOST:-127.0.0.1}
  __port=${PGTB_I_PORT:-5432}
  __user=${PGTB_I_USER:-}
  __db=${PGTB_I_DB:-}
  __cred=${PGTB_I_CRED:-}
  __tls=${PGTB_I_TLS:-}
  if [ -n "$__cred" ] && [ ! -r "$__cred" ]; then log_error "凭证文件不可读: $__cred"; return "$SK_PRECOND"; fi
  __a[0]="-h"; __a[1]="$__host"; __a[2]="-p"; __a[3]="$__port"
  if [ -n "$__user" ]; then __a[${#__a[@]}]="-U"; __a[${#__a[@]}]="$__user"; fi
  if [ -n "$__db" ]; then __a[${#__a[@]}]="-d"; __a[${#__a[@]}]="$__db"; fi
  __a[${#__a[@]}]="-w"; __a[${#__a[@]}]="-v"; __a[${#__a[@]}]="ON_ERROR_STOP=1"
  __a[${#__a[@]}]="-f"; __a[${#__a[@]}]="$__file"
  (
    export PGCONNECT_TIMEOUT="${PGTB_CONNECT_TIMEOUT:-5}"
    if [ -n "$__cred" ]; then export PGPASSFILE="$__cred"; fi
    if [ -n "$__tls" ]; then export PGSSLMODE="$__tls"; fi
    run_timeout "${PGTB_RESTORE_TIMEOUT:-3600}" "$__bin" ${__a[@]+"${__a[@]}"} </dev/null >/dev/null 2>&1
  ) || __rc=$?
  if [ "$__rc" -ne 0 ]; then log_error "PostgreSQL 恢复执行失败（rc=${__rc}）"; return "$SK_NET"; fi
  return 0
}
