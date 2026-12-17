#!/usr/bin/env bash
# bin/live-log 테스트: 종료 코드 전달, 로그 경로 출력, 인자 검사를 확인한다.
ROOT=$(cd "$(dirname "$0")/.." && pwd)
LIVE_LOG="$ROOT/bin/live-log"
export LIVE_LOG_DIR=$(mktemp -d)
trap 'rm -rf "$LIVE_LOG_DIR"' EXIT
FAILS=0

check() {
  if [ "$2" = ok ]; then echo "PASS $1"; else echo "FAIL $1"; FAILS=$((FAILS + 1)); fi
}

OUT=$("$LIVE_LOG" '제목 공백' 'echo hi; exit 3'); RC=$?
[ "$RC" -eq 3 ] && check 'exit code passthrough' ok || check "exit code passthrough (rc=$RC)" bad
FIRST=$(printf '%s\n' "$OUT" | head -n 1)
[ -f "$FIRST" ] && check 'first line is existing log path' ok || check "first line is log path ($FIRST)" bad
case "$FIRST" in "$LIVE_LOG_DIR"/*) check 'log under LIVE_LOG_DIR' ok ;; *) check 'log under LIVE_LOG_DIR' bad ;; esac
printf '%s\n' "$OUT" | grep -qx hi && check 'output contains hi' ok || check 'output contains hi' bad

"$LIVE_LOG" only-one >/dev/null 2>&1; RC=$?
[ "$RC" -eq 64 ] && check 'wrong arg count -> 64' ok || check "wrong arg count (rc=$RC)" bad

[ "$FAILS" -eq 0 ] || { echo "$FAILS failed"; exit 1; }
echo "all passed"
