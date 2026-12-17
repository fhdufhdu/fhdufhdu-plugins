#!/usr/bin/env bash
# fhdufhdu 플러그인 초기 설정 점검(읽기 전용). 항목마다 "OK|WARN|TODO <항목> <설명>" 한 줄을 출력하고 항상 0으로 끝난다.
# 사용: check.sh [--settings <경로>] [--home <경로>]
SETTINGS="$HOME/.claude/settings.json"
HOME_DIR="$HOME"
while [ $# -gt 0 ]; do
  case "$1" in
    --settings) SETTINGS="$2"; shift 2 ;;
    --home) HOME_DIR="$2"; shift 2 ;;
    *) shift ;;
  esac
done

# 1. deps
missing=""
for c in rg ast-grep gsed jq python3 npx le trash; do
  command -v "$c" >/dev/null 2>&1 || missing="$missing $c"
done
if [ -n "$missing" ]; then
  echo "WARN deps 없는 도구:$missing"
else
  echo "OK deps 필요한 도구가 모두 있음"
fi

# 설정 기반 항목: jq가 없으면 WARN으로 보고한다.
have_jq=1; command -v jq >/dev/null 2>&1 || have_jq=0
if [ "$have_jq" -eq 1 ]; then
  bad_settings=0
  if [ ! -f "$SETTINGS" ]; then
    settings_json='{}'
  elif jq -e . "$SETTINGS" >/dev/null 2>&1; then
    settings_json=$(cat "$SETTINGS")
  else
    settings_json='{}'; bad_settings=1
  fi
  enabled() { # $@=플러그인 ID들 → 켜져 있는 ID를 공백으로 이어 출력
    local id
    for id in "$@"; do
      [ "$(printf '%s' "$settings_json" | jq -r --arg id "$id" '(.enabledPlugins // {})[$id] // false')" = true ] && printf '%s ' "$id"
    done
  }
fi

report_plugins() { # $1=항목 $2=설명 $3...=플러그인 ID들
  local item=$1 desc=$2 on; shift 2
  if [ "$have_jq" -eq 0 ]; then echo "WARN $item jq 없음"; return; fi
  if [ "$bad_settings" -eq 1 ]; then echo "WARN $item 설정 파일을 읽지 못함"; return; fi
  on=$(enabled "$@")
  if [ -n "$on" ]; then echo "TODO $item $desc: ${on% }"; else echo "OK $item 켜진 항목 없음"; fi
}

report_plugins old-plugins "예전 플러그인이 켜져 있음" \
  code-explore@fhdufhdu mac-file-cleanup@fhdufhdu technical-writing@fhdufhdu
report_plugins overlap-plugins "겹치는 플러그인이 켜져 있음" \
  superpowers@claude-plugins-official modern-web-guidance@claude-plugins-official local-envs@local-envs

# 4. user-hook
if [ "$have_jq" -eq 0 ]; then
  echo "WARN user-hook jq 없음"
elif [ "$bad_settings" -eq 1 ]; then
  echo "WARN user-hook 설정 파일을 읽지 못함"
else
  n=$(printf '%s' "$settings_json" | jq '[.hooks // {} | .. | objects | .command? | strings | select(contains("require-live-logs.sh"))] | length')
  if [ "${n:-0}" -gt 0 ]; then echo "TODO user-hook 사용자 설정에 require-live-logs.sh 훅이 있음 (${n}개)"
  else echo "OK user-hook 사용자 설정에 해당 훅 없음"; fi
fi

# 5. old-files
found=""
for f in .claude/bin/live-log .claude/hooks/require-live-logs.sh .claude/skills/interview-me; do
  [ -e "$HOME_DIR/$f" ] && found="$found ~/$f"
done
if [ -n "$found" ]; then echo "TODO old-files 예전 파일이 있음:$found"; else echo "OK old-files 예전 파일 없음"; fi

# 6. claude-md
if grep -qF '<!-- fhdufhdu:start -->' "$HOME_DIR/.claude/CLAUDE.md" 2>/dev/null; then
  echo "OK claude-md fhdufhdu 표식이 있음"
else
  echo "TODO claude-md ~/.claude/CLAUDE.md에 fhdufhdu 표식이 없음"
fi
exit 0
