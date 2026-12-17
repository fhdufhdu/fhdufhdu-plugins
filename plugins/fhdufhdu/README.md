# fhdufhdu

개인 개발 워크플로(요청 정리, 구현, 코딩 규칙), 적은 토큰의 코드 탐색, 기술 문서 작성, Mac 정리를 한 플러그인에 담은 Codex·Claude Code 플러그인입니다.

## 설치

[저장소 README](../../README.md)에 따라 `fhdufhdu` 마켓플레이스를 등록한 뒤 설치합니다.

**Codex CLI**

```bash
codex plugin add fhdufhdu@fhdufhdu
```

**Claude Code 세션**

```text
/plugin install fhdufhdu@fhdufhdu
```

설치한 뒤 `fhdufhdu:init`을 실행해 필요한 도구와 설정을 확인합니다.

코드 탐색에 필요한 도구:

```bash
brew install ripgrep ast-grep gnu-sed
```

`python3`도 필요합니다. ast-grep이 없으면 Python 외 언어의 개요는 정규식으로 근사합니다.

## 스킬

스킬 ID는 `fhdufhdu:<스킬>` 형태입니다. 자연어로 요청하면 맞는 스킬이 선택되고, Claude Code에서는 `/fhdufhdu:<스킬> <요청>`으로도 부를 수 있습니다.

| 스킬 | 하는 일 | 요청 예시 |
| --- | --- | --- |
| `clarify` | 대상·범위·위치·목적이 불확실한 요청을 인터뷰로 정리해 목표 문서를 `docs/intents/`에 저장합니다. | `대시보드 하나 만들어줘`, `이거 더 좋게 개선해줘` |
| `implement` | 목표 문서(`-intent.md`)를 작업 단위별 서브에이전트로 구현하고 검토합니다. | `intent 문서대로 구현해줘`, `이 목표 문서로 개발 진행해줘` |
| `development` | 코드·설정·지시문을 수정하기 전에 상황에 맞는 코딩 규칙 문서를 골라 따릅니다. | `함수 추가해줘`, `버튼 추가해줘` |
| `init` | 플러그인 초기 설정을 점검하고 승인받아 도구와 예전 설정, CLAUDE.md를 정리합니다. | `fhdufhdu 플러그인 초기 설정해줘`, `예전 설정 정리해줘` |
| `code-explore` | 지형 파악, 개요, 예산 검색, 범위 읽기 순서로 코드베이스를 적은 토큰으로 탐색합니다. 개요 지원 언어는 Python, TypeScript/TSX, JavaScript, Go, Rust, Java, Kotlin, Swift, C, C++, C#, Ruby, PHP입니다. | `이 레포 구조 파악해줘`, `load_config는 어디 정의돼 있고 누가 불러?`, `src/server.ts 구조만 보여줘` |
| `technical-writing` | [토스 테크니컬 라이팅 가이드](https://technical-writing.dev)의 원칙으로 문서 유형 정하기, 정보 구조 만들기, 문장 다듬기를 거쳐 합니다체 문서를 쓰고 리뷰합니다. | `이 README 리뷰해줘`, `결제 API 트러블슈팅 문서 써줘`, `SDK 문서 전체 구조 잡아줘` |
| `mac-file-cleanup` | 디스크 사용량 분석, 캐시·로그·설치 파일·빌드 산출물·개발 도구 데이터 정리, 지난 정리 기록 조회를 합니다. 미리보기 후 승인한 항목만 휴지통으로 보냅니다. | `용량이 부족해 정리 좀 하자`, `~/project 아래 빌드 산출물 정리해줘`, `지난번에 뭐 지웠어?` |
| `mac-app-uninstall` | 앱과 번들 ID로 연결된 캐시·로그·LaunchAgent를 제거하고(개인 데이터는 기본 보존), 이미 지운 앱의 잔여물과 실행 파일이 사라진 백그라운드 항목을 찾습니다. | `Postman 완전히 지워줘`, `삭제한 앱이 남긴 흔적 찾아줘` |
| `mac-status` | CPU·메모리 압력·디스크·배터리를 진단해 건강 점수를 내고, 관리자 권한 없는 유지보수를 승인받아 실행합니다. | `Mac이 느려`, `최적화해줘` |

스킬이 추가되면 이 표에 더합니다.

## 직접 실행하는 스크립트

모두 플러그인 폴더 기준 경로입니다.

```bash
skills/code-explore/scripts/outline.py src --glob '*.ts' --depth 0
skills/code-explore/scripts/search.py 'load_config' src
skills/code-explore/scripts/search.py --ast 'fetch($URL, $$$)' --lang ts src
skills/mac-file-cleanup/scripts/scan-build-artifacts.sh ~/project   # 빌드 산출물 판정(읽기 전용)
skills/mac-file-cleanup/scripts/safe-trash.sh -n <경로>...           # 휴지통 이동 전 검증만
skills/mac-file-cleanup/scripts/history.sh                          # 처리 기록 요약
skills/mac-app-uninstall/scripts/find-app-files.sh /Applications/Some.app
skills/mac-app-uninstall/scripts/find-orphans.sh                    # 이미 지운 앱의 흔적(읽기 전용)
skills/mac-status/scripts/snapshot.sh                               # 상태 수집(읽기 전용)
```

## Mac 정리 방식

- 후보는 바로 정리 가능, 사용자 판단 필요, 건너뜀 세 묶음으로 보여 주고 고른 번호만 처리합니다.
- 확인할 수 없는 항목은 남깁니다.
- 파일과 폴더는 검증 후 휴지통으로 옮기고 `~/Library/Logs/mac-file-cleanup/operations.tsv`에 기록합니다. 휴지통은 비우지 않으므로 실제 공간을 확보하려면 Finder에서 직접 비워야 합니다.
- Docker 정리나 `cargo clean`처럼 도구 명령으로 정리하는 항목은 즉시 삭제되며, 따로 승인을 받은 뒤에만 실행합니다.
- 관리자 권한(sudo)을 쓰지 않습니다.

보호 목록, 후보 선별, 미리보기 후 승인 방식은 [Mole](https://github.com/tw93/Mole)의 보안 설계와 사고 기록을 참고했습니다.

## 명령 출력과 훅

- `bin/live-log '<제목>' '<명령>'`은 오래 걸리는 명령을 실행하고 전체 출력을 `~/.claude/live-logs/`에 남깁니다. 첫 줄에 로그 경로, 끝에 마지막 40줄을 출력하며 명령의 종료 코드를 그대로 돌려줍니다. `LIVE_LOG_DIR`로 로그 폴더를 바꿀 수 있습니다.
- `hooks/require-live-logs.sh`는 빌드·테스트·설치·서버 실행 명령이 `live-log` 없이 실행되면 막고, `${CLAUDE_PLUGIN_ROOT}/bin/live-log`의 절대 경로로 사용법을 알려 줍니다.
- 확인함: 플러그인 `bin/`이 Bash 도구의 PATH에 들어가 `live-log`를 바로 쓸 수 있습니다.
- 훅, MCP, `bin/`은 Claude Code 전용입니다. Codex에서는 스킬만 쓸 수 있습니다.

## 상주 비용

스킬 10개의 description 합계는 2,040자입니다(한도 3,000자). 스킬 하나는 최대 276자입니다(한도 400자). 설치하지 않은 플러그인은 `claude plugin details`로 조회되지 않아 SKILL.md의 `description` 글자 수를 스크립트로 세었습니다.

## 호출 평가

`evals/`에 스킬 호출 평가 9건이 있습니다. 실행: `claude plugin eval plugins/fhdufhdu --runs 1 --ablation none --model sonnet --max-cost-usd 3 --no-publish`. 결과는 `evals/results/`에 쌓이며 저장소에는 올리지 않습니다.

## 라이선스와 출처

플러그인이 참고한 외부 저작물의 저작권과 라이선스는 [NOTICE.md](./NOTICE.md)에 적습니다.
