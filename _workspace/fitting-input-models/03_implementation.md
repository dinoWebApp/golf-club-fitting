# 03_implementation.md — FittingSession/ClubFitting 모델 + 마이그레이션 (Phase 3)

작성: 2026-12-22 / developer-lite (절약, Full 파이프라인)

## 변경 파일

| 파일 | 변경 |
|---|---|
| `db/migrate/20261222000002_create_fitting_sessions.rb` | 신규 — INPUT 7필드 + status(default "pending") + ai_model/error_message nullable |
| `db/migrate/20261222000003_create_club_fittings.rb` | 신규 — references + 복합 유니크 인덱스 [fitting_session_id, position] |
| `app/models/fitting_session.rb` | 신규 — BALL_FLIGHTS/STATUSES 상수 + INPUT-001~008 검증 |
| `app/models/club_fitting.rb` | 신규 — CLUB_TYPES 상수 + 행 단위 검증 |
| `db/schema.rb` | 마이그레이션 자동 반영 |

## 핵심 결정

1. **컬럼명 `model_name` → `club_model_name` (PRD §3.1 명세 변경 필요)** — `model_name`은 ActiveModel의 `model_name` 예약 메서드와 충돌하여 `DangerousAttributeError`로 인스턴스화 자체가 불가. PRD §3.1 테이블 정의에 이 변경을 반영할 것(오케스트레이터 Phase 4/9에서 현행화 권장).
2. status 기본값: 마이그레이션 `default: "pending"` (DB 레벨) — 모델 코드 중복 없음.
3. 단위 검증(구력 0.5 / 헤드스피드 0.1): Float 오차 방지 위해 `value.to_d * 2` / `* 10`이 정수인지 BigDecimal로 판정하는 커스텀 validate. `fractional_part`는 해당 BigDecimal 버전에 없어 `to_i` 비교로 구현.
4. enum 키워드 미사용 — 해시 상수 + inclusion(키 문자열) 조합, 컬럼에는 키 저장.
5. Rails 기본 numericality 메시지 대신 범위가 드러나는 한국어 메시지 사용(예: "키는 130~220cm 사이의 정수여야 합니다").
6. position 유니크는 모델 검증 없이 DB 복합 유니크 인덱스가 담당(브리핑 지시대로).

## 검증 결과

- `bin/rails db:migrate` — 통과 (schema.rb version 2026_12_22_000003)
- `bundle exec rubocop` — 36 files, **0 offenses**
- `bin/rails test` — **21 runs, 105 assertions, 0 failures, 0 errors** (기존 21건 회귀 없음, 테스트 파일 미수정)
- 경계값 러너 (일회성, 파일 변경 없음):
  - 키 129✗/130✓/220✓/221✗, "1.5"✗
  - 구력 49.5✓/50✓/50.5✗, 0.4✗/0.5✓/1.0✓ (BigDecimal 스텝 판정 정확)
  - 핸디 -5.0✓/40.0✓/40.1✗
  - 헤드스피드 149.9✓/150✓/150.1✗/100.099✗
  - 구질 "banana"✗ / "straight"✓
  - ClubFitting position 0✗/7✗, club_type "wood"✗, 세션당 position 중복 → DB 유니크 인덱스로 RecordNotUnique
  - club_fittings 없이 세션 저장 가능✓, 세션 삭제 시 결과 cascade 삭제✓, status 기본값 "pending"✓

## 미해결 사항

- PRD §3.1의 `model_name` → `club_model_name` 문서 현행화 (브리핑 범위 밖 — 오케스트레이터 처리 필요)
