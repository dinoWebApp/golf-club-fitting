# 05_review.md — golfer_name 구현 리뷰 (Phase 5, reviewer-lite)

작성: 2026-12-22 / 판정: **CHANGES_REQUESTED** (WARNING 1건 — 논리·보안·Rule 정합성 전부 통과)

## 검증 결과 (브리핑 9항목)

| # | 항목 | 결과 |
|---|---|---|
| 1 | INPUT-009 정확성 | PASS — presence + length max 20 + normalizes(strip). runner 실측: nil→invalid("이름 필수 입력입니다"), 공백 전용→strip→""→invalid("필수 입력입니다", 타 필드와 동일 컨벤션), 20자→valid, 21자→invalid(커스텀 메시지), `"가"×20+" "`(raw 21)→strip 후 20자→valid. strip→길이 순서는 PRD L184 문구 순서와 일치. normalizes는 nil을 건드리지 않음(apply_to_nil 기본 false) |
| 2 | null 허용 컬럼 타당성 | PASS — 마이그레이션 nullable + 모델 presence 조합. 기존 행(id=14)은 nil로 조회되며 뷰가 `presence || "이름 미입력"` 폴백(index L26, helper L31). 스키마-마이그레이션 일치(version 000004, `t.string "golfer_name"`) |
| 3 | 프라이버시 하드 룰 | PASS — `app/services/fitting/generate_service.rb` system_message(L129~147)·user_message(L149~160) 직접 읽어 확인: golfer_name 참조 전무(7개 입력값만 인용). grep으로 app/lib 전역 확인 — 서비스·클라이언트·로그 경로 미포함 |
| 4 | 컨트롤러 | PASS — `:golfer_name`이 expect 배열 선두, 나머지 7키 유지. 키 `fitting`→`fitting_session` 수정은 본 작업이 아니라 위임 로그 "작업 4.5"(사용자 보고 3건 Fast 수정, form_with 실측 버그)로 사전 승인·기록됨 — 커밋 미완료로 diff에만 섞여 있음 |
| 5 | 뷰 | PASS — new: 폼 최상단(신체 정보 fieldset 위), maxlength 20·required·힌트·field_class/inline_error로 기존 필드와 동일 패턴. index: 행 제목 이름+날짜 보조 스타일, nil 폴백. show+helper: 배지 8개 첫 칸 이름. Tailwind 톤·구조 훼손 없음. ERB 자동 이스케이프로 XSS 없음 |
| 6 | ko.yml | PASS — `activerecord.attributes.fitting_session.golfer_name: "이름"` 단일 스코프(전역 오염 없음). runner 실측 full_message "이름 필수 입력입니다" |
| 7 | 예상 실패 분류 | PASS — `bin/rails test`: 60 runs, 10 failures + 23 errors. 10 failures=전부 FittingSessionTest(공용 valid attributes 누락), 23 errors 중 22건=RecordInvalid(전부 setup의 create!가 golfer_name presence 실패 — `record_invalid` 번역 누락은 사전 존재 격차로 표시 형태만 달라짐), 1건=case14 NoMethodError(세션 미생성 파생). 이질적 실패(진짜 소스 버그) 0건 |
| 8 | 범위 준수 | PASS — 테스트에 golfer_name 미추가(파라미터 키 4건은 작업 4.5 소속). seeds/AI 도메인(generate_service·zai/client) 무변경. fixtures는 users.yml만 존재해 미갱신 이슈 없음 |
| 9 | 기존 검증 회귀 | PASS — runner로 golfer_name 포함 + INPUT-001~008 경계(키 130/220 등) 조합 valid 확인. 전체 실행 수 60건 유지(테스트 수 불변) |

## 지적 사항 (수정 요청)

### WARNING — `app/views/fittings/new.html.erb:9` — INPUT-009 / PRD §4.1(L93)
- 인트로 문구 "7가지 정보를 입력하면 … 6종 클럽을 전부 피팅해 드립니다"가 8필드(이름 포함) 폼과 불일치.
- Phase 2에서 PRD §4.1을 "이름(피팅 대상자) 포함 8개 필드"로 현행화했고, 동일 화면의 오버레이 문구는 이번에 갱신했으나 인트로 문구만 미갱신 → 문서-UI 불일치 + 사용자 혼란(필수 8개를 입력해야 하는데 7개로 안내).
- 수정 근거: "7가지 정보" → "8가지 정보"(또는 이름을 별도 언급하는 문구). 1줄 수정.

## 비고

- `config/application.rb`(time_zone Seoul)·오버레이 문구 변경은 위임 로그 작업 4.5에 기록된 사전 승인 건 — 본 리뷰 대상 아님, 회귀 없음 확인.
- rubocop 45 files / 0 offenses 실측 재현(Phase 4 보고와 일치).
- Phase 7 tester: valid attributes·테스트 파라미터에 `golfer_name: "홍길동"` 추가 시 33건 전부 해소 예상(단일 원인 실증됨). `ko.activerecord.errors.messages.record_invalid` 번역은 본 작업 범위 외 사전 격차(03 보고서 기재와 일치).
