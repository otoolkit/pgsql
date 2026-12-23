#!/usr/bin/env bash
#
# cheat 子命令：离线命令速查。动作：list（默认）| show TOPIC

cmd_cheat() {
  local __action=""
  cli_opt_init
  cli_opts "$@" || return $?
  __action=${SK_OPTS_LEFT[0]:-list}
  case "$__action" in
    list) cheat_list ;;
    show)
      if [ -z "${SK_OPTS_LEFT[1]:-}" ]; then
        log_error "用法: pgsqltoolbox cheat show <topic>"
        return "$SK_USAGE"
      fi
      cheat_show "${SK_OPTS_LEFT[1]}"
      ;;
    *)
      pgsql_suggest_action "$__action" list show
      return "$SK_USAGE"
      ;;
  esac
  return $?
}

cheat_list() {
  cat <<'EOF'
sql        基础 SQL 与库表查看
locks      锁等待与长事务
replication 复制与槽位
backup     逻辑备份
perf       性能与空间
ops       工具箱只读巡检命令
related   OToolkit 生态联动
EOF
  return 0
}

cheat_show() {
  local __topic=${1:-}
  case "$__topic" in
    sql)
      cat <<'EOF'
SELECT version();
SELECT current_database(), current_user;
SELECT datname FROM pg_database;
SELECT tablename FROM pg_tables WHERE schemaname='public';
EOF
      ;;
    locks)
      cat <<'EOF'
SELECT * FROM pg_locks WHERE NOT granted;
SELECT pid, state, now() - query_start AS dur, query FROM pg_stat_activity WHERE state <> 'idle' ORDER BY dur DESC;
SELECT * FROM pg_blocking_pids(pg_backend_pid());
EOF
      ;;
    replication)
      cat <<'EOF'
SELECT * FROM pg_stat_replication;
SELECT * FROM pg_replication_slots;
SELECT pg_current_wal_lsn();
EOF
      ;;
    backup)
      cat <<'EOF'
pg_dump -Fc -d mydb -f mydb.dump
pg_restore -l mydb.dump
pg_dumpall --globals-only > roles.sql
EOF
      ;;
    perf)
      cat <<'EOF'
SELECT relname, n_live_tup, n_dead_tup FROM pg_stat_user_tables ORDER BY n_dead_tup DESC;
SELECT indexrelname, idx_scan FROM pg_stat_user_indexes ORDER BY idx_scan;
EOF
      ;;
    ops)
      cat <<'EOF'
pgsqltoolbox status --json
pgsqltoolbox databases --json
pgsqltoolbox activity --json
pgsqltoolbox locks --json
pgsqltoolbox replication --json
pgsqltoolbox slots --json
EOF
      ;;
    related)
      cat <<'EOF'
pgsqltoolbox related --json
pgsqltoolbox related
EOF
      ;;
    *)
      pgsql_suggest_action "$__topic" sql locks replication backup perf ops related
      return "$SK_USAGE"
      ;;
  esac
  return 0
}

pgtb_cmd cheat "离线命令速查" "cheat [list|show TOPIC]" \
  --group "收集与工具" --risk low
