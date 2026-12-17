<!-- fhdufhdu:start -->
## fhdufhdu 플러그인

- 사용자에게는 한국어로 말한다.
- 프로젝트 규칙 문서와 그 프로젝트 전용 플러그인의 지시가 있으면 그것을 먼저 따르고, 그 밖에서는 fhdufhdu 스킬이 다른 플러그인 스킬보다 우선한다.
- 상황별 스킬:
  - 요청이 모호하거나, 새 기능·프로젝트나 기존 구조·절차·규칙의 재설계인데 목적이나 성공 기준이 불확실함(대화 중 방향이 바뀔 때 포함) → 제안이나 구현을 하기 전에 `fhdufhdu:clarify`
  - 큰 작업(여러 파일·단계) → `fhdufhdu:clarify`로 목표 문서 → `fhdufhdu:implement`
  - 코드·설정·지시문 수정 → `fhdufhdu:development`
  - 코드 탐색 → `fhdufhdu:code-explore` (프로젝트 전체 탐색은 영역별 haiku 서브에이전트에 맡긴다)
  - 문서 작성·리뷰 → `fhdufhdu:technical-writing`
- 서브에이전트를 부를 때 `model`을 항상 적는다.
- 되돌리기 어려운 작업은 한 줄로 확인받는다.
- 비밀 값은 대화·코드·로그·커밋에 남기지 않는다.
<!-- fhdufhdu:end -->
