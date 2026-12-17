#!/usr/bin/env bash
# PreToolUse(Bash) 훅: 빌드·테스트·설치·서버 실행 명령이 live-log로 감싸져 있지 않으면 막고 사용법을 알려 준다.
INPUT=$(cat)
CMD=$(printf '%s' "$INPUT" | jq -r '.tool_input.command // empty')
[ -z "$CMD" ] && exit 0
case "$CMD" in *live-log*) exit 0 ;; esac

SEP='(^|[;&|(][[:space:]]*)([A-Za-z_][A-Za-z0-9_]*=[^[:space:]]*[[:space:]]+)*'
LONG='((npm|pnpm|yarn|bun)[[:space:]]+(test|t|run|install|i|ci|add|build|start|dev|exec)|npx[[:space:]]|(\./)?gradlew?([[:space:]]|$)|(\./)?mvnw?([[:space:]]|$)|pytest|python3?[[:space:]]+-m[[:space:]]+pytest|cargo[[:space:]]+(build|test|run|install)|go[[:space:]]+(build|test|run|install)|make([[:space:]]|$)|docker[[:space:]]+(build|compose)|pip3?[[:space:]]+install|uv[[:space:]]+(sync|run|pip)|xcodebuild|swift[[:space:]]+(build|test))'

if printf '%s' "$CMD" | grep -Eq "${SEP}${LONG}"; then
  REASON="빌드·테스트·설치·서버 실행 명령은 live-log로 감싸서 실행합니다: ${CLAUDE_PLUGIN_ROOT}/bin/live-log '<표시용 제목>' '<원래 명령>'. 제목에는 비밀 값과 작은따옴표를 넣지 않습니다. 서버는 같은 형태로 run_in_background로 실행합니다. 출력 첫 줄이 로그 경로이고, 끝에 마지막 40줄과 종료 코드가 나옵니다. 더 보려면 다시 실행하지 말고 그 로그를 grep합니다."
  jq -n --arg r "$REASON" '{hookSpecificOutput:{hookEventName:"PreToolUse",permissionDecision:"deny",permissionDecisionReason:$r}}'
fi
exit 0
