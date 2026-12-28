# Phase 3 구현 산출물 — 성별(gender) 입력 (INPUT-011, 절약 모드 Developer)

## 변경 파일 (계층 순서)

1. `db/migrate/20261228000001_add_gender_to_fitting_sessions.rb` — 신규. `add_column :fitting_sessions, :gender, :string` (null 허용 — 기존 행 호환, 필수성은 모델 presence 담당 "왜" 주석)
2. `db/schema.rb` — 마이그레이션 자동 반영 확인 (L43 `t.string "gender"`)
3. `app/models/fitting_session.rb` — `GENDERS = { male: "남성", female: "여자" }.freeze` 상수 추가(BALL_FLIGHTS 패턴 준용), INPUT-001 presence 목록에 `:gender` 추가, `inclusion` 검증(키 저장, 한국어 메시지)
4. `app/services/fitting/generate_service.rb` — `user_message`에 `- 성별: #{GENDERS 라벨}` 추가(키→한국어 매핑, 첫 항목), `system_message`의 reason 인용 대상에 성별 추가 + "여성이면 여성용 경량 샤프트·경량 헤드 선택 등" 활용 명시. JSON 스키마·나머지 로직 미수정
5. `app/helpers/fittings_helper.rb` — `summary_items` 이름 다음에 `성별` 배지 추가, nil 시 "미입력" 폴백
6. `app/controllers/fittings_controller.rb` — `fitting_params` expect 배열에 `:gender` 추가
7. `app/views/fittings/new.html.erb` — 인트로 "9가지" → "10가지", 피팅 대상자 이름 바로 아래 성별 셀렉트(required, `include_blank: "성별을 선택하세요"`, 구질 셀렉트 패턴 준용)
8. `app/views/fittings/show.html.erb` — 요약 배지 개수 주석 9개 → 10개

## 결정 사항

- 컬럼 null 허용: 기존 세션 행(gender 미수집) 호환 — 브리핑 지시대로
- 성별은 AI 도출 입력이므로 프롬프트 user/system 양쪽에 반영(이번 작업 핵심)
- 테스트 파일 생성·수정 없음 (Full 파이프라인 — Phase 7 전담)

## 검증 결과

- `bin/rails db:migrate` — 성공 (20261228000001 migrated)
- `bundle exec rubocop` — 50 files inspected, no offenses
- 자체 러너(정리 완료, dev DB 잔여 행 0):
  - gender nil → invalid, "필수 입력입니다" (presence)
  - "female" → valid, 라벨 매핑 "여자"
  - "other" → invalid, "성별은 남성 또는 여자 중에서 선택해야 합니다" (inclusion)
- AI 실호출 없음

## 테스트 (Phase 7 갱신 대상 — 소스 약화 없이 그대로 보고)

`bin/rails test`: **99 runs, 284 assertions, 14 failures, 47 errors, 0 skips**

- 47 errors 전부 `ActiveRecord::RecordInvalid`(gender presence 누락) — 테스트 fixtures/valid_attributes에 `gender:` 미포함분
- 14 failures 전부 모델·통합 테스트의 valid fixture가 gender 누락으로 `valid?` false가 된 것 (예: `FittingSessionTest#test_weight_kg_boundaries`, `test_ball_flight_accepts_enum_keys_only`, `FittingFlowTest#test_case18/21` — 422 redirect 실패)
- 원인은 모두 동일: 소스의 기본 valid 속성 세트에 gender 없음 → ball_speed_mps 때와 동일 패턴

## Phase 6 반영
- BLOCKER 수정: `summary_items` 성별 배지 `session.gender.to_sym` → `session.gender.presence&.to_sym`(nil 행 상세 500 방지) + `generate_service.rb` user_message 동일 패턴 통일(우아한 저하 유지)
- 검증: rubocop 50 files no offenses / `bin/rails test` 99 runs, 14 failures + 47 errors 변화 없음(Phase 7 대상) / 러너로 nil gender → "성별 미입력" 반환 예외 없음 확인, 잔여 행 0
