#!/usr/bin/env bash
# init 스킬의 check.sh 테스트: 임시 HOME과 설정 파일로 항목별 OK/TODO/WARN을 확인한다.
ROOT=$(cd "$(dirname "$0")/.." && pwd)
CHECK="$ROOT/skills/init/scripts/check.sh"
FAILS=0
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

HOME_DIRTY="$TMP/home-dirty"; HOME_CLEAN="$TMP/home-clean"
mkdir -p "$HOME_DIRTY/.claude/bin" "$HOME_DIRTY/.claude/hooks" "$HOME_DIRTY/.claude/skills/interview-me" "$HOME_CLEAN/.claude"
touch "$HOME_DIRTY/.claude/bin/live-log" "$HOME_DIRTY/.claude/hooks/require-live-logs.sh"
printf '기존 본문\n' > "$HOME_DIRTY/.claude/CLAUDE.md"
printf '<!-- fhdufhdu:start -->\n본문\n<!-- fhdufhdu:end -->\n' > "$HOME_CLEAN/.claude/CLAUDE.md"

cat > "$TMP/dirty.json" <<'JSON'
{"enabledPlugins":{"code-explore@fhdufhdu":true,"mac-file-cleanup@fhdufhdu":true,"technical-writing@fhdufhdu":false,"superpowers@claude-plugins-official":true,"modern-web-guidance@claude-plugins-official":true,"local-envs@local-envs":true},
"hooks":{"PreToolUse":[{"matcher":"Bash","hooks":[{"type":"command","command":"bash '/Users/x/.claude/hooks/require-live-logs.sh'","timeout":10}]}]}}
JSON
cat > "$TMP/clean.json" <<'JSON'
{"enabledPlugins":{"code-explore@fhdufhdu":false,"superpowers@claude-plugins-official":false,"fhdufhdu@fhdufhdu":true},"hooks":{}}
JSON

# 필요한 도구만 담은 PATH를 만든다.
mkbin() { # $1=디렉터리 $2...=넣을 명령
  local d=$1; shift; mkdir -p "$d"
  for c in "$@"; do ln -sf "$(command -v "$c")" "$d/$c"; done
}
BASE_CMDS="bash jq rg ast-grep gsed python3 npx le trash dirname cat grep"
mkbin "$TMP/bin-full" $BASE_CMDS
mkbin "$TMP/bin-nole" ${BASE_CMDS/ le/}

run() { # $1=PATH용 bin $2=설정 $3=HOME
  PATH="$1" bash "$CHECK" --settings "$2" --home "$3"
}

expect_line() { # $1=설명 $2=출력 $3=정규식
  if printf '%s\n' "$2" | grep -Eq "$3"; then echo "PASS $1"
  else echo "FAIL $1 (pattern: $3)"; printf '%s\n' "$2" | sed 's/^/  | /'; FAILS=$((FAILS + 1)); fi
}

OUT=$(run "$TMP/bin-full" "$TMP/dirty.json" "$HOME_DIRTY"); RC=$?
[ "$RC" -eq 0 ] && echo "PASS dirty: exit 0" || { echo "FAIL dirty: exit $RC"; FAILS=$((FAILS + 1)); }
for k in old-plugins overlap-plugins user-hook old-files claude-md; do
  expect_line "dirty: TODO $k" "$OUT" "^TODO $k "
done
expect_line "dirty: OK deps" "$OUT" "^OK deps "
expect_line "dirty: old-plugins lists enabled only" "$OUT" "^TODO old-plugins .*code-explore@fhdufhdu"
# macOS 기본 bash 3.2는 UTF-8 로캘에서 변수 바로 뒤의 한글 바이트까지 변수 이름으로 읽는다.
OUT=$(LC_ALL=en_US.UTF-8 PATH="$TMP/bin-full" /bin/bash "$CHECK" --settings "$TMP/dirty.json" --home "$HOME_DIRTY")
expect_line "dirty: user-hook count in bash 3.2 UTF-8" "$OUT" "^TODO user-hook .*\(1개\)$"
if printf '%s\n' "$OUT" | grep "^TODO old-plugins" | grep -q technical-writing; then
  echo "FAIL dirty: disabled plugin listed"; FAILS=$((FAILS + 1)); else echo "PASS dirty: disabled plugin not listed"; fi

OUT=$(run "$TMP/bin-full" "$TMP/clean.json" "$HOME_CLEAN"); RC=$?
[ "$RC" -eq 0 ] && echo "PASS clean: exit 0" || { echo "FAIL clean: exit $RC"; FAILS=$((FAILS + 1)); }
for k in deps old-plugins overlap-plugins user-hook old-files claude-md; do
  expect_line "clean: OK $k" "$OUT" "^OK $k "
done
ORDER=$(printf '%s\n' "$OUT" | awk '{print $2}' | tr '\n' ' ')
[ "$ORDER" = "deps old-plugins overlap-plugins user-hook old-files claude-md " ] \
  && echo "PASS clean: item order" || { echo "FAIL clean: order '$ORDER'"; FAILS=$((FAILS + 1)); }

OUT=$(run "$TMP/bin-nole" "$TMP/clean.json" "$HOME_CLEAN"); RC=$?
[ "$RC" -eq 0 ] && echo "PASS no-le: exit 0" || { echo "FAIL no-le: exit $RC"; FAILS=$((FAILS + 1)); }
expect_line "no-le: WARN deps includes le" "$OUT" "^WARN deps .*\ble\b"

OUT=$(run "$TMP/bin-full" "$TMP/missing.json" "$HOME_CLEAN"); RC=$?
[ "$RC" -eq 0 ] && echo "PASS missing settings: exit 0" || { echo "FAIL missing settings: exit $RC"; FAILS=$((FAILS + 1)); }
expect_line "missing settings: OK old-plugins" "$OUT" "^OK old-plugins "

mkbin "$TMP/bin-nojq" ${BASE_CMDS/ jq/}
OUT=$(run "$TMP/bin-nojq" "$TMP/dirty.json" "$HOME_CLEAN"); RC=$?
[ "$RC" -eq 0 ] && echo "PASS no-jq: exit 0" || { echo "FAIL no-jq: exit $RC"; FAILS=$((FAILS + 1)); }
expect_line "no-jq: WARN deps includes jq" "$OUT" "^WARN deps .*\bjq\b"
expect_line "no-jq: WARN old-plugins jq 없음" "$OUT" "^WARN old-plugins .*jq 없음"

printf '{ not json' > "$TMP/broken.json"
OUT=$(run "$TMP/bin-full" "$TMP/broken.json" "$HOME_CLEAN"); RC=$?
[ "$RC" -eq 0 ] && echo "PASS broken settings: exit 0" || { echo "FAIL broken settings: exit $RC"; FAILS=$((FAILS + 1)); }
for k in old-plugins overlap-plugins user-hook; do
  expect_line "broken settings: WARN $k" "$OUT" "^WARN $k .*설정 파일을 읽지 못함"
done

[ "$FAILS" -eq 0 ] || { echo "$FAILS failed"; exit 1; }
echo "all passed"
