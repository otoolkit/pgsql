#!/usr/bin/env bash
# pgsql 领域命令测试：mock psql，离线运行；验证 JSON 契约、SQL 注入拒绝与口令脱敏。
set -u
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/test_helper.sh"

ENTRY="$TEST_ROOT/bin/pgsqltoolbox"
WORK=$(tmpdir)
export HOME="$WORK/home"
mkdir -p "$HOME" "$WORK/bin"
export PGTB_LOG_DIR="$WORK/logs"
export FAKE_LOG="$WORK/psql.log"
: >"$FAKE_LOG"

cat >"$WORK/bin/fake-psql" <<'SH'
#!/usr/bin/env bash
printf 'ARGS:%s\n' "$*" >>"$FAKE_LOG"
sql=""
prev=""
for a in "$@"; do
  [ "$prev" = "-c" ] && sql="$a"
  prev="$a"
done
case "$sql" in
  *pg_is_in_recovery*) printf '16.4\tf\t12345\t100\t5\tUTF8\n' ;;
  *"wait_event_type = 'Lock'"*) printf '456\tapp\tLock\trelation\tactive\t12\n' ;;
  *"left(query, 160)"*) printf '100\tmonitor\tpsql\t10.0.0.9\tactive\t\t\t3\tSELECT * FROM users WHERE password='"'"'supersecret'"'"'\n' ;;
  *"FROM pg_stat_activity"*) printf '100\tmonitor\tpsql\t10.0.0.9\tactive\t\t\t3\n' ;;
  *pg_replication_slots*) printf 'slot1\tphysical\tt\t\t0/3000000\n' ;;
  *pg_stat_replication*) printf '789\trepl\tsub1\t10.0.0.2\tstreaming\tasync\t0/4000000\t0/3FFFF00\t1\n' ;;
  *"FROM pg_database"*) printf 'business\tpostgres\t42 MB\tt\npostgres\tpostgres\t8 MB\tt\n' ;;
  *"FROM pg_class"*) printf 'public\torders\t100000\t120 MB\npublic\tusers\t5000\t8 MB\n' ;;
  *"FROM pg_settings"*) printf 'max_connections\t100\t\tdefault\n' ;;
  *) printf '1\n' ;;
esac
SH
chmod +x "$WORK/bin/fake-psql"
export PGTB_CLIENT="$WORK/bin/fake-psql"
CRED="$WORK/pgpass"
printf '10.0.0.1:5432:business:monitor:pgsecret\n' >"$CRED"
chmod 600 "$CRED"

assert_exit_code 0 "$ENTRY" instance add demo --host 10.0.0.1 --port 5432 --user monitor --database business --credential-file "$CRED"
assert_exit_code 0 "$ENTRY" instance use demo

out=$("$ENTRY" status --json 2>/dev/null)
assert_contains "$out" '"version":"16.4"' "status version"
assert_contains "$out" '"role":"primary"' "status role"
assert_contains "$out" '"uptime_seconds":12345' "status uptime"

out=$("$ENTRY" databases --json 2>/dev/null)
assert_contains "$out" '"name":"business"' "databases name"
assert_contains "$out" '"size":"42 MB"' "databases size"

out=$("$ENTRY" tables --json 2>/dev/null)
assert_contains "$out" '"table":"orders"' "tables table"
assert_exit_code 2 "$ENTRY" tables 'bad;name'

out=$("$ENTRY" activity --json 2>/dev/null)
assert_contains "$out" '"pid":"100"' "activity pid"
out=$("$ENTRY" activity --full --json 2>/dev/null)
assert_contains "$out" "password='?'" "activity redacts password"
assert_not_contains "$out" "supersecret" "activity no secret"

out=$("$ENTRY" locks --json 2>/dev/null)
assert_contains "$out" '"wait_type":"Lock"' "locks wait type"

out=$("$ENTRY" replication --json 2>/dev/null)
assert_contains "$out" '"sync_state":"async"' "replication sync_state"

out=$("$ENTRY" slots --json 2>/dev/null)
assert_contains "$out" '"slot_name":"slot1"' "slots slot_name"

out=$("$ENTRY" settings max_connections --json 2>/dev/null)
assert_contains "$out" '"name":"max_connections"' "settings name"
assert_exit_code 2 "$ENTRY" settings "x'; DROP"

out=$("$ENTRY" related --json 2>/dev/null)
assert_contains "$out" '"cli":"mysqltoolbox"' "related mysql"
assert_contains "$out" '"cli":"redistoolbox"' "related redis"

assert_exit_code 3 "$ENTRY" status -i no-such
assert_not_contains "$(cat "$FAKE_LOG")" "pgsecret" "credential not passed in args"
assert_not_contains "$(cat "$FAKE_LOG")" "password=" "credential not passed in args/password flag"
