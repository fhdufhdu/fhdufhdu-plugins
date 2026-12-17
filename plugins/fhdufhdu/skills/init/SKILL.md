---
name: init
description: "fhdufhdu 플러그인 초기 설정을 점검하고 승인받아 정리한다(도구, 예전 플러그인·훅·파일, CLAUDE.md). 'fhdufhdu 플러그인 초기 설정해줘', '플러그인 설정 점검해줘', '예전 설정 정리해줘'에 사용한다."
---

# 초기 설정

점검 스크립트로 현재 상태를 읽고, 사용자가 승인한 항목만 정리한다. 점검은 읽기 전용이고, 변경은 승인 뒤에만 한다.

## 1. 점검

`bash <이 SKILL.md 폴더>/scripts/check.sh`를 실행하고 출력을 표로 보여 준다. 한 줄이 `OK|WARN|TODO <항목> <설명>` 하나다.

| 항목 | 뜻 |
|---|---|
| `deps` | `rg`, `ast-grep`, `gsed`, `jq`, `python3`, `npx`, `le`, `trash` 중 없는 것 |
| `old-plugins` | 예전 플러그인 `code-explore@fhdufhdu`, `mac-file-cleanup@fhdufhdu`, `technical-writing@fhdufhdu`가 켜져 있음 |
| `overlap-plugins` | `superpowers@claude-plugins-official`, `modern-web-guidance@claude-plugins-official`, `local-envs@local-envs`가 켜져 있음 |
| `user-hook` | 사용자 설정에 `require-live-logs.sh` 훅이 있음 |
| `old-files` | `~/.claude/bin/live-log`, `~/.claude/hooks/require-live-logs.sh`, `~/.claude/skills/interview-me`가 있음 |
| `claude-md` | `~/.claude/CLAUDE.md`에 `<!-- fhdufhdu:start -->` 표식이 없음 |

`WARN deps`는 설치 명령만 안내한다. `brew install ripgrep ast-grep gnu-sed jq`를 알리고(`trash`가 없으면 macOS 14 이하는 `brew install trash`도 안내한다), `le`는 local-envs 저장소의 README를 가리킨다.

## 2. 확인

`TODO` 항목마다 할 조치를 한 번의 질문으로 묶어 확인받는다. `overlap-plugins`의 superpowers를 끄면 brainstorming, systematic-debugging 등 이 플러그인에 없는 스킬도 함께 사라진다. 이 영향을 질문에 함께 보여 주고 플러그인별로 끌지 고르게 한다. `TODO`가 없으면 5단계로 간다.

## 3. 적용

승인받은 항목만 적용한다.

- **플러그인 끄기**: 켜진 ID마다 `claude plugin disable <ID>`를 실행한다.
- **사용자 훅 제거**: 먼저 `~/.claude/settings.json`을 `settings.json.bak-<날짜-시각>`(`date +%Y%m%d-%H%M%S`)로 복사한다. 그다음 `jq`로 `command`에 `require-live-logs.sh`가 들어간 훅 항목만 지운다. 훅이 모두 빠진 matcher 묶음을 지우고, 비어 버린 이벤트 배열도 지운다. 다른 훅과 설정은 그대로 둔다.
  ```
  jq '.hooks |= ((. // {}) | with_entries(.value |= (map(.hooks |= ((. // []) | map(select((.command // "") | contains("require-live-logs.sh") | not)))) | map(select((.hooks // []) | length > 0)))) | with_entries(select(.value | length > 0)))' settings.json > settings.json.tmp && mv settings.json.tmp settings.json
  ```
  `jq`가 성공했을 때만 임시 파일을 `settings.json`으로 옮긴다.
- **예전 파일**: `trash <경로>`로 휴지통에 보낸다.
- **CLAUDE.md**:
  1. `~/.claude/CLAUDE.md`를 `CLAUDE.md.bak-<날짜-시각>`로 복사한다.
  2. 표식 밖의 기존 본문에서 플러그인 스킬이 다루는 절 전체를 후보로 고른다. 절 제목은 사용자마다 다르므로 제목이 아니라 내용이 아래 표와 대응하는 절을 찾는다.
  3. 회사·팀 전용 작업 판별 단계와 사내 문서 출처 줄도 후보로 고른다. 이름을 미리 정해 두고 찾지 말고, 후보 줄을 읽고 사용자에게 보여 지울지 확인받는다. 이 줄을 지우면 회사·팀 작업 안내는 해당 팀 플러그인과 그 설정에만 의존한다고 사용자에게 알린다.
  4. 고른 부분을 지우고 `references/claude-md.md`의 표식 블록(`<!-- fhdufhdu:start -->` ~ `<!-- fhdufhdu:end -->`)을 끝에 넣는다. 표식이 이미 있으면 그 블록만 바꾼다.
  5. 바꾸기 전에 `diff`를 보여 주고 승인받은 뒤 쓴다.

  | 지울 절(내용 기준) | 맡는 곳 |
  |---|---|
  | 기본(KISS·라이브러리·메서드 분리) | `development/references/principles.md` |
  | 묻고 시작하기 | `clarify` |
  | 작업 흐름 | `clarify`, `implement` |
  | 서브에이전트 | `implement/references/model-selection.md` |
  | 스킬 | `references/claude-md.md`의 상황별 스킬 |
  | 비밀 값 | `development/references/secrets.md` |
  | UI | `development/references/web-ui.md` |
  | 코드 주석 | `development/references/code-comments.md` |
  | 명령 출력(live-log) | 플러그인에 없으므로 그냥 지운다 |
  | 규칙 두는 곳 | `development/references/rule-authoring.md` |

회사·팀 관련 설정은 위에서 고른 줄 말고는 건드리지 않는다.

## 4. 다시 점검

`scripts/check.sh`를 다시 실행해 결과 표를 보여 준다.

## 5. 마무리

바뀐 파일과 되돌리는 방법을 알린다.

- 백업 파일(`settings.json.bak-<날짜-시각>`, `CLAUDE.md.bak-<날짜-시각>`)을 원래 이름으로 복사하면 되돌아간다.
- 휴지통에 보낸 파일은 휴지통에서 꺼낸다.
- 끈 플러그인은 `claude plugin enable <ID>`로 켠다.
