# 03_implementation.md — golfer_name 구현 (Phase 3, Full 절약)

작성: 2026-12-22 / developer-lite

## 변경 파일 (7)

1. `db/migrate/20261222000004_add_golfer_name_to_fitting_sessions.rb` — 신규. `add_column :fitting_sessions, :golfer_name, :string` (null 허용 — 기존 행 호환, 필수성은 모델 presence가 담당)
2. `app/models/fitting_session.rb` — INPUT-009: `normalizes :golfer_name`(strip) + `presence: true` + `length maximum: 20` (한국어 메시지)
3. `app/controllers/fittings_controller.rb` — `fitting_params` expect 배열 선두에 `:golfer_name`
4. `app/views/fittings/new.html.erb` — 신체 정보 fieldset 위에 "피팅 대상자 이름" 필드 (maxlength 20, required, 힌트·인라인 에러, 기존 스타일 준용)
5. `app/views/fittings/index.html.erb` — 행 제목 위치에 이름(굵게) + 날짜는 보조 스타일. null 호환 표기 "이름 미입력"
6. `app/views/fittings/show.html.erb` + `app/helpers/fittings_helper.rb` — `summary_items` 첫 배지로 이름 추가(8개), 주석 갱신
7. `config/locales/ko.yml` — `activerecord.attributes.fitting_session.golfer_name: "이름"` (presence 전체 메시지 "이름 필수 입력입니다")
8. `db/schema.rb` — 마이그레이션으로 자동 반영 확인

## 결정 사항

- **null 허용 컬럼 + 모델 presence**: 브리핑 지정대로. 기존 행(id=14)이 golfer_name nil이므로 목록·상세에 "이름 미입력" 폴백 표기 추가(null 행 호환)
- **ko.yml 라벨**: presence blank 메시지는 모델 스코프 "필수 입력입니다"가 적용되나 full_message 속성명이 "Golfer name"으로 노출 → `activerecord.attributes`에 라벨 "이름" 추가(1회 시도에서 errors.attributes 위치 오류 → 2회 시도에서 activerecord.attributes로 수정, 실측 확인 "이름 필수 입력입니다")
- 길이 초과 메시지는 속성명 없는 커스텀 문구("이름은 20자 이하로 입력해 주세요")라 라벨 불필요
- 이름은 AI 프롬프트에 미포함(플랜 §6 프라이버시 원칙) — Service 계층 변경 없음

## 검증 결과

- `bin/rails db:migrate` — 성공 (20261222000004 up)
- `bundle exec rubocop` — 45 files, **no offenses**
- 자체 러너(일회성, dev DB 잔여 행 정리 완료 — 총 1행=기존 id=14):
  - 이름 없음 → invalid, "이름 필수 입력입니다" ✓
  - `"  홍길동  "` → strip 저장 "홍길동" ✓
  - 21자 → invalid, "이름은 20자 이하로 입력해 주세요" ✓
  - 20자 → valid, 저장 성공 ✓

### bin/rails test — 60 runs, 207 assertions, **10 failures, 23 errors** (테스트 파일 수정 없음 — 브리핑 원칙)

전부 INPUT-009(golfer_name presence) 미반영이 원인의 단일 원인 회귀:

- FittingSessionTest 10건: 공용 valid attributes에 golfer_name 누락 → presence 실패
- Fitting::GenerateServiceTest 10건: 세션 생성 단계에서 invalid로 중단
- FittingFlowTest 4건: 통합 valid_params에 golfer_name 누락 → 422
- ClubFittingTest 8건(+3 error): 세션 create!가 RecordInvalid (부수: ko에 `record_invalid` 번역 미정의로 에러 메시지 노출 — 사전 존재 격차)

→ Phase 7 tester가 valid_params/fixture에 golfer_name("홍길동" 등) 추가하면 전부 해소 예상. 모델 검증은 약화하지 않음(브리핑 지침).

## 미해결 사항

- Phase 7 테스트 갱신 대기(위 목록)
- ko.yml에 `record_invalid` 한국어 번역 부재(사전 격차, 본 작업 범위 외 — 필요 시 별도 반영)

## Phase 6 반영 (2026-12-22)

- 리뷰 WARNING 1건 수정: `app/views/fittings/new.html.erb` 인트로 문구 "7가지" → "8가지 정보"(PRD §4.1 8필드 정렬)
- 검증: rubocop 0 offenses / test 60 runs, 10 failures, 23 errors — 실패 수 변화 없음(33건 유지, Phase 7 몫)
