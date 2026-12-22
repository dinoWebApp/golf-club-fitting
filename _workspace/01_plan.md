# 01_plan.md — User 모델 + 관리자 로그인 (AUTH 도메인)

작성: 2026-12-22 / 규모: **Full** / 파이프라인: Phase 1→✋→2→3→4→5→6?→7→8→9

## 1. 작업 규모 판별 근거 (Full)

- 신규 도메인 (AUTH) ✓
- DB 스키마 변경 (`users` 테이블 신규 마이그레이션) ✓
- 변경 파일 10건 내외 ✓
- 비즈니스 로직 신규 구현 (인증·세션·seeds upsert) ✓

## 2. 범위 (PRD 근거)

- PRD §2.1(계정 모델), §3.1(users 테이블), §4.1(엔드포인트), §7.1(AUTH-001~004), §8(ERR-AUTH-001), §9(상수), §10(구현 순서 1·3·6·8·9·10 중 AUTH 해당분)
- 제외: FittingSession/ClubFitting, ZAI 클라이언트/GenerateService, 피팅 화면 — 후속 로드맵 단계

## 3. Phase 순서

| Phase | 주체 | 내용 |
|---|---|---|
| 2 문서 현행화 | 오케스트레이터 | PRD AUTH 명세 정합성 최종 검증(이미 완비 — 누락 시에만 보완), 결과 기록 |
| 3 구현 | Developer | 아래 구현 순서. Full이므로 테스트 파일 생성 금지 |
| 4 코드 정리 | 오케스트레이터 | `bundle exec rubocop` 기계적 검증 |
| 5 리뷰 | Reviewer | git diff 진입점, AUTH-001~004·ERR-AUTH-001 검증 |
| 6 수정 | Developer | 리뷰 지시 반영 (지시 있을 때만) |
| 7 테스트 | Tester | User 모델 단위 + 요청 테스트(리다이렉트·로그인 성공/실패·로그아웃) |
| 8 실행 검증 | 오케스트레이터 | `bin/dev` 부팅 + `/up` 헬스체크 + db:seed 확인 |
| 9 완료 보고 | 오케스트레이터 | AGENTS.md 로드맵 체크, progress.json 리셋 |

## 4. 호출 예정 에이전트 (일반 모드 프로필)

- Phase 3·6: `golf-club-fitting-developer` (Flash/high)
- Phase 5: `golf-club-fitting-reviewer` (GLM-5.4/high, 읽기 전용)
- Phase 7: `golf-club-fitting-tester` (Flash/high)

## 5. 변경 예상 파일

| # | 파일 | 변경 |
|---|---|---|
| 1 | `Gemfile` | bcrypt 주석 해제 (L23) → `bundle install` |
| 2 | `db/migrate/*_create_users.rb` | 신규 — email(unique index), password_digest |
| 3 | `app/models/user.rb` | 신규 — has_secure_password, email 검증 |
| 4 | `db/seeds.rb` | 관리자 1행 upsert (credentials `admin.email`/`admin.password` 기반) |
| 5 | `app/controllers/concerns/authentication.rb` | 신규 — require_login, current_user, 로그인/로그아웃 |
| 6 | `app/controllers/application_controller.rb` | concern include |
| 7 | `app/controllers/sessions_controller.rb` | 신규 — new/create/destroy |
| 8 | `app/controllers/dashboards_controller.rb` | 신규 — 로그인 착지용 최소 대시보드 스텁 (FIT 단계에서 대체) |
| 9 | `config/routes.rb` | root → 대시보드, /login GET/POST, /logout DELETE |
| 10 | `app/views/sessions/new.html.erb` | 신규 — 로그인 폼 (Tailwind 모바일 우선) |
| 11 | `app/views/dashboards/show.html.erb` | 신규 — 최소 대시보드 + 로그아웃 버튼 |
| 12 | `app/views/layouts/application.html.erb` | 플래시 영역 등 최소 정리 (필요 시) |

## 6. 관련 Rule ID

- **AUTH-001** 비인증 전면 차단 → `/login` 리다이렉트 (require_login 전 컨트롤러 적용, Sessions 제외)
- **AUTH-002** 관리자 1행 보장 — seeds upsert, 회원가입 경로 없음
- **AUTH-003** bcrypt 해시만 저장, 평문 기록 금지(소스·로그·`_workspace/` 전부)
- **AUTH-004** 로그아웃 시 session reset 완전 파기
- **ERR-AUTH-001** "이메일 또는 비밀번호가 올바르지 않습니다" + 폼 재렌더
- **UI-001/002/003** 로그인 화면 uibowl MCP 참조, Turbo 기반 전환, 모바일 우선

## 7. 리스크와 검증 방법

| 리스크 | 대응 |
|---|---|
| credentials에 `admin.email`/`admin.password` 미설정 시 seeds 실패 | 값은 사용자가 `bin/rails credentials:edit`로 직접 입력(에이전트 평문 취급 금지). Developer는 미설정 시 명확한 에러 메시지로 조기 실패 구현 |
| 커밋 0개 상태에서는 Reviewer의 `git diff` 진입점이 없음 | **구현 전 현재 골격을 초기 커밋으로 확정** (승인 시 확인) |
| bcrypt 미활성 상태 | Phase 3 최상단에서 주석 해제 + bundle install 선수행 |
| seeds 재실행 시 비밀번호 덮어써짐 | upsert 시맨틱으로 의도된 동작(PRD §2.1 "보장") — 기록만 남김 |

## 8. 검증 명령어

```bash
bundle exec rubocop          # Phase 4
bin/rails test               # Phase 7 이후 전체
bin/rails db:prepare && bin/rails db:seed   # Phase 8 (seeds 동작 확인)
bin/dev + /up 헬스체크        # Phase 8
```

## 9. Git 처리

- 구현 전: 현재 골격 초기 커밋 1회 (Reviewer diff 베이스라인 확보) — 승인 시 확인
- 구현 후 커밋: 사용자가 별도 요청할 때만
