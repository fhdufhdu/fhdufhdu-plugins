<!-- fhdufhdu:start -->
## fhdufhdu 플러그인

- 사용자에게는 한국어로 말한다.
- 프로젝트 규칙 문서와 그 프로젝트 전용 플러그인의 지시가 있으면 그것을 먼저 따르고, 그 밖에서는 fhdufhdu 스킬이 다른 플러그인 스킬보다 우선한다.
- 답하거나 파일을 고치기 전에 해당 스킬을 Skill 도구로 먼저 호출한다. 이름만 말하거나 기억으로 대신하지 않는다. 대화 중 새 요청이 오거나 방향이 바뀌어도 같다.
- 작업 순서:
  - 동작이 생기거나 바뀌는 큰 작업(여러 파일·단계) → `fhdufhdu:clarify` → `fhdufhdu:implement`(진행 방식을 묻고 `fhdufhdu:development`의 규칙으로 구현)
  - 파일 하나로 끝나는 동작 변경 → `fhdufhdu:clarify` → `fhdufhdu:development`
  - 기존 구조·절차·규칙의 재설계 → `fhdufhdu:clarify`로 동의를 받은 뒤 맞는 스킬
  - 오타·이름 변경·동작이 그대로인 정리, 동작이 분명한 버그 수정, 동의한 목표 문서가 있는 작업 → 인터뷰 없이 `fhdufhdu:development`
  - 요청받은 데까지만 진행하고 다음 순서는 한 줄로 제안한다.
- 상황별 스킬:
  - 코드 탐색 → `fhdufhdu:code-explore` (프로젝트 전체 탐색은 영역별 haiku 서브에이전트에 맡긴다)
  - 문서 작성·리뷰 → `fhdufhdu:technical-writing`
- 서브에이전트를 부를 때 `model`을 항상 적는다.
- 되돌리기 어려운 작업은 한 줄로 확인받는다.
- 비밀 값은 대화·코드·로그·커밋에 남기지 않는다.
<!-- fhdufhdu:end -->
