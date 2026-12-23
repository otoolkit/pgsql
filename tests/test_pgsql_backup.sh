#!/usr/bin/env bash
# pgsql 0.3.0 测试：wal/vacuum/roles + pg_dump 备份/校验/恢复（mock 客户端）。
set -u
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/test_helper.sh"

ENTRY="$TEST_ROOT/bin/pgsqltoolbox"
WORK=$(tmpdir)
export HOME="$WORK/home"
mkdir -p "$HOME" "$WORK/bin"
export PGTB_LOG_DIR="$WORK/logs"
export PGTB_BACKUP_DIR="$WORK/backups"
export FAKE_LOG="$WORK/client.log"
: >"$FAKE_LOG"

cat >"$WORK/bin/fake-psql" <<'SH'
#!/usr/bin/env bash
printf 'PSQL:%s\n' "$*" >>"$FAKE_LOG"
sql=""
file=""
prev=""
for a in "$@"; do
  [ "$prev" = "-c" ] && sql="$a"
  [ "$prev" = "-f" ] && file="$a"
  prev="$a"
done
if [ -n "$file" ]; then printf 'RESTORE_FILE:%s\n' "$file" >>"$FAKE_LOG"; exit 0; fi
case "$sql" in
  *pg_current_wal_lsn*) printf '0/3000000\t000000010000000000000003\ton\tlogical\t1GB\n' ;;
  *pg_stat_user_tables*) printf 'public\torders\t100000\t1500\t1.5\t2026-12-20 10:00:00\t\n' ;;
  *pg_roles*) printf 'monitor\tt\tf\tf\tf\t\n' ;;
  *) printf '1\n' ;;
esac
SH
cat >"$WORK/bin/fake-pg-dump" <<'SH'
#!/usr/bin/env bash
printf 'PGDUMP:%s\n' "$*" >>"$FAKE_LOG"
out=""
prev=""
for a in "$@"; do
  [ "$prev" = "-f" ] && out="$a"
  prev="$a"
done
[ -n "$out" ] || exit 2
printf -- '-- fake pg dump\nCREATE TABLE t(id int);\n' >"$out"
SH
chmod +x "$WORK/bin/fake-psql" "$WORK/bin/fake-pg-dump"
export PGTB_CLIENT="$WORK/bin/fake-psql"
export PGTB_DUMP_BIN="$WORK/bin/fake-pg-dump"
CRED="$WORK/pgpass"
printf '10.0.0.1:5432:business:monitor:pgsecret\n' >"$CRED"
chmod 600 "$CRED"

assert_exit_code 0 "$ENTRY" instance add demo --host 10.0.0.1 --port 5432 --user monitor --database business --credential-file "$CRED"
assert_exit_code 0 "$ENTRY" instance use demo

out=$("$ENTRY" wal --json 2>/dev/null)
assert_contains "$out" '"archive_mode":"on"' "wal archive_mode"
assert_contains "$out" '"wal_level":"logical"' "wal wal_level"

out=$("$ENTRY" vacuum --json 2>/dev/null)
assert_contains "$out" '"table":"orders"' "vacuum table"
assert_contains "$out" '"dead_rows":"1500"' "vacuum dead_rows"

out=$("$ENTRY" roles --json 2>/dev/null)
assert_contains "$out" '"name":"monitor"' "roles name"

bk=$("$ENTRY" backup create 2>/dev/null | awk 'NF { last=$0 } END { print last }')
assert_true test -d "$bk"
assert_true test -f "$bk/dump.sql"
assert_true test -f "$bk/manifest.json"
assert_exit_code 0 "$ENTRY" backup verify "$bk"
out=$("$ENTRY" backup list 2>/dev/null)
assert_contains "$out" "pgdump-" "backup list"

out=$("$ENTRY" restore "$bk" 2>/dev/null)
assert_contains "$out" "mode: dry-run" "restore dry-run"
assert_exit_code 3 "$ENTRY" restore "$bk" --apply
assert_exit_code 0 "$ENTRY" restore "$bk" --apply --yes
assert_contains "$(cat "$FAKE_LOG")" "RESTORE_FILE:" "restore invoked psql -f"

bk2=$("$ENTRY" backup create 2>/dev/null | awk 'NF { last=$0 } END { print last }')
printf -- '-- tampered\n' >>"$bk2/dump.sql"
assert_exit_code 5 "$ENTRY" backup verify "$bk2"

assert_exit_code 0 "$ENTRY" instance add prod --host 10.0.0.1 --port 5432 --user monitor --database business --credential-file "$CRED" --env production
pbk=$("$ENTRY" backup create -i prod 2>/dev/null | awk 'NF { last=$0 } END { print last }')
assert_exit_code 3 "$ENTRY" restore "$pbk" -i prod --apply --yes
assert_exit_code 0 "$ENTRY" restore "$pbk" -i prod --apply --yes --confirm-production prod

assert_not_contains "$(cat "$FAKE_LOG")" "pgsecret" "credential not leaked in args/log"
