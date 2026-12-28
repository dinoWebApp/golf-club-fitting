# Phase 5 리뷰 — 성별(gender, INPUT-011) 구현 검증 (golf-club-fitting-reviewer-lite, 2026-12-28)

## 판정: CHANGES_REQUESTED — BLOCKER 1건

### BLOCKER-1 — nil gender 상세 페이지 500 (FIT-004 재열람 훼손)
- `app/helpers/fittings_helper.rb:56`
  - `"성별 #{FittingSession::GENDERS[session.gender.to_sym] || '미입력'}"`
  - `session.gender`가 nil이면 `nil.to_sym`에서 NoMethodError. `|| '미입력'` 폴백은 to_sym 성공 후에만 평가되므로 nil 보호가 전혀 없음(주석 "기존 행 nil 폴백"은 의도만 존재).
  - **실증**: rails runner로 실제 DB nil 행(id 14·17 — 운영은 19·21·30이 동일 상태)에서 helper 호출 → `NoMethodError: undefined method 'to_sym' for nil at fittings_helper.rb:56 in summary_items` 재현.
  - **유입 경로**: `app/views/fittings/show.html.erb:29` → `summary_items(@fitting_session)` — 기존 nil gender 세션 상세(재열람) 즉시 500. 목록(index)은 summary_items 미호출로 안전(브리핑의 "목록 500"은 해당 없음 — 상세 한정).
  - **Rule**: FIT-004(피팅 결과·입력값 영속 저장·재열람) 정합성 훼손 + 운영 기존 행 전건 해당.
  - **수정 방향(Phase 6)**: `FittingSession::GENDERS[session.gender.presence&.to_sym] || '미입력'`
- 참고: `app/services/fitting/generate_service.rb:169`도 동일 `to_sym` 패턴이나, 잡은 `create`에서 save(presence+inclusion 검증) 통과 세션에만 예약되고 재처리 액션이 없어 nil 유입 경로 없음 — 수정 불요(헬퍼 수정 시 패턴 통일 권고 수준).

### 검증 통과 항목
1. INPUT-011 정확성 — presence(INPUT-001 목록 편입) + `inclusion`(male/female 키 저장, 한국어 메시지) — BALL_FLIGHTS 패턴과 완전 동일. "other" 등 이상값 거부(Developer 러너 실증 + 코드 대조 확인)
2. AI 프롬프트 — user_message 첫 항목 성별 라벨 매핑 + system_message reason 인용 대상에 성별 추가·여성용 경량 활용 명시. JSON 스키마·FIT-001 완결성 로직 미변경(diff 상 프로ンプ트 2줄만). golfer_name 프롬프트 미포함 유지(프라이버시 회귀 테스트 존재)
3. 폼·뷰 — 이름 아래 성별 셀렉트(include_blank·required·GENDERS 라벨), "9가지"→"10가지"(이름+성별+8개=10개, PRD §4.1 일치), 상세 배지 주석 10개(실제 summary_items 10항목 일치)
4. 마이그레이션 — nullable string, schema.rb 일치(`t.string "gender"`, version 20261228000001), 기존 행 무영향. 문서 현행화 규칙 준수(PRD §3.1·§4.1·§5·§7.2 + AGENTS.md 구현 전 반영)
5. 예상 실패 분류 — **61건 전부 단일 원인(테스트 빌더 gender 누락) 확인**
   - 44 errors: `ActiveRecord::RecordInvalid` — setup/create! 단계에서 gender 미포함 세션 생성 실패
   - 11 failures: `Expected false to be truthy` — `test/models/fitting_session_test.rb:5` valid_attributes에 gender 누락 → valid? false
   - 2 failures: `not a redirect! 422` — 통합 테스트 POST에 gender 없음 → ERR-INPUT 422
   - 1 error: `NoMethodError 'status' for nil` — fitting_flow_test.rb:65, 위 422로 세션 미생성 → find_by nil
   - helper nil 크래시로 인한 실패 0건(fitting_sessions fixture 미존재, summary_items 렌더 테스트 없음). AI 실호출 없음(전부 AI 호출 전 단계 실패)
6. 회귀 — `bin/rails test`: 99 runs / 14 failures + 47 errors(예상치 일치) / rubocop 50 files 0 offenses / 범위 준수(diff = INPUT-011 관련 + PRD/AGENTS 문서 + 하네스 산출물)

### 권고 (비차단)
- `generate_service.rb:169`도 헬퍼 수정과 동일한 `presence&.to_sym` 패턴으로 통일(현재 유입 경로 없어 불요, 일관성 차원)
