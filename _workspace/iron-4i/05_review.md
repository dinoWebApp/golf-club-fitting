# 05_review.md — 아이언 세트 4I~PW 7개 구성 명시 검증 (Standard Phase 5, 절약 모드)

심사: golf-club-fitting-reviewer-lite / 2026-12-27 / 대상: `git diff HEAD` (generate_service.rb, generate_service_test.rb)

## 판정: CHANGES_REQUESTED

## 검증 결과 (브리핑 6항목)

1. **PRD 정합** — 7개 구성·4I·길이(4I) 39.0" 예시는 §7.3 FIT-002(2026-12-27)와 일치. 단, CPM(4I) 예시값 262는 PRD 신규 예시(245)와 불일치(아래 지적 1). PRD §4 L117에 "아이언 5~P" 잔존(아래 지적 2).
2. **기존 규칙 충돌 없음** — FIT-001: `extract_and_validate_clubs`가 `clubs.size == 6` + club_type 집합 일치를 강제하므로 "6종"은 클럽 타입 수, 아이언 7개는 1카드 specs 내 개별 키임이 코드로 분리됨. AI가 오해해 아이언을 다중 카드로 출력해도 재시도→failed로 데이터 오염 없음. FIT-005 애프터마켓 한정·킥 포인트 생략 금지·단위 괄호 금지(값 표기)·세트 공통 단일 키 문구 모두 무손상. "길이(4I)"는 클럽 식별자 접미로 허용 범위.
3. **UI 영향 없음** — `_club_fitting.html.erb`가 `grouped_specs`(식별자 접미 ∉ UNIT_IDENTIFIERS → 클럽 탭)로 동적 렌더링. "길이(4I)" → 4I 탭 자동 생성(7탭), 뷰·helper 무변경으로 커버 확인.
4. **단위 테스트** — case11l 신규 1건 추가, 기존 case11a~11k 전량 무손상. "7개"는 system_message 내 유일 출현으로 회귀 가드로 기능함. 단언 강도 권고는 아래 비차단 2건.
5. **전체 회귀** — `bin/rails test` 98 runs / 595 assertions / 0 failures / 0 errors, rubocop 49 files 0 offenses. AI 실호출 없음(기존 stub 구조 유지).
6. **범위 준수** — 코드 변경은 system_message 3행 치환+테스트 1건뿐. PRD.md·progress.json·delegation log는 Phase 산출물(문서·기록)로 범위 외 런타임 영향 없음.

## 지적 목록 (수정 필요)

1. **`app/services/fitting/generate_service.rb:153`** — [WARNING·필수] 신규 예시 `"CPM(4I)": "262(측정 조건에 따른 추정치)"`가 같은 프롬프트 152행의 자체 규칙("길이가 짧아질수록 주파수가 올라가므로 클럽별로 다르다")과 역전 — 4I(39.0")는 5I(38.5")보다 길므로 CPM이 낮아야 하나 예시는 262 > 5I 258로 반대. PRD §7.3 신규 예시(`CPM(4I): 245`)와도 불일치. 프롬프트 예시 앵커링이 실출력 오염을 낸 운영 전례(단위 괄호 가짜 탭 버그)가 있어, 모델이 세트 CPM 순서를 예시 따라 잘못 제시할 위험. **수정: 262 → 245 등 5I보다 낮은 값으로 정렬(규칙·PRD·물리 3중 일치).**
2. **`PRD.md:117`** — [WARNING·필수] §4 화면 명세에 "**세트 구성 항목(아이언 5~P**, 웨지 3종 등)" 잔존 — §7.3은 4I~PW 7개로 갱신됐으나 §4만 구청되어 PRD 내부 모순. AGENTS.md 문서 현행화 규칙(구현 전 PRD 전체 반영)에도 어긋남. **수정: "아이언 5~P" → "아이언 4~P".**

## 비차단 권고

- `generate_service.rb:155` — 신규 예시 행(154)에 완전히 포섭되는 구 "예:" 행(토크·CPM·킥 포인트 항목만 154가 더 많음). 3행 연속 예시는 토큰 낭비·모호성 소지 — 155행 삭제 권고(기존 중복 패턴의 연장이므로 이번 정리 기회에 수습 권장).
- `test/services/fitting/generate_service_test.rb:216` (case11l) — `"7개"`·`"4I"` 단편 단언은 구성 변경 일부를 놓칠 수 있음. `"4I·5I·6I·7I·8I·9I·PW"` 전체 시퀀스 단언으로 강화 권고.

## 결론

로직·가드·UI·회귀는 모두 통과. 프롬프트 예시 1값(CPM 4I)과 PRD 잔존 문구 1곳만 수정하면 완료 — 재검토는 해당 2라인만 확인하면 충분.
