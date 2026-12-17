---
name: code-explore
description: "ripgrep, ast-grep, Python ast로 코드베이스를 적은 토큰으로 탐색한다. 파일을 통째로 읽기 전에 심볼 개요(줄 범위 포함)를 보고, 검색 결과가 많으면 파일별 개수로 요약한 뒤 좁혀서 필요한 줄만 읽는다. '코드베이스 파악', '이 함수 어디서 써', '구조 보여줘', '어디에 정의돼 있어', '호출처 찾아줘', 큰 파일·낯선 레포를 탐색할 때 사용한다."
---

# 토큰 아끼는 코드 탐색

원칙은 **넓게 세고, 좁혀서 찾고, 필요한 줄만 읽는다**이다. 파일 전체를 읽는 건 마지막 수단이다.

스크립트 경로는 이 SKILL.md 기준 `scripts/`다. 필요한 도구는 `rg`(ripgrep), `ast-grep`, `gsed`(GNU sed), `python3`이다. 없으면 `brew install ripgrep ast-grep gnu-sed`를 안내한다. ast-grep이 없어도 개요는 정규식으로 근사해 동작한다.

## 1. 지형 파악: 파일 목록과 크기

```bash
rg --files | head -200                         # .gitignore를 따르는 파일 목록
rg --files -g '*.ts' | wc -l                   # 언어별 파일 수
rg --files | gsed 's|/[^/]*$||' | sort | uniq -c | sort -rn | head -30   # 파일이 몰린 디렉터리
rg --files -t py | xargs wc -l | sort -rn | head -20                     # 큰 파일
```

`find`, `ls -R`, `tree`는 node_modules·빌드 산출물까지 쏟아내므로 쓰지 않는다.

## 2. 구조 보기: 심볼 개요

```bash
scripts/outline.py <파일>                       # 클래스·함수·메서드와 줄 범위
scripts/outline.py src --glob '*.ts' --depth 0  # 디렉터리의 최상위 선언만
scripts/outline.py src/api src/core --max-lines 150
```

- `.py`는 표준 `ast`로 데코레이터·인자·반환 타입까지 정확한 시그니처를 만든다.
- TS/JS/Go/Rust/Java/Kotlin/Swift/C/C++/C#/Ruby/PHP는 ast-grep(tree-sitter)으로 선언을 찾아 첫 줄을 보여 준다.
- 출력 상한(기본 250줄, 60파일)을 넘으면 잘렸다고 알린다. 그러면 `--glob`, `--depth`, 하위 경로로 좁힌다.

개요에서 필요한 심볼의 줄 범위(`L120-184`)를 찾은 뒤 **그 범위만** 읽는다(Read의 offset/limit, 또는 `gsed -n '120,184p' 파일`).

## 3. 텍스트 검색: 예산 있는 ripgrep

```bash
scripts/search.py 'load_config' src             # 매치가 40개 이하면 file:line: 내용
scripts/search.py 'TODO|FIXME' --glob '*.go' --budget 20
scripts/search.py 'retry' src -C 2              # 앞뒤 2줄 문맥
scripts/search.py 'User' -- -w -t ts            # -- 뒤는 rg 인자 그대로
```

매치가 예산을 넘으면 본문 대신 **파일별 매치 수**만 보여 준다. 그 목록을 보고 경로·`--glob`·`-w`·`-t`로 좁혀 다시 검색한다. 예산을 무작정 올리지 않는다.

`rg`를 직접 쓸 때도 다음을 지킨다.

- 어느 파일에 있는지만 필요하면 `rg -l`, 개수만 필요하면 `rg -c`.
- 긴 줄(번들·minified)을 막으려면 `--max-columns 160 --max-columns-preview`.
- 정의만 찾을 때는 `rg -n '^\s*(export\s+)?(async\s+)?(function|class|def|func|fn)\s+Name\b'`처럼 선언 형태로 고정한다.

## 4. 구조 검색: ast-grep

문자열이 아니라 문법 구조로 찾아야 할 때 쓴다. 주석·문자열 안의 같은 단어를 걸러 주고, 여러 줄에 걸친 호출도 한 번에 잡는다.

```bash
scripts/search.py --ast 'fetch($URL, $$$)' --lang ts src          # 호출처. $URL 캡처를 함께 출력
scripts/search.py --ast 'def $F($$$): $$$' --lang py src          # 모든 함수 정의
scripts/search.py --ast '$X.unwrap()' --lang rs                   # unwrap 사용처
scripts/search.py --ast 'useEffect($FN, [])' --lang tsx src       # 빈 의존성 useEffect
```

- `$NAME`은 노드 하나, `$$$`는 0개 이상의 노드다.
- 패턴은 그 언어에서 문법적으로 완결된 코드여야 한다. 잘 안 잡히면 `ast-grep run -p '<패턴>' -l <언어> --debug-query=ast`로 트리를 확인한다.
- 이름으로 호출처를 찾을 때는 먼저 `rg -w 이름 -l`로 후보 파일을 줄이고, 그 파일에만 ast-grep을 돌린다.

## 5. 읽기

- 읽을 범위는 개요나 검색 결과의 줄 번호로 정한다. 한 번에 200줄을 넘기지 않는 것을 기본으로 한다.
- 같은 파일을 여러 번 나눠 읽을 때는 이미 읽은 범위를 다시 읽지 않는다.
- 설정·스키마처럼 짧은 파일(대략 150줄 미만)은 통째로 읽어도 된다.

## 흔한 흐름

| 질문 | 순서 |
| --- | --- |
| 이 레포 구조 파악 | 1 → `outline.py <핵심 디렉터리> --depth 0` → 진입점 몇 개만 범위 읽기 |
| `foo`는 어디 정의돼 있나 | `search.py '\bfoo\b' -- -l` → 후보 파일 `outline.py` → 해당 범위 읽기 |
| `foo`를 누가 부르나 | `search.py --ast 'foo($$$)' --lang <언어>` (많으면 파일별 개수 보고 좁힘) |
| 큰 파일 하나 이해 | `outline.py <파일>` → 관련 심볼 범위만 차례로 읽기 |
