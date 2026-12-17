# fhdufhdu 플러그인 통합 구현 계획

> **에이전트 작업자용:** 새 세션에서 `superpowers:subagent-driven-development`로 작업 단위마다 진행합니다. 메인은 지휘와 검토를 맡고, 코드는 서브에이전트가 씁니다. 단계는 체크박스(`- [ ]`)로 추적합니다.

**목표:** 이 저장소의 플러그인 세 개와 `~/.claude/CLAUDE.md`, 훅, live-log를 `fhdufhdu` 플러그인 하나로 합치고, `init` 스킬 한 번으로 설정을 끝냅니다.

**구조:** `plugins/fhdufhdu/` 하나에 스킬 10개, PreToolUse 훅 1개, MCP 서버 1개(local-envs), `bin/live-log`를 둡니다. CLAUDE.md의 코딩 규칙은 altools `development` 스킬의 진행 방식(문서 표 → 해당 문서 모두 읽기 → 문서대로 작업 → 대조)을 따르는 `development` 스킬과 그 참조 문서로 옮깁니다. CLAUDE.md에는 언어, 우선순위, 상황별 스킬 안내, 안전 규칙만 남깁니다.

**기술:** Claude Code 플러그인(skills, hooks/hooks.json, .mcp.json, bin), Codex 플러그인 매니페스트, bash, jq, `claude plugin validate`, `claude plugin eval`

**목표 문서:** [2026-12-17-fhdufhdu-plugin-intent.md](2026-12-17-fhdufhdu-plugin-intent.md)

**브랜치:** `main`에서 `feat/fhdufhdu-plugin`을 따서 작업하고, 작업 단위마다 커밋합니다. 푸시와 PR은 사용자 확인을 받은 뒤 합니다.

## 공통 제약

- 회사 내용 금지: `plugins/fhdufhdu/` 안에서 `rg -i 'altools|알툴즈|est-aplus|이스트소프트|ALTOOLS\.md'` 결과가 0건이어야 합니다.
- 복사 금지: 외부 스킬(superpowers, modern-web-guidance, local-envs, interview-me)은 원문을 옮기지 않고, 이 계획이 정한 내용만 새로 씁니다. 새 SKILL.md는 하나에 6KB 이하입니다.
- 출처: 고쳐 쓴 외부 스킬의 저작권과 라이선스는 `plugins/fhdufhdu/NOTICE.md`에 적습니다. superpowers는 MIT(© 2025 Jesse Vincent), interview-me는 MIT(addyosmani/agent-skills), modern-web-guidance는 Apache-2.0, technical-writing은 CC BY-NC-SA 4.0(© 2024 Viva Republica)입니다.
- 스킬 문체: SKILL.md와 참조 문서는 기존 `code-explore`처럼 한다체로 씁니다. 할 일은 긍정형으로 쓰고, 금지 문구는 꼭 막아야 할 행동에만 씁니다.
- 스킬 설명(description): 스킬 하나에 400자 이하, 플러그인 전체 합계 3,000자 이하입니다. 한국어 트리거 문장을 2~4개 넣습니다.
- 스킬 경로: 스킬 안의 스크립트와 참조 문서는 그 SKILL.md 기준 상대 경로로 가리킵니다.
- 문서 저장 위치: 스킬이 만드는 목표·계획 문서는 작업 중인 프로젝트의 `docs/intents/`에만 저장합니다. 파일 이름은 `YYYY-MM-DD-<주제>-intent.md`, `YYYY-MM-DD-<주제>-plan.md`입니다.
- Codex: 스킬마다 `agents/openai.yaml`(display_name, short_description, default_prompt)을 둡니다. 훅·MCP·bin은 Claude Code 전용입니다.
- 오래 걸리는 명령은 `~/.claude/bin/live-log '<제목>' '<명령>'`으로 실행합니다(Task 2 이후에는 플러그인의 `bin/live-log`).

## 검토 포인트

1. **init 전 중복 상태**: 예전 플러그인(`code-explore@fhdufhdu` 등)과 `fhdufhdu@fhdufhdu`가 함께 켜져 있으면 같은 이름의 스킬이 두 벌 보입니다. `init`의 점검 스크립트가 이를 보고해야 합니다(Task 6 테스트).
2. **훅 이중 실행**: `~/.claude/settings.json`의 `require-live-logs.sh`와 플러그인 훅이 함께 돌면 거부 메시지가 두 번 나옵니다. 점검 스크립트가 보고하고 `init`이 사용자 설정 쪽을 지웁니다(Task 6 테스트).
3. **`le` 미설치**: local-envs MCP 서버가 시작되지 못합니다. 점검 스크립트가 `le` 없음을 보고합니다(Task 6 테스트).
4. **live-log 종료 코드**: 실패한 명령의 종료 코드를 그대로 돌려줘야 에이전트가 실패를 압니다(Task 2 테스트).
5. **훅 오탐**: 커밋 메시지 안의 `npm install` 같은 문자열은 막지 않아야 합니다(Task 2 테스트).

---

### Task 1: 플러그인 통합 골격

**파일:**
- 만들기: `plugins/fhdufhdu/.claude-plugin/plugin.json`, `plugins/fhdufhdu/.codex-plugin/plugin.json`, `plugins/fhdufhdu/plugin.json`, `plugins/fhdufhdu/README.md`, `plugins/fhdufhdu/NOTICE.md`
- 이동(`git mv`): `plugins/code-explore/skills/code-explore`, `plugins/mac-file-cleanup/skills/{mac-file-cleanup,mac-app-uninstall,mac-status}`, `plugins/technical-writing/skills/technical-writing` → `plugins/fhdufhdu/skills/`
- 삭제: `plugins/code-explore`, `plugins/mac-file-cleanup`, `plugins/technical-writing`의 나머지 파일
- 수정: `.claude-plugin/marketplace.json`, `.agents/plugins/marketplace.json`, `.github/workflows/update-plugin-version.yml`, `README.md`

**인터페이스:**
- 만드는 것: 플러그인 이름 `fhdufhdu`, 설치 ID `fhdufhdu@fhdufhdu`, 스킬 ID `fhdufhdu:<스킬>`. 이후 작업은 모두 `plugins/fhdufhdu/` 아래에 파일을 더합니다.

- [ ] **1단계: 매니페스트 세 개를 만듭니다.** 기존 `code-explore`의 세 매니페스트 형식을 따릅니다. 버전은 현재 값 `2026.1204.1796341148`이고, 설명은 "개인 개발 워크플로(요청 정리, 계획, 구현, 코딩 규칙), 적은 토큰의 코드 탐색, 기술 문서 작성, Mac 정리를 한 플러그인에 담습니다."입니다. `license`는 넣지 않고 README에서 NOTICE.md를 가리킵니다.
- [ ] **2단계: 스킬을 옮기고 예전 플러그인 폴더를 지웁니다.** 스킬 폴더 안 파일은 내용을 바꾸지 않습니다.
- [ ] **3단계: 마켓플레이스 두 파일을 `fhdufhdu` 항목 하나로 바꿉니다.** tags는 `workflow`, `code-navigation`, `technical-writing`, `macos`입니다.
- [ ] **4단계: 워크플로의 `plugin_names`를 `["fhdufhdu"]`로, `git add` 경로를 `plugins/fhdufhdu/`의 매니페스트 세 개로 바꿉니다.**
- [ ] **5단계: README를 고칩니다.** 저장소 README의 플러그인 표를 한 줄로 줄입니다. 플러그인 README에는 스킬 표, 설치 명령(`/plugin install fhdufhdu@fhdufhdu`), 설치 뒤 `fhdufhdu:init` 실행 안내를 적습니다. 예전 세 README의 사용 예시는 스킬 표의 설명으로 합칩니다.
- [ ] **6단계: NOTICE.md에 공통 제약의 출처 네 건을 적습니다.**
- [ ] **7단계: 검증합니다.**
  - 실행: `claude plugin validate plugins/fhdufhdu`와 `claude plugin validate .` → 둘 다 오류 0건
  - 실행: 워크플로의 Python 블록을 `VERSION=test`로 로컬에서 돌린 뒤 `git diff --stat` → 매니페스트 세 개와 marketplace.json만 바뀜. 확인 후 `git checkout`으로 되돌립니다.
- [ ] **8단계: 커밋합니다.** 메시지: `refactor: merge plugins into fhdufhdu`

### Task 2: live-log 명령과 강제 훅

**파일:**
- 만들기: `plugins/fhdufhdu/bin/live-log`(`~/.claude/bin/live-log`에서 옮기고 실행 권한 부여), `plugins/fhdufhdu/hooks/hooks.json`, `plugins/fhdufhdu/hooks/require-live-logs.sh`(`~/.claude/hooks/require-live-logs.sh`에서 옮김)
- 테스트: `plugins/fhdufhdu/tests/test-live-log.sh`, `plugins/fhdufhdu/tests/test-require-live-logs.sh`

**인터페이스:**
- 만드는 것: `live-log '<제목>' '<명령>'`. 첫 줄에 로그 경로를 출력하고, 끝에 마지막 40줄을 출력하며, 명령의 종료 코드를 그대로 돌려줍니다. 로그는 `~/.claude/live-logs/`에 남깁니다.
- 만드는 것: PreToolUse(`Bash`) 훅. 막을 때 `permissionDecision: deny`와 함께, `${CLAUDE_PLUGIN_ROOT}/bin/live-log`의 절대 경로를 넣은 사용법을 돌려줍니다. Task 3의 `command-output.md`가 이 경로 규칙을 참조합니다.

- [ ] **1단계: 실패하는 테스트를 씁니다.** 훅 테스트는 훅에 tool_input JSON을 넣고 결과를 확인합니다.
  - `npm test` → deny이고, 이유에 `CLAUDE_PLUGIN_ROOT` 아래 `bin/live-log` 절대 경로가 들어 있음
  - `ls -la` → 출력 없음, 종료 코드 0
  - `live-log 'x' 'npm test'` → 출력 없음
  - `git commit -m "fix: npm install 문서"` → 출력 없음
  - `cd app && ./gradlew build` → deny

  live-log 테스트는 다음을 확인합니다.
  - `live-log '제목 공백' 'echo hi; exit 3'` → 종료 코드 3, 첫 줄이 존재하는 로그 파일 경로, 출력에 `hi`
  - 인자 개수가 틀리면 → 종료 코드 64
- [ ] **2단계: 테스트를 실행해 실패를 확인합니다.** 실행: `bash plugins/fhdufhdu/tests/test-require-live-logs.sh` → FAIL(파일 없음)
- [ ] **3단계: 스크립트를 옮기고 `hooks.json`을 만듭니다.** 훅의 거부 메시지는 기존 문구를 유지하되, 명령 경로를 `${CLAUDE_PLUGIN_ROOT}/bin/live-log`로 바꿉니다. 이 값은 훅 실행 환경 변수에서 읽습니다.
- [ ] **4단계: 두 테스트를 실행해 통과를 확인합니다.**
- [ ] **5단계: 플러그인 `bin/`이 Bash 도구의 PATH에 들어가는지 확인합니다.** `claude --plugin-dir plugins/fhdufhdu -p 'command -v live-log 실행 결과만 출력해'`로 확인하고, 결과를 플러그인 README에 한 줄로 적습니다. PATH에 없어도 훅이 절대 경로를 알려 주므로 동작에는 지장이 없습니다.
- [ ] **6단계: 커밋합니다.** 메시지: `feat: add live-log command and enforcement hook`

### Task 3: development 스킬과 local-envs MCP

**파일:**
- 만들기: `plugins/fhdufhdu/skills/development/SKILL.md`, `.../development/agents/openai.yaml`
- 만들기: `.../development/references/` 아래 `principles.md`, `code-comments.md`, `web-ui.md`, `secrets.md`, `command-output.md`, `rule-authoring.md`
- 만들기: `plugins/fhdufhdu/.mcp.json`(서버 이름 `local-envs`, 명령 `le`, 인자 `mcp`)

**인터페이스:**
- 만드는 것: 스킬 `fhdufhdu:development`. 다른 스킬(Task 5의 execute-plan)은 서브에이전트 지시서에 `references/` 문서의 절대 경로를 넣을 때 이 폴더를 가리킵니다.
- 소비하는 것: Task 2의 live-log 경로 규칙

- [ ] **1단계: SKILL.md를 altools `development`의 진행 방식으로 씁니다.**
  - **description**: "코드·설정·스크립트·지시문(CLAUDE.md, SKILL.md)을 추가하거나 바꾸기 전에 사용한다. 작은 수정도 포함한다." 뒤에 문서 표 행 이름과 트리거 예("함수 추가해줘", "화면 만들어줘", "주석 달아줘", "테스트 돌려줘")를 붙입니다.
  - **본문 순서**:
    1. **문서 표**: 아래 행은 2단계의 문서와 일대일로 맞춥니다.
    2. **진행 순서**:
       - 프로젝트 규칙 읽기: git 루트의 `CLAUDE.md`·`AGENTS.md`와 `docs/intents/`의 해당 목표 문서를 읽습니다. 프로젝트 규칙이 이 스킬과 다르면 프로젝트 규칙을 따르고 결과에 적습니다.
       - 첫 수정 전에 표에서 해당하는 행을 모두 읽습니다.
       - 문서대로 작업합니다.
       - 끝나면 변경을 읽은 문서와 목표 문서의 성공·실패 기준에 대조하고, 지키지 못한 규칙을 결과에 적습니다.
    3. **서브에이전트 지시서 규칙**: 해당 문서의 절대 경로를 적고, "수정 전에 읽고 마친 뒤 대조한다"를 지시합니다.
- [ ] **2단계: 문서 표의 참조 문서 여섯 개를 씁니다.** 출처는 현재 `~/.claude/CLAUDE.md`의 해당 절이며, 회사 관련 문장은 넣지 않습니다.
  - `principles.md` (행: 코드 작성 전반): KISS·YAGNI·DRY, 직접 만들기 전에 라이브러리부터 찾기, 메서드는 재사용되거나 중복을 실제로 줄일 때만 나누기
  - `code-comments.md` (행: 주석 작성·수정): CLAUDE.md "코드 주석" 절의 세 규칙. 원문 출처 줄은 뺍니다.
  - `web-ui.md` (행: HTML·CSS·클라이언트 JS, 화면): WCAG 2.2 AA 충족. 구현 전에 `npx -y modern-web-guidance@latest search "<2~5단어 영어 질의>"`로 찾고 `retrieve "<id>"`로 가이드를 읽는 절차를 다섯 줄 이내로 적습니다. 출력이 크면 파일로 받아 Read로 읽습니다.
  - `secrets.md` (행: API 키·토큰·비밀번호가 필요한 명령): local-envs MCP의 `list_profiles`로 프로필을 찾고 `run_command`로 주입해 실행합니다. 프로필이나 키가 없으면 이름을 알려 주고 Local Envs 앱에 추가해 달라고 합니다. 비밀 값은 대화·코드·로그·커밋에 남기지 않습니다.
  - `command-output.md` (행: 빌드·테스트·설치·서버 실행): live-log 사용법과 로그를 다시 실행하지 않고 grep하는 규칙. 서버는 `run_in_background`로 실행합니다.
  - `rule-authoring.md` (행: CLAUDE.md·스킬·훅·서브에이전트 지시서 작성): 할 일은 긍정형으로 씁니다. 규칙을 둘 곳은 적용 범위로 정합니다. 늘 지켜야 하면 CLAUDE.md, 특정 상황이면 이 플러그인의 스킬이나 훅, 특정 프로젝트면 그 프로젝트의 CLAUDE.md입니다.
- [ ] **3단계: `.mcp.json`과 `agents/openai.yaml`을 씁니다.**
- [ ] **4단계: 검증합니다.**
  - 실행: `claude plugin validate plugins/fhdufhdu` → 오류 0건
  - 실행: 공통 제약의 회사 내용 `rg` → 0건
- [ ] **5단계: 커밋합니다.** 메시지: `feat: add development skill and local-envs server`

### Task 4: clarify와 plan 스킬

**파일:**
- 만들기: `plugins/fhdufhdu/skills/clarify/SKILL.md`, `.../clarify/agents/openai.yaml`
- 만들기: `plugins/fhdufhdu/skills/plan/SKILL.md`, `.../plan/agents/openai.yaml`

**인터페이스:**
- 만드는 것: `fhdufhdu:clarify`는 `docs/intents/YYYY-MM-DD-<주제>-intent.md`(절: 왜 하는가, 해야 할 일, 성공 기준, 실패 기준, 범위 밖)를 만듭니다. `fhdufhdu:plan`은 같은 폴더에 `-plan.md`를 만듭니다. Task 5가 두 파일을 읽습니다.

- [ ] **1단계: clarify를 씁니다.** 출처는 CLAUDE.md "묻고 시작하기"와 interview-me입니다.
  - **언제 쓰는가**: 대상·범위·위치 중 하나라도 불확실해 결과가 달라질 때, 사용자가 "인터뷰해줘", "따져보자"라고 할 때 씁니다. 오타 수정, 단순 조회, 지시가 명확한 요청에는 쓰지 않습니다.
  - **방식**: 해석을 나열해 묻거나, Why·Who·Success·Constraint 중 결과를 바꾸는 빈칸을 한 번에 하나씩 묻습니다. 선택지와 권장안을 함께 냅니다.
  - **확인 규칙**: 되돌리기 어려운 작업(배포, 푸시, 삭제, 덮어쓰기, 발송, 결제, 공개 게시)은 한 줄로 확인받습니다. 사용자가 대상과 위치를 그대로 지시했으면 바로 합니다.
  - **끝맺음**: 개발 작업이면 위 인터페이스의 목표 문서를 저장하고 하던 일을 잇습니다.
  - interview-me의 "95% 확신" 같은 문구와 긴 예시는 가져오지 않습니다.
- [ ] **2단계: plan을 씁니다.** 출처는 CLAUDE.md "작업 흐름" 2~3단계와 writing-plans입니다.
  - **크기 판단**: 파일 1~2개이고 의도가 명확하면 계획 없이 `development`로 바로 합니다. 여러 파일·단계, 전체 리팩터링, clarify를 거친 작업이면 계획을 씁니다. 프로젝트 전체 탐색은 영역별 서브에이전트(`haiku`)에 맡기고 결과만 종합합니다.
  - **계획에 쓰는 것**: 헤더(목표, 구조, 기술, 목표 문서 링크, 브랜치), 공통 제약, 검토 포인트(테스트가 잡지 못하는 입력 최대 5개), 작업 단위(파일, 인터페이스, 단계, 검증 명령과 기대 결과, 커밋)를 씁니다.
  - **계획에 쓰지 않는 것**: 코드입니다. 테스트는 이름과 확인할 값만 적습니다.
  - **자체 검토**: 목표 문서의 항목마다 해당 작업이 있는지, 이름과 시그니처가 작업 사이에 맞는지, 계획이 코드보다 길지 않은지 봅니다.
  - **끝맺음**: 경로를 알리고 턴을 끝냅니다. 구현은 새 세션에서 `fhdufhdu:execute-plan`으로 하라고 안내합니다.
- [ ] **3단계: 검증하고 커밋합니다.** `claude plugin validate plugins/fhdufhdu` → 오류 0건. 메시지: `feat: add clarify and plan skills`

### Task 5: execute-plan 스킬

**파일:**
- 만들기: `plugins/fhdufhdu/skills/execute-plan/SKILL.md`, `.../execute-plan/agents/openai.yaml`
- 만들기: `.../execute-plan/references/implementer-brief.md`, `.../execute-plan/references/reviewer-brief.md`

**인터페이스:**
- 소비하는 것: Task 4의 목표·계획 문서, Task 3의 `development/references/` 절대 경로

- [ ] **1단계: SKILL.md를 씁니다.** 출처는 CLAUDE.md "구현 세션", "서브에이전트" 절과 subagent-driven-development입니다.
  - **준비**: 계획과 목표 문서를 읽고, 계획의 브랜치로 전환하고, 작업 단위를 할 일 목록으로 옮깁니다.
  - **작업 단위마다 반복**:
    1. 구현 서브에이전트(`sonnet`, 단순·기계적이면 `haiku`)에 implementer-brief로 맡깁니다.
    2. 검토 서브에이전트(`sonnet`)에 reviewer-brief로 맡깁니다.
    3. 지적이 있으면 같은 구현 서브에이전트에 고치게 하고 다시 검토합니다. 최대 2회까지 하고, 넘으면 사용자에게 묻습니다.
    4. 통과하면 커밋을 확인합니다.
  - **마무리**: 전체 브랜치를 `opus` 서브에이전트로 최종 리뷰하고, 목표 문서의 성공·실패 기준과 대조한 결과를 보고합니다. 푸시·PR 여부를 묻고 멈춥니다.
  - **모델 지정**: 서브에이전트를 부를 때 `model`을 항상 적습니다.
- [ ] **2단계: implementer-brief.md를 씁니다.** 메인이 채울 빈칸은 작업 단위 본문, 목표 문서 경로, 해당 `development/references/` 절대 경로 목록입니다. 지시할 내용은 다음과 같습니다.
  - 수정 전에 문서를 읽고, 마친 뒤 대조합니다.
  - 테스트를 먼저 씁니다.
  - 오래 걸리는 명령은 live-log로 실행합니다.
  - 비밀 값이 필요하면 local-envs로 주입합니다.
  - 주석 규칙을 지킵니다.
  - 보고 형식은 바꾼 파일, 실행한 검증 명령과 결과, 지키지 못한 규칙입니다.
- [ ] **3단계: reviewer-brief.md를 씁니다.** 다음을 검토하게 합니다.
  - 계획의 작업 단위·인터페이스와 맞는지
  - 테스트가 계획의 확인 값을 검증하는지
  - 해당 문서 규칙을 지켰는지
  - 계획 밖 변경이 없는지

  판정은 `통과` 또는 `수정 필요`와 지적 목록(파일:줄, 이유)으로 받습니다.
- [ ] **4단계: 검증하고 커밋합니다.** validate 오류 0건, 회사 내용 `rg` 0건. 메시지: `feat: add execute-plan skill`

### Task 6: init 스킬

**파일:**
- 만들기: `plugins/fhdufhdu/skills/init/SKILL.md`, `.../init/agents/openai.yaml`
- 만들기: `.../init/scripts/check.sh`(읽기 전용 점검), `.../init/references/claude-md.md`(정리 후 CLAUDE.md 본문)
- 테스트: `plugins/fhdufhdu/tests/test-init-check.sh`

**인터페이스:**
- 만드는 것: `check.sh [--settings <경로>] [--home <경로>]`. 기본값은 `~/.claude/settings.json`과 `$HOME`입니다. 한 줄에 `OK|WARN|TODO <항목> <설명>` 하나를 출력하고, 항상 종료 코드 0을 돌려줍니다. 항목 이름은 아래와 같습니다.
  - `deps`: `rg`, `ast-grep`, `gsed`, `jq`, `python3`, `npx`, `le` 중 없는 것
  - `old-plugins`: `code-explore@fhdufhdu`, `mac-file-cleanup@fhdufhdu`, `technical-writing@fhdufhdu`가 켜져 있음
  - `overlap-plugins`: `superpowers@claude-plugins-official`, `modern-web-guidance@claude-plugins-official`, `local-envs@local-envs`가 켜져 있음
  - `user-hook`: 사용자 설정에 `require-live-logs.sh` 훅이 있음
  - `old-files`: `~/.claude/bin/live-log`, `~/.claude/hooks/require-live-logs.sh`, `~/.claude/skills/interview-me`가 있음
  - `claude-md`: `~/.claude/CLAUDE.md`에 `<!-- fhdufhdu:start -->` 표식이 없음

- [ ] **1단계: 실패하는 테스트를 씁니다.** 임시 HOME과 설정 파일 두 벌로 확인합니다.
  - 예전 플러그인·겹치는 플러그인·사용자 훅이 모두 켜진 설정 → `TODO old-plugins`, `TODO overlap-plugins`, `TODO user-hook`, `TODO claude-md`
  - 모두 정리된 설정과 표식이 있는 CLAUDE.md → 위 네 항목 모두 `OK`
  - PATH에서 `le`를 뺀 상태 → `WARN deps`에 `le` 포함
- [ ] **2단계: 테스트를 실행해 실패를 확인합니다.**
- [ ] **3단계: check.sh를 구현합니다.** 설정은 `jq`로 필요한 키(`.enabledPlugins`, `.hooks`)만 읽습니다.
- [ ] **4단계: 테스트를 실행해 통과를 확인합니다.**
- [ ] **5단계: `references/claude-md.md`를 씁니다.** 표식 사이에 들어갈 본문은 다음과 같습니다.
  - 사용자에게는 한국어로 말한다.
  - fhdufhdu 플러그인 스킬이 다른 플러그인 스킬보다 우선한다.
  - 상황별 스킬:
    - 요청이 모호함 → `fhdufhdu:clarify`
    - 여러 파일·단계 → `fhdufhdu:plan`
    - 계획 실행 → `fhdufhdu:execute-plan`
    - 코드·설정·지시문 수정 → `fhdufhdu:development`
    - 코드 탐색 → `fhdufhdu:code-explore`
    - 문서 작성·리뷰 → `fhdufhdu:technical-writing`
  - 되돌리기 어려운 작업은 한 줄로 확인받는다.
  - 비밀 값은 대화·코드·로그·커밋에 남기지 않는다.
- [ ] **6단계: SKILL.md를 씁니다.** 진행 순서는 다음과 같습니다.
  1. `check.sh`를 실행해 결과 표를 보여 줍니다.
  2. `TODO` 항목의 조치를 한 번의 질문으로 확인받습니다.
  3. 승인받은 항목만 적용합니다.
     - 플러그인 끄기: `claude plugin disable <ID>`
     - 사용자 훅 제거: 설정 백업 후 `jq`로 해당 훅 항목만 지움
     - 예전 파일: `trash`로 휴지통에 보냄
     - CLAUDE.md: 백업 후 표식 밖의 기존 본문 중 references 본문과 겹치는 절과 회사 관련 줄(회사 작업 판별, altools 문서 출처)을 지우고 표식 블록을 넣음. 바꾸기 전에 diff를 보여 줌
  4. `check.sh`를 다시 실행해 결과를 보여 줍니다.
  5. 바뀐 파일과 되돌리는 방법을 알립니다.

  `WARN deps`는 설치 명령(`brew install ripgrep ast-grep gnu-sed jq`, `le`는 local-envs 저장소 README)을 안내만 합니다. 회사 관련 설정은 건드리지 않습니다.
- [ ] **7단계: 검증하고 커밋합니다.** validate 오류 0건, 회사 내용 `rg` 0건. 메시지: `feat: add init skill`

### Task 7: 스킬 호출 평가

**파일:**
- 만들기: `plugins/fhdufhdu/evals/<케이스>/prompt.md`, `plugins/fhdufhdu/evals/<케이스>/graders/skill.md`(케이스 10개)
- 수정: 실패한 스킬의 SKILL.md description

**인터페이스:**
- 소비하는 것: Task 1~6의 스킬 이름

- [ ] **1단계: `tool_used: Skill` 채점기 문법을 확인합니다.** `claude plugin eval init --help`와 claude-code-guide 에이전트(`haiku`)로 확인합니다. 이 채점기는 모델을 부르지 않습니다.
- [ ] **2단계: 케이스를 씁니다.** 모든 케이스는 `max_turns: 2`, `allowed_tools: [Skill]`입니다.

  | 케이스 | 프롬프트 | 기대 |
  | --- | --- | --- |
  | clarify | 대시보드 하나 만들어줘 | `fhdufhdu:clarify` 호출 |
  | plan | 인증 모듈을 세션 방식에서 JWT로 전부 바꿔줘. 컨트롤러, 서비스, 테스트가 다 바뀌어 | `fhdufhdu:plan` 호출 |
  | execute-plan | docs/intents/2026-12-01-auth-plan.md 계획대로 구현해줘 | `fhdufhdu:execute-plan` 호출 |
  | development | utils.py의 fetch_user 함수에 재시도 3회를 추가해줘 | `fhdufhdu:development` 호출 |
  | development-ui | 설정 화면에 다크 모드 토글 버튼을 추가해줘 | `fhdufhdu:development` 호출 |
  | code-explore | 이 레포 구조를 파악해줘 | `fhdufhdu:code-explore` 호출 |
  | technical-writing | 이 프로젝트 README 써줘 | `fhdufhdu:technical-writing` 호출 |
  | mac | 맥 저장 공간이 부족해 | `fhdufhdu:mac-file-cleanup` 호출 |
  | init | fhdufhdu 플러그인 초기 설정해줘 | `fhdufhdu:init` 호출 |
  | negative | 지금 몇 시야? | 어떤 `fhdufhdu:` 스킬도 호출하지 않음 |

- [ ] **3단계: 적은 비용으로 실행합니다.** 실행: `claude plugin eval plugins/fhdufhdu --runs 1 --ablation none --model sonnet --max-cost-usd 3 --no-publish` → 10건 모두 통과
- [ ] **4단계: 실패한 케이스만 고칩니다.** 실패한 스킬의 description에 트리거 문장을 보태고, `--case <이름>`으로 그 케이스만 다시 실행합니다. 공통 제약의 description 길이 한도를 지킵니다.
- [ ] **5단계: 상주 비용을 확인합니다.** 실행: `claude plugin details fhdufhdu`. 실패하면 `--plugin-dir`을 쓴 세션의 `/context`로 봅니다. 결과는 스킬 목록 합계와 description 3,000자 이하 여부입니다. 수치를 플러그인 README에 적습니다.
- [ ] **6단계: 커밋합니다.** 메시지: `test: add skill trigger evals`

### Task 8: 이 PC에 적용

모든 단계는 사용자 확인을 받은 뒤 진행합니다.

- [ ] **1단계: 브랜치를 푸시하고 PR을 엽니다.** base는 `main`이고, 본문은 변경 사항·동기·테스트입니다.
- [ ] **2단계: PR이 머지되면 마켓플레이스를 갱신하고 설치합니다.** `/plugin marketplace update fhdufhdu`를 실행한 뒤 `/plugin install fhdufhdu@fhdufhdu`를 실행합니다.
- [ ] **3단계: 새 세션에서 `fhdufhdu:init`을 실행합니다.** `check.sh`의 모든 항목이 `OK`인지 확인합니다. `deps`의 `WARN`은 남아도 됩니다.
- [ ] **4단계: 새 세션에서 Task 7의 프롬프트 세 개를 직접 입력해 봅니다.** clarify, plan, development가 호출되는지 확인합니다.

## 목표 문서와 대조

| 목표 문서 항목 | 해당 작업 |
| --- | --- |
| 플러그인 세 개 통합 | Task 1 |
| CLAUDE.md → 스킬 | Task 3(코딩 규칙, UI, 비밀 값, 명령 출력, 규칙 작성), Task 4(묻고 시작하기, 작업 흐름), Task 5(구현 세션, 서브에이전트) |
| 외부 스킬은 필요한 부분만 고쳐 넣기 | Task 3~5의 출처·제외 지시, 공통 제약의 복사 금지 |
| live-log 플러그인 내부 설정 | Task 2 |
| init 한 번으로 설정 | Task 6, Task 8 |
| CLAUDE.md 거의 비우기와 호출 평가 | Task 6의 `claude-md.md`, Task 7 |
| 회사 내용 제외 | 공통 제약의 `rg` 검사(Task 3~6), Task 6의 회사 설정 미변경 |
| development 진행 방식 | Task 3 |
| `docs/intents/`에만 저장 | 공통 제약, Task 4 |
