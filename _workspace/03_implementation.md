# 03_implementation.md — AUTH 도메인 구현 (Full 파이프라인 Phase 3)

작성: 2026-12-22 / 담당: Developer (golf-club-fitting-developer)

## 1. 변경 파일 목록 (13건)

| # | 파일 | 변경 |
|---|---|---|
| 1 | `Gemfile` | bcrypt 주석 해제(L23) |
| 2 | `Gemfile.lock` | bundle install 반영 |
| 3 | `db/migrate/20261222000001_create_users.rb` | 신규 — email(null:false, unique index), password_digest(null:false), timestamps |
| 4 | `app/models/user.rb` | 신규 — has_secure_password, email presence/uniqueness(case_insensitive)/형식 검증 |
| 5 | `db/seeds.rb` | 교체 — credentials 기반 관리자 1행 upsert, 미설정 시 조기 실패 |
| 6 | `app/controllers/concerns/authentication.rb` | 신규 — require_login/log_in/log_out/current_user/logged_in? |
| 7 | `app/controllers/application_controller.rb` | Authentication include + 전역 `before_action :require_login` |
| 8 | `app/controllers/sessions_controller.rb` | 신규 — new/create/destroy |
| 9 | `app/controllers/dashboards_controller.rb` | 신규 — show(로그인 착지 스텁) |
| 10 | `config/routes.rb` | root → dashboards#show, login GET/POST, logout DELETE (health 유지) |
| 11 | `app/views/sessions/new.html.erb` | 신규 — 모바일 우선 로그인 카드 |
| 12 | `app/views/dashboards/show.html.erb` | 신규 — 환영 문구 + 로그아웃 버튼 |
| 13 | `app/views/layouts/application.html.erb` | notice 배너 추가, body_class 위임 구조 |
| - | `app/assets/builds/tailwind.css` | tailwindcss:build 재생성(산출물, 소스 아님) |

## 2. 핵심 구현 결정과 근거

- **전역 차단 + skip 방식(AUTH-001)**: ApplicationController에서 `before_action :require_login`을 기본 적용하고 SessionsController만 `skip_before_action` — 새 컨트롤러 추가 시 보호 누락이 발생하지 않는 fail-safe 구성. 플랜 §6 "전 컨트롤러 적용, Sessions 제외"와 일치.
- **log_out = reset_session(AUTH-004)**: 세션 키 부분 삭제가 아닌 완전 reset으로 세션 고정 공격 차단.
- **로그인 실패 메시지**: "이메일 또는 비밀번호가 올바르지 않습니다" 단일 문구(ERR-AUTH-001) + 422 재렌더. 사용자 열거 방지를 위해 어느 항목이 틀렸는지 구분하지 않음.
- **GET /login 로그인 중 재접근 시 / 리다이렉트**: PRD §4.1 명세 반영(redirect_if_logged_in before_action).
- **seeds 조기 실패(AUTH-003)**: `admin.email`/`admin.password` 미설정 시 "credentials에 admin.email / admin.password를 설정하세요 (bin/rails credentials:edit)" 메시지로 실패 — 값을 절대 출력하지 않음. upsert는 `find_or_create_by!(email:)` 후 비밀번호 갱신(멱등, 재실행 시 credentials 기준 동기화).
- **err 메시지 인라인 vs 레이아웃 배너 분리**: alert는 로그인 카드 내부 인라인(PRD §5), notice만 레이아웃 상단 배너 — 화면별 이중 표시 방지.
- **i18n 파일 미사용**: 한국어 UI 문구를 컨트롤러·뷰에 인라인 유지(컨벤션 "한국어 UI 문구") — locale 파일 변경은 브리핑 범위 외라 제외.
- **params.expect(email: :string, password: :string)**: 브리핑 지정 폼 그대로. 설치된 actionpack 8.1.4.1 소스에서 최상위 스칼라 키 permit+require 동작 확인.
- **body_class 위임**: 로그인(딥그린 풀블리드)과 대시보드(밝은 배경)가 하나의 레이아웃을 공유 — `content_for :body_class`로 배경만 화면이 위임.

## 3. uibowl 참조 결과 요약 (UI-001)

`search_ui_patterns(query="로그인", platform=MOBILE)` — 3건:

1. **빗썸 로그인** — 이메일·비밀번호 세로 필드 스택 → 풀폭 제출 버튼 1개의 최소 구성. 로그인 폼의 기본 골격으로 채택.
2. **앳플리 로그인** — 상단 중앙 브랜드 마크 + 세로 스택 CTA. 중앙 브랜드 마크 배치로 채택.
3. **열품타 로그인** — 중앙 로고+태그라인 후 버튼 하단 배치(참고).

적용: 세로 필드 스택 → 풀폭 로그인 버튼(빗썸) + 중앙 브랜드 마크(앳플리), 딥그린 그라디언트 배경 / 화이트 카드 / 골드(amber) 포인트 — 골프 프리미엄 무드. 에러는 카드 내부 인라인 박스(role="alert"). 모바일 우선 max-w-sm 카드, sm: 패딩 확장.

## 4. 검증 결과

| 명령어 | 결과 |
|---|---|
| `bundle exec rubocop` | **통과** — 29 files inspected, 0 offenses |
| `bin/rails db:prepare` | **통과** — users 마이그레이션 적용 |
| `bin/rails db:seed` | **설계대로 조기 실패** — "credentials에 admin.email / admin.password를 설정하세요 (bin/rails credentials:edit)" 출력, 값 미노출. **credentials에 admin.email/admin.password 미설정 상태**이며 값 생성·입력은 사용자 몫(브리핑 §③) |
| `bin/rails test` | **통과** — 0 runs, 0 failures, 0 errors (기존 골격 스위트 빈 상태, 테스트 작성은 Phase 7 Tester 전담) |
| `bin/rails tailwindcss:build` | 통과 — 신규 클래스 빌드 반영 확인 |
| 런타임 스모크(일회성 runner) | 비인증 GET / → **302 /login**(AUTH-001), GET /login → **200** 렌더, GET /up → **200** |

## 5. 미해결/후속

- credentials `admin.email`/`admin.password` 미설정 — 사용자가 `bin/rails credentials:edit`로 입력 필요(AUTH-003).
- 대시보드는 FIT 단계에서 세션 목록 화면으로 대체 예정(코드에 "왜" 주석 남김).
- Phase 7 Tester: User 모델 단위 + 요청 테스트(리다이렉트·로그인 성공/실패·로그아웃).
