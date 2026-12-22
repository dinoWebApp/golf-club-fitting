# Phase 7 테스트 보고서 — FittingSession/ClubFitting 모델 (절약 모드 Tester)

날짜: 2026-12-22

## 결과 요약

- 전체 스위트: **43 runs, 241 assertions, 0 failures, 0 errors** (기존 AUTH 21건 회귀 없음 green)
- 신규 모델 테스트: 22건 (FittingSession 12 + ClubFitting 10)
- Rubocop: 38 files inspected, **no offenses** (테스트 파일 9건 위반 → `-a` 자동 수정 후 0)
- 실행 시간: 전체 0.62초
- 발견 코드 버그: 0건 (BLOCKED 없음, 에스컬레이션 불필요)

## 케이스 매핑 (브리핑 13건)

| # | 케이스 | 파일/테스트 | 결과 |
|---|---|---|---|
| 1 | INPUT-001 7필드 nil 각각 실패 + 정상 통과 | fitting_session_test: required field 루프 | PASS |
| 2 | INPUT-002~004 경계(129/130/220/221, 29/30/180/181, 9/10/100/101) + 비정수 129.5 + 한국어 메시지 | 각 boundary 테스트 | PASS |
| 3 | INPUT-005 0✓/49.4✗/49.5✓/50✓/50.5✗/-0.5✗ | golf_experience_years step and range | PASS |
| 4 | INPUT-006 -5.0✓/-5.1✗/40.0✓/40.1✗ | handicap boundaries | PASS |
| 5 | INPUT-007 5키 전부✓, "banana"/"슬라이스"✗ | ball_flight accepts enum keys only | PASS |
| 6 | status 기본값 pending, ai_model/error_message null 허용 | new session defaults | PASS |
| 7 | 결과 없이 저장 가능 + dependent: :destroy | session saves without club_fittings | PASS |
| 8 | 유효한 ClubFitting 행 저장 | valid club_fitting saves | PASS |
| 9 | club_type 6키✓/"banana"✗, position 1/6✓, 0/7✗ | club_type/position 테스트 | PASS |
| 10 | brand/club_model_name/specs/reason nil 거부 | nil text fields + nil specs DB-level | PASS |
| 11 | 세션 없이 단독 생성 실패 (belongs_to 필수) | without fitting_session fails | PASS |
| 12 | 복합 유니크 [fitting_session_id, position] — 동일 세션 중복 RecordNotUnique, 타세션 허용 | duplicate/same position 테스트 | PASS |
| 13 | BALL_FLIGHTS/STATUSES/CLUB_TYPES 상수 일치 (한국어 라벨, 표시 순서) | constants 테스트 | PASS |

## 발견 이슈

### 코드 버그로 판명: 없음

- 브리핑 WARNING 1·2 대로 decimal scale-1 반올림 캐스트 동작을 확인: `"100.099"` → 속성값 100.1로 검증 통과, `"49.4"`는 0.5 단위 위반으로 정상 거부. 세밀값(0.01자리) 거부 테스트는 작성하지 않았고, 캐스트 동작 자체를 assertion으로 고정함.

### 참고 사항 (경계 수준, 수정 권장 — 기능 결함 아님)

1. **ClubFitting `specs` 모델 presence 검증 누락**: `app/models/club_fitting.rb`가 brand/club_model_name/reason은 모델에서 검증하지만 specs는 검증하지 않음. `specs: nil`은 DB `null: false` 제약(`ActiveRecord::NotNullViolation`)으로만 거부됨. 최종 동작은 안전하나 컨트롤러 422 폼 재렌더 흐름에서는 모델 검증으로 잡히는 편이 일관적. 테스트는 현재 동작(DB 레벨 거부)을 그대로 단언함.
2. FittingSession INPUT-005의 49.4/50.5 케이스에서 두 에러 메시지(단위/범위)를 각각 단언 — 검증 메시지 분기 정상 확인.

## 손댄 파일

- `test/models/fitting_session_test.rb` (신규)
- `test/models/club_fitting_test.rb` (신규)
- `app/`, `db/`, `config/` 소스 수정: 없음
