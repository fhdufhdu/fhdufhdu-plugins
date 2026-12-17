#!/usr/bin/env bash
# require-live-logs.sh 훅 테스트: PreToolUse JSON을 넣고 deny 여부와 안내 경로를 확인한다.
ROOT=$(cd "$(dirname "$0")/.." && pwd)
HOOK="$ROOT/hooks/require-live-logs.sh"
FAILS=0

run_hook() {
  jq -n --arg c "$1" '{tool_name:"Bash",tool_input:{command:$c}}' | CLAUDE_PLUGIN_ROOT="$ROOT" bash "$HOOK"
}

expect_deny() {
  local out rc
  out=$(run_hook "$1"); rc=$?
  if [ "$rc" -eq 0 ] \
    && [ "$(printf '%s' "$out" | jq -r '.hookSpecificOutput.permissionDecision')" = deny ] \
    && printf '%s' "$out" | jq -r '.hookSpecificOutput.permissionDecisionReason' | grep -qF "$ROOT/bin/live-log"; then
    echo "PASS deny: $1"
  else
    echo "FAIL deny: $1 (rc=$rc out=$out)"; FAILS=$((FAILS + 1))
  fi
}

expect_allow() {
  local out rc
  out=$(run_hook "$1"); rc=$?
  if [ "$rc" -eq 0 ] && [ -z "$out" ]; then
    echo "PASS allow: $1"
  else
    echo "FAIL allow: $1 (rc=$rc out=$out)"; FAILS=$((FAILS + 1))
  fi
}

expect_deny 'npm test'
expect_deny 'cd app && ./gradlew build'
expect_allow 'ls -la'
expect_allow "live-log 'x' 'npm test'"
expect_allow 'git commit -m "fix: npm install 문서"'

[ "$FAILS" -eq 0 ] || { echo "$FAILS failed"; exit 1; }
echo "all passed"
