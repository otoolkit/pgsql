#!/usr/bin/env bash
#
# bootstrap.sh —— PgSQLToolbox 基础层入口（给别人引用的唯一入口）。
# 只装配能力，不装配界面；公开 API（pgsql_* / pgtb_*）破坏性改动会升 PGTB_API_VERSION。

__pgtb_self=${BASH_SOURCE[0]}
while [ -L "$__pgtb_self" ]; do
  __pgtb_linkdir=$(cd -P "$(dirname "$__pgtb_self")" &>/dev/null && pwd)
  __pgtb_self=$(readlink "$__pgtb_self")
  case "$__pgtb_self" in
    /*) ;;
    *) __pgtb_self="$__pgtb_linkdir/$__pgtb_self" ;;
  esac
done
PGTB_ROOT="$(cd -P "$(dirname "$__pgtb_self")/.." &>/dev/null && pwd)"
export PGTB_ROOT
unset __pgtb_self __pgtb_linkdir

PGTB_HOME="${PGTB_HOME:-$PGTB_ROOT}"
export PGTB_HOME

PGTB_API_VERSION=1
export PGTB_API_VERSION

. "$PGTB_ROOT/lib/find_shellkit.sh"
if ! load_shellkit "$PGTB_ROOT" "$PGTB_HOME"; then
  return 3 2>/dev/null || exit 3
fi

. "$PGTB_ROOT/lib/pgsql.sh"
. "$PGTB_ROOT/lib/pgsql_query.sh"
. "$PGTB_ROOT/lib/registry.sh"

if ! declare -F _t >/dev/null 2>&1; then
  _t() { printf '%s' "${1:-}"; }
fi
