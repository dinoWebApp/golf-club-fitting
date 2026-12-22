# 02_prd_update.md — AUTH 도메인 문서 현행화 (구현 전)

작성: 2026-12-22 / 검증 주체: 오케스트레이터

## PRD.md AUTH 명세 정합성 검증 결과

| 절 | 범위 | 검증 |
|---|---|---|
| §2.1 계정/권한 모델 | L44-55 | ✓ 완비 — User 1행, 회원가입 없음, credentials 기반 seeds upsert, require_login |
| §3.1 users 테이블 | L58-65 | ✓ 완비 — email(unique), password_digest, has_secure_password |
| §4.1 인증 엔드포인트 | L80-87 | ✓ 완비 — GET/POST /login, DELETE /logout, 실패 시 ERR-AUTH-001 재렌더 |
| §5 UI 로그인 | L112-113 | ✓ 완비 — 중앙 정렬 카드, 에러 인라인, 프리미엄 무드(딥그린/화이트/골드) |
| §7.1 AUTH-001~004 | L167-173 | ✓ 완비 — 전면 차단/1행 보장/bcrypt/로그아웃 reset |
| §8 ERR-AUTH-001 | L210-211 | ✓ 완비 — 메시지 문구 확정 |
| §10 구현 순서 | L242-254 | ✓ 완비 — bcrypt→User/마이그레이션→seeds→concern/컨트롤러→라우팅→뷰 순서 명시 |

## 결정

- **PRD 수정 불필요** — AUTH 도메인은 명세가 구현 수준으로 완비되어 있음(누락 항목 없음 확인, "수정 사항 없음" 임의 판정 아님).
- **AGENTS.md**: 이번 단계에서 로드맵 체크박스는 구현 완료 후 Phase 9에서 갱신 (규칙상 "기능 완료 시" 갱신이므로 지금 수정하지 않음).
- 구현 세부(세션 키 이름, DashboardsController 스텁 등)는 ARCHITECTURE_CONVENTION과 01_plan.md가 규정 — PRD 수준 문서에 추가하지 않음.
