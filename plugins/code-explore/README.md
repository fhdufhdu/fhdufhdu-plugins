# Code Explore

ripgrep, ast-grep, Python `ast`로 코드베이스를 적은 토큰으로 탐색하는 Codex·Claude Code 플러그인입니다. 파일을 통째로 읽기 전에 심볼 개요와 줄 범위를 먼저 보고, 검색 결과가 많으면 파일별 개수로 요약해 좁힌 뒤 필요한 줄만 읽습니다.

## 설치

[저장소 README](../../README.md)에 따라 `fhdufhdu` 마켓플레이스를 등록한 뒤 설치합니다.

**Codex CLI**

```bash
codex plugin add code-explore@fhdufhdu
```

**Claude Code 세션**

```text
/plugin install code-explore@fhdufhdu
```

필요한 도구:

```bash
brew install ripgrep ast-grep gnu-sed
```

`python3`도 필요합니다. ast-grep이 없으면 Python 외 언어의 개요는 정규식으로 근사합니다.

## 구성

| 구성 요소 | 하는 일 |
| --- | --- |
| `code-explore` 스킬 | 지형 파악 → 개요 → 예산 검색 → 범위 읽기 순서의 탐색 절차 |
| `scripts/outline.py` | 파일·디렉터리의 클래스·함수·메서드와 줄 범위. `.py`는 `ast`, 그 밖의 언어는 ast-grep |
| `scripts/search.py` | ripgrep 텍스트 검색과 ast-grep 구조 검색(`--ast`). 매치가 예산을 넘으면 파일별 개수만 출력 |

개요 지원 언어: Python, TypeScript/TSX, JavaScript, Go, Rust, Java, Kotlin, Swift, C, C++, C#, Ruby, PHP.

## 사용

자연어로 요청하면 스킬이 선택됩니다. Claude Code에서는 `/code-explore:code-explore <요청>`으로도 부를 수 있습니다.

- `이 레포 구조 파악해줘`
- `load_config는 어디 정의돼 있고 누가 불러?`
- `src/server.ts 구조만 보여줘`

스크립트는 직접 실행할 수도 있습니다. 플러그인 폴더 기준 경로입니다.

```bash
skills/code-explore/scripts/outline.py src --glob '*.ts' --depth 0
skills/code-explore/scripts/search.py 'load_config' src
skills/code-explore/scripts/search.py --ast 'fetch($URL, $$$)' --lang ts src
```
