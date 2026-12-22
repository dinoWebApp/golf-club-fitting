# 02_prd_update.md — 피팅 모델 도메인 문서 현행화 (구현 전)

작성: 2026-12-22 / 검증 주체: 오케스트레이터 / 모드: 절약(lite)

## PRD 명세 정합성 검증 결과

| 절 | 범위 | 검증 |
|---|---|---|
| §3.1 테이블 | L58-65 | ✓ 완비 — fitting_sessions 10컬럼(타입·precision 명시), club_fittings 7컬럼. status 기본값 미명시 → 구현 결정 사항 |
| §3.2 관계 | L66-71 | ✓ 완비 — has_many dependent: :destroy, belongs_to, User와 연관 없음 명시 |
| §3.3 검증 위치 | L72-77 | ✓ 완비 — INPUT 검증은 모델, 6행 완결(FIT-001)은 서비스 계층 — 범위 경계 명확 |
| §7.2 INPUT-001~008 | L174-184 | ✓ 완비 — 7필드 필수 + 범위·단위 전부 명시 |
| §7.3 FIT-003 | L185-191 | ✓ 완비 — position 1~6 고정 |
| §9 상수 | L222-241 | ✓ 완비 — BALL_FLIGHTS/STATUSES/CLUB_TYPES 한국어 라벨 해시 |

## 결정

- **PRD 수정 불필요** — 데이터 모델·INPUT 규칙이 구현 수준으로 완비(누락 항목 없음 확인).
- PRD에 미명시된 구현 수준 결정 (PRD 반영 없이 구현에서 결정·기록):
  1. `status` 마이그레이션 default `"pending"` (STATUSES 정의와 일치)
  2. `ball_flight`/`status`/`club_type` 컬럼에는 **키**(slice 등)를 저장, 한국어 라벨은 §9 상수로 화면 단계에서 매핑
  3. `club_fittings` 복합 유니크 인덱스 `[fitting_session_id, position]` — FIT-003 무결성의 DB 레벨 방어(구현 세부)
- AGENTS.md 로드맵 체크박스는 Phase 9에서 갱신.

## 추가 현행화 (Phase 3 구현 중 발견 — 2026-12-22)

- **PRD §3.1 컬럼명 변경 반영 완료**: `club_fittings.model_name` → `club_model_name` — Rails `ActiveModel#model_name` 예약 메서드 충돌로 인스턴스화 실패(`DangerousAttributeError`)하는 Rails 제약. AI 응답 JSON(§6, L155)의 `model_name` 필드는 **외부 API 계약이라 유지**하며, GenerateService가 DB 컬럼으로 매핑한다(후속 AI 도메인 작업 시 브리핑에 포함).
- §4.2/L103의 파싱 서술은 AI 응답 필드 기준이라 변경 없음.
