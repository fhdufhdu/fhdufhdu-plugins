# fhdufhdu 플러그인 통합 목표

이 문서는 개인 설정과 이 저장소의 플러그인을 하나의 `fhdufhdu` 플러그인으로 합치는 작업의 목표와 범위를 정합니다. 이 작업 초기에 쓴 구현 계획(이력)은 [2026-12-17-fhdufhdu-plugin-plan.md](2026-12-17-fhdufhdu-plugin-plan.md)에 있습니다.

## 왜 하는가

- `~/.claude/CLAUDE.md`, 훅, `~/.claude/bin/live-log`, 개인 스킬, 이 저장소의 플러그인 세 개가 따로 흩어져 있어 다른 PC에서 같은 환경을 만들기 어렵습니다.
- CLAUDE.md가 매 세션 약 1.3k 토큰을 차지하고, 다른 플러그인(superpowers 등)의 스킬과 지시가 서로 겹칩니다.

## 해야 할 일

1. 이 저장소의 `code-explore`, `mac-file-cleanup`, `technical-writing` 플러그인을 `fhdufhdu` 플러그인 하나로 합칩니다.
2. CLAUDE.md의 내용을 `fhdufhdu` 플러그인의 스킬로 옮깁니다. CLAUDE.md가 가리키던 외부 스킬(superpowers, modern-web-guidance, local-envs, interview-me)은 필요한 부분만 떼어 이 플러그인에 맞게 고칩니다.
3. live-log는 플러그인에 넣지 않고, `init`이 예전 live-log 설정(사용자 훅, `~/.claude/bin/live-log`, `~/.claude/hooks/require-live-logs.sh`)을 정리합니다.
4. `init` 스킬 한 번으로 플러그인이 요구하는 설정(의존 도구 확인, 겹치는 플러그인 끄기, 예전 설정 제거, CLAUDE.md 정리)을 끝냅니다.
5. CLAUDE.md는 거의 비우고, 에이전트가 스킬을 스스로 호출하는지 적은 토큰으로 평가합니다.
6. 회사(altools) 내용은 플러그인에 넣지 않고 CLAUDE.md에서도 뺍니다.
7. altools `development` 스킬의 진행 방식(문서 표 → 해당 문서 모두 읽기 → 문서대로 작업 → 대조 → 서브에이전트 지시서에 경로 전달)을 회사 문서 없이 가져옵니다.
8. 목표 문서는 작업 중인 프로젝트의 `docs/intents/`에만 저장하고, 계획 문서는 따로 만들지 않습니다. 구현은 목표 문서를 기준으로 진행합니다.

## 성공 기준

- CLAUDE.md의 내용과 이 저장소의 플러그인이 `fhdufhdu` 플러그인 하나로 등록되고 서로 충돌하지 않습니다.
- `init` 스킬을 한 번 실행하면 플러그인이 요구하는 설정이 끝납니다.
- 외부 스킬은 필요한 부분만 떼어 이 플러그인에 맞게 고쳐 넣습니다.

## 실패 기준

- CLAUDE.md의 내용을 스킬로 옮기지 못합니다.
- 다른 플러그인의 스킬을 그대로 복사합니다.
- 평가에서 에이전트가 맞는 스킬을 호출하지 못합니다.
- 회사 내용이 `fhdufhdu` 플러그인에 들어갑니다.

## 범위 밖

- `~/.claude/skills`의 `agent-desktop`, `agent-desktop-macos` 스킬 이전
- 회사 설정(`altools-session-rules.sh` 훅, `~/.claude/rules/altools-*.md`, altools-guideline 플러그인) 변경. 이 설정은 다른 작업에서 정리합니다.
- superpowers의 나머지 스킬(brainstorming, systematic-debugging 등) 이전
- Codex에서 훅과 MCP 서버 동작 지원(스킬만 지원합니다)
