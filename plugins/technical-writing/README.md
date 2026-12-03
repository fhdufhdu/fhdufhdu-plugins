# Technical Writing

[토스 테크니컬 라이팅 가이드](https://technical-writing.dev)의 원칙으로 기술 문서를 쓰고 리뷰하는 Codex·Claude Code 플러그인입니다. 문서 유형 정하기 → 정보 구조 만들기 → 문장 다듬기의 세 단계를 따르고, 문서는 합니다체로 씁니다.

## 설치

[저장소 README](../../README.md)에 따라 `fhdufhdu` 마켓플레이스를 등록한 뒤 설치합니다.

**Codex CLI**

```bash
codex plugin add technical-writing@fhdufhdu
```

**Claude Code 세션**

```text
/plugin install technical-writing@fhdufhdu
```

## 구성

| 구성 요소 | 하는 일 |
| --- | --- |
| `technical-writing` 스킬 | 새 문서 작성 절차, 리뷰 결과 형식, 빠른 체크리스트 |
| `references/doc-types.md` | 학습·문제 해결·참조·설명 문서의 목적, 필수 요소, 템플릿 |
| `references/information-architecture.md` | 한 페이지 한 주제, 가치 우선, 개요, 제목, 예측 가능성, 여러 페이지 구조 |
| `references/sentences.md` | 합니다체, 주체, 간결함, 구체성, 자연스러운 한국어, 일관성 |

## 사용

자연어로 요청하면 스킬이 선택됩니다. Claude Code에서는 `/technical-writing:technical-writing <요청>`으로도 부를 수 있습니다.

- `이 README 리뷰해줘`
- `결제 API 트러블슈팅 문서 써줘`
- `이 문단 문장만 다듬어줘`
- `SDK 문서 전체 구조 잡아줘`

## 라이선스

스킬 내용은 [toss/technical-writing](https://github.com/toss/technical-writing)(© 2024 Viva Republica, Inc.)을 요약·재구성한 것으로, 원저작물 라이선스를 따라 [CC BY-NC-SA 4.0](https://creativecommons.org/licenses/by-nc-sa/4.0/)으로 배포합니다. 원문의 해요체 예문은 합니다체로 바꿨습니다.
