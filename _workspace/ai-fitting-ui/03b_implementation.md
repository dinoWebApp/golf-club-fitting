# Phase 3b — 피팅 화면(FIT/UI) 구현 산출물

## uibowl 조회 결과 요약 (UI-001, 4회 조회)
1. "온보딩 × 텍스트 필드" — [플리토](https://uibowl.io/name/%ED%94%8C%EB%A6%AC%ED%86%A0?patterns=%EC%98%A8%EB%B3%B4%EB%94%A9&patternName=%EC%A0%95%EB%B3%B4%EC%9E%85%EB%A0%A5), [페이워크](https://uibowl.io/name/%ED%8E%98%EC%9D%B4%EC%9B%8C%ED%81%AC?patterns=%EC%98%A8%EB%B3%B4%EB%94%A9&patternName=%ED%9A%8C%EC%9B%90%EA%B0%80%EC%9E%85%20%ED%9B%84), [크랙](https://uibowl.io/name/%ED%81%AC%EB%9E%99?patterns=%EC%83%9D%EC%84%B1%ED%95%98%EA%B8%B0&patternName=%EC%8A%A4%ED%86%A0%EB%A6%AC%EB%A7%8C%EB%93%A4%EA%B8%B0%20-%202.%EC%8A%A4%ED%86%A0%EB%A6%AC%EC%84%A4%EC%A0%95) → **채택**: 크랙의 "필드 라벨+설명 힌트+필수 표시" 세로 스택 폼, 풀폭 하단 CTA, 섹션 구분. new.html.erb에 반영(신체/골프 2 fieldset, 단위·범위 힌트).
2. "목록 (PLP) × 리스트" — [왓섭](https://uibowl.io/name/%EC%99%93%EC%84%AD?patterns=%EB%AA%A9%EB%A1%9D%20(PLP)&patternName=%EB%82%B4%20%EA%B5%AC%EB%8F%85%20%EB%AA%A8%EC%95%84%EB%B3%B4%EA%B8%B0), 도미노, Bybit → **채택**: 왓섭의 "좌측 타이틀+요약 / 우측 상태 배지" 카드 리스트 행 구조, 라운드 카드+우측 배지.
3. "결과 상세 (PDP)" — 프레젬, LinkedIn Games ×2 → **채택**: 프레젬의 "결과 카드 나열 + 추천 아이템별 카드(이미지/스펙+CTA)" → 클럽별 카드(헤더 배지+브랜드·모델+스펙 표+근거 강조), LinkedIn의 완료 요약 배지 행.
4. "생성하기 × 로딩" — Meshy AI, 왓섭, 크랙 → **채택**: 생성 대기 시 딤 오버레이+스피너+진행 문구(loading-overlay_controller).

## 변경 파일
- 신규: app/controllers/fittings_controller.rb, app/helpers/fittings_helper.rb, app/views/fittings/{index,new,show}.html.erb, app/views/fittings/_club_fitting.html.erb, app/javascript/controllers/loading_overlay_controller.js
- 수정: config/routes.rb(root→fittings#index, resources :fittings), app/views/layouts/application.html.erb(헤더 추가, 로그인 화면은 hide_flash_banner와 동일 조건으로 숨김), app/javascript/controllers/index.js(자동 eager load라 수정 불필요 — 확인만)
- 삭제: app/controllers/dashboards_controller.rb, app/views/dashboards/, app/javascript/controllers/hello_controller.js

## 설계 결정
- status는 해시 상수 기반 문자열이므로 `status == "completed"` 비교(Rails enum 술어 없음)
- index 카드 전체 클릭: 절대배치 오버레이 링크(z-10) + 삭제 링크(z-20, turbo_method: :delete + confirm)
- decimal 무음 보정 차단: 구력 step 0.5 / 핸디 step 0.1 / 헤드스피드 step 0.1 (이전 리뷰 WARNING 보완)
- failed 상세: error_message 표시 + "새 피팅으로 다시 시도" (세션 재실행 API 없음 — PRD §4.2)
- pending 상세: 방어적 대기 화면(동기 실행이라 도달 확률 낮음)
- 검증 에러: 최상단 요약 박스 + 필드별 인라인 + border-rose 강조(ERR-INPUT-001)
- 오버레이는 submit 이벤트에서만 표시 — 브라우저 required 검증으로 막힌 제출은 이벤트 미발생

## 검증 결과
- rubocop: 42 files inspected, no offenses detected (1건 autocorrect 후 0건)
- bin/rails test: 43 runs, 241 assertions, 0 failures, 0 errors (기존 43건 회귀 없음)
- tailwindcss:build: Done (v4.3.5)
- 스모크: GET / → 302 /login(전역 인증 보호 확인), /up → 200, /login → 200, /fittings/new(비인증) → 302 /login
- ERB 컴파일: fittings 4개 뷰 handler 컴파일+AST 파싱 OK (레이아웃은 smoke 200으로 확인)
- 정리: 서버 종료, 임시 파일 삭제 완료

## Phase 6 반영 (2026-12-22, Developer Lite — 리뷰 피드백 5건)

1. **CRITICAL 1 — 오버레이 Stimulus 범위 수정**: new.html.erb의 오버레이 div를 form 블록 내부로 이동(fixed inset-0이라 렌더링 무관) + loading_overlay_controller.js에 `disconnect()`에서 body `overflow-hidden` 제거 추가. ERB 소스상 div가 `form_with ... do |form| ... end` 내부에 위치하는 것으로 구조 검증(비인증 302로 러너 렌더 불가 — 소스/DOM 구조 검증으로 대체).
2. **CRITICAL 2 — specs 비해시 검증**: generate_service.rb valid 조건에 `c["specs"].is_a?(Hash)` 추가(AI-005). stub 러너 실증: specs=문자열 → 완결성 실패 → 재시도 → result=failure / status=failed / club_fittings=0행. 빈 해시 `{}`는 ClubFitting의 specs presence(FIT-002)로 RecordInvalid → parse_failed → failed 처리를 채택(스펙 없는 클럽 저장 거부) — stub 실증 동일 결과.
3. **WARNING 2 — 기본 로케일 ko**: config/application.rb에 `config.i18n.default_locale = :ko` + config/locales/ko.yml 신규(date/time formats.long 한국어, activerecord errors.messages blank/invalid/taken — UserTest 영문 메시지 기대 호환). 러너 실증: default_locale=ko, `l(Time.now, format: :long)` → "2026년 12월 22일 (화) 13:25".
4. **WARNING 3 — 오타**: lib/zai/client.rb:13 `AI-04` → `AI-004`.
5. **WARNING 1 — 기록만**: 05_review.md WARNING 1에 "credentials 설정 후 실호출 스모크 1회 권장 — Phase 9 안내 예정" 추가.

검증: rubocop 42 files / 0 offenses, bin/rails test 43 runs / 241 assertions / 0 failures 0 errors(회귀 없음), tailwindcss:build Done. stub 러너 일회성 스크립트 /tmp 삭제 완료.
