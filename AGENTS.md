# AGENTS.md — Golf Club Fitting

ZCode와 모든 서브에이전트가 읽는 프로젝트 지식 베이스 **인덱스**. 상세 명세는 `PRD.md`, 아키텍처 표준은 `ARCHITECTURE_CONVENTION.md`를 참조한다.

---

## 프로젝트 개요

골프 클럽 전 종목(드라이버·우드·유틸리티·아이언·웨지·퍼터)을 AI가 피팅해주는 **관리자 1인 전용 웹앱**.

- 입력: 키·몸무게·나이·구력·G핸디·구질·드라이버 헤드 스피드 (7개 필수)
- 출력: 클럽별 특정 브랜드·모델·상세 스펙 + 그 스펙을 피팅한 상세한 근거
- AI: ZAI `glm-5.3-flash`, thinking low — API 키는 Rails credentials에서만 읽음
- 인증: 관리자 계정 1개 로그인 (회원가입 없음, `seeds`로 계정 보장)
- UI: uibowl MCP 참조 퍼블리싱, Tailwind, 모바일 우선

## 기술 스택

| 영역 | 기술 |
|---|---|
| 언어/프레임워크 | Ruby 4.0.10, Rails 8.1.4 |
| DB | SQLite3 (단일 파일, `storage/*.sqlite3`) |
| 프론트엔드 | ERB + Hotwire(Turbo+Stimulus) + Tailwind(tailwindcss-rails) + importmap |
| 서버/배포 | Puma + Thruster, Kamal + Docker |
| 정적분석 | Rubocop(rubocop-rails-omakase), Brakeman, bundler-audit |
| 테스트 | Minitest + Capybara(시스템 테스트) |
| 기타 | Solid Cache/Queue/Cable, Propshaft |

## 빌드 및 실행 명령어

```bash
bin/setup                          # 최초 의존성+DB 준비
bin/dev                            # 개발 서버 (web + tailwindcss watch)
bin/rails db:prepare && bin/rails db:seed
bundle exec rubocop                # 린트
bin/rails test                     # 전체 테스트
bundle exec brakeman               # 보안 정적분석
```

## 데이터베이스

- 테이블: `users`(관리자 1행), `fitting_sessions`(입력값+status), `club_fittings`(세션당 정확히 6행)
- 관계: `FittingSession has_many :club_fittings, dependent: :destroy`
- Enum: `ball_flight`(슬라이스/훅/페이드/드로우/스트레이트), `status`(pending/completed/failed), `club_type`(driver/fairway_wood/utility/iron/wedge/putter) — 상세는 PRD §9
- 마이그레이션은 항상 스키마 변경과 함께 생성하고 `bin/rails db:migrate`로 검증한다

## 아키텍처 (요약)

계층 의존 방향: `Controller → Service → Model`, 외부 API는 Service 계층에서만 호출. **상세 규칙은 루트 `ARCHITECTURE_CONVENTION.md`(v1.2.1)가 최상위 기준**이며, 이 문서는 요약만 담는다.

```
app/controllers   SessionsController, FittingsController (얇은 액션, before_action 인증)
app/models        User(has_secure_password), FittingSession(입력 검증), ClubFitting
app/services/fitting/generate_service.rb   AI 호출→파싱→6행 트랜잭션 저장
app/jobs/fitting_generation_job.rb         AI 생성 백그라운드 실행 (Solid Queue — POST는 예약만 하고 즉시 응답)
lib/zai/client.rb                          ZAI HTTP 클라이언트 (키·모델 상수)
app/views         ERB + Tailwind + Turbo Frame/Stream
app/javascript/controllers Stimulus (로딩 오버레이, 폼 힌트)
```

## 핵심 비즈니스 규칙 (Rule ID 요약 — 상세는 PRD §7)

| Rule | 한 줄 요약 |
|---|---|
| AUTH-001 | 비인증 접근 전면 차단 → `/login` 리다이렉트 |
| AUTH-002 | 관리자 계정 1개만 (회원가입 없음) |
| AUTH-003 | 비밀번호 bcrypt 해시만 / 평문·키 평문 기록 금지 |
| INPUT-001~011 | 이름(피팅 대상자, 1~20자)·성별(남성/여자) + 8개 입력 필수 + 범위 검증 (키 130~220, 몸무게 30~180, 나이 10~100, 구력 0~50년, G핸디 -5.0~40.0, 구질 enum, 헤드스피드 50~150mph, 볼 스피드 30.0~100.0 m/s). 이름은 AI 프롬프트 미포함, 성별·볼 스피드는 피팅 도출에 사용 |
| FIT-001 | 6종 클럽 모두 포함 — 하나라도 누락 시 세션 실패 |
| FIT-002 | 브랜드·모델·상세 스펙 + **피팅 근거 서술 필수** |
| FIT-003 | 표시 순서 드라이버→우드→유틸→아이언→웨지→퍼터 고정 |
| FIT-004 | 피팅 결과와 입력값은 세션 단위로 영속 저장·재열람 |
| FIT-005 | 샤프트 추천은 애프터마켓 피팅샤프트 한정(순정·스톡 제외, 프롬프트 유도) |
| AI-001 | 모델 `glm-5.3-flash` + thinking low 고정 변경 금지 |
| AI-002 | API 키는 credentials(`zai.api_key`)에서만 — 소스·문서·로그 평문 금지 |
| AI-003 | 파싱 실패 시 1회 재시도 후 failed |
| UI-001 | 화면 작업 전 uibowl MCP로 UI 패턴 참조 |

## API / 화면 컨벤션

- 서버 렌더링 ERB 기본, 부분 갱신은 Turbo Frame/Stream — SPA 프레임워크 도입 금지
- 컨트롤러는 `params.expect` Strong Parameters, 검증 실패 시 422 + 폼 재렌더
- 에러 코드: ERR-AUTH-001 / ERR-INPUT-001 / ERR-AI-001~004 (PRD §8)
- 라우트: `root` → 대시보드, `resources :fittings`(new/create/show/destroy), `/login`, `/logout`

## 코딩 컨벤션

- Rubocop omakase 설정을 따른다 — 커밋 전 `bundle exec rubocop -A` 아닌 `-a`(안전 수정) 후 남은 위반은 수동 해소
- 서비스 객체는 `app/services/{도메인}/{동사}_service.rb`, 클래스 메서드 `call` 진입점
- 한국어 UI 문구, 영어 식별자. 주석은 "왜"만 남긴다
- 민감 정보(credentials 값, `.env`)는 절대 파일·로그·보고서에 기록하지 않는다

## 테스트 전략

- 모델: 검증·enum·관계 단위 테스트
- 서비스: `Fittings::GenerateService` — 정상/AI 파싱 실패/6종 미완성/네트워크 오류 (ZAI 클라이언트는 stub)
- 요청: 인증 리다이렉트, 피팅 생성 흐름, 목록/삭제
- 테스트는 AI 실호출 없이 stub으로 고정한다

## 하네스: golf-club-fitting 개발 자동화

- **진입점**: `/golf_club_fitting_orchestrator`(일반, 메인 GLM-5.4), `/golf_club_fitting_orchestrator_lite`(절약, 메인 GLM-5.3-Flash) — 양쪽 모두 `.zcode/skills/golf-club-fitting-orchestrator/SKILL.md` 하나를 로드한다
- **승인 게이트(하드 룰)**: 오케스트레이터는 플랜 보고 후 `AskUserQuestion`으로 승인을 받기 전까지 Developer/Reviewer/Tester를 호출하거나 코드를 수정하지 않는다. Fast/Standard/Full 모든 규모에 공통 적용
- **규모 파이프라인**: Fast(메인 직접 수정+자체 검증) / Standard(Developer→Reviewer 필수, Developer가 단위 테스트 작성) / Full(Phase 0~9, Tester 전담 테스트)
- **서브에이전트 프로필 6개**: `golf-club-fitting-{developer,reviewer,tester}` + `-lite` 3종 — 모델은 `providerId/modelId` 슬래시 형식 필수(bare 이름 금지 — model/thoughtLevel이 조용히 탈락함)
- **모델 정책**: developer=Flash/high, reviewer=GLM-5.4/high(읽기전용), tester=Flash/high, lite=Flash(low/high/low) — 실측 기준 `account:zai-individual-coding-plan/*` (2026-12-22 ListModels 확인, GLM-5.4 존재 → 폴백 불필요)
- **진행 상태**: `.zcode/progress.json`, **작업 산출물**: `_workspace/` (Phase 번호 접두 파일)
- **PRD 부분 읽기**: 모든 서브에이전트는 PRD 전문 읽기를 금지하며 브리핑이 지정한 절·행 범위만 읽는다
- **서킷 브레이커**: 동일 에러 2회 연속 실패 시 Developer는 `BLOCKED` 반환 → 메인 1차 진단 → 필요 시 Reviewer 조언 1회 → 사용자 에스컬레이션
- **프로덕트 런타임 AI 모델(glm-5.3-flash/low)과 하네스 모델 정책은 별개** — 혼동 금지
- 병렬 배치(§6.14)는 미채택(2026-12-22). 필요 시 `$harness` 동기화로 추가

## 구현 진행 상황 (로드맵)

- [x] Rails 8.1 골격 (Gemfile, Kamal, Tailwind, Solid 계열)
- [x] 하네스 최초 구성 (2026-12-22 — AGENTS.md/PRD.md/명령어/스킬/프로필 6개)
- [x] User 모델 + 관리자 로그인 (AUTH 도메인) — 2026-12-22 Full 파이프라인 완주 (리뷰 APPROVED, 테스트 21건 PASS, 헬스체크 200; 대시보드는 FIT 단계 대체 예정 스텁)
- [x] FittingSession/ClubFitting 모델 + 마이그레이션 (INPUT 검증 포함) — 2026-12-22 Full(절약 모드) 완주. `club_fittings.club_model_name`(Rails model_name 충돌로 PRD 현행화), 복합 유니크 [session, position]
- [x] ZAI 클라이언트 + Fittings::GenerateService (AI 도메인) — 2026-12-22 완주. `lib/zai/client.rb`(상수·credentials·Net::HTTP), ERR-AI-001~004 매핑, 1회 재시도, `app/services/fitting/`+`Fittings::` 네임스페이스는 Zeitwerk 인플렉터로 공존
- [x] 피팅 입력 폼 → 결과 상세 → 세션 목록 화면 (FIT/UI 도메인, uibowl 참조) — 2026-12-22 완주. root→fittings#index(대시보드 스텁 삭제), Stimulus 로딩 오버레이, `default_locale=:ko`+ko.yml
- [x] 테스트 보강 (모델/서비스/요청) — 2026-12-22 완주. 전체 68건(모델+서비스+통합+AUTH/seeds, INPUT-009·프라이버시 회귀 포함) green
- [x] 피팅 대상자 이름 입력 (golfer_name, INPUT-009) — 2026-12-22 Full(절약 모드) 완주. nullable 컬럼+presence·20자·strip, 목록·상세 표시, AI 프롬프트 미포함(프라이버시 회귀 테스트)

## 문서 현행화 규칙

- 도메인·API·규칙 변경은 **구현 전**에 PRD.md와 이 문서에 먼저 반영한다
- 기능 완료 시 이 문서의 로드맵 체크박스를 갱신한다
- 이 문서는 150~200줄 인덱스로 유지한다 — 상세는 PRD/ARCHITECTURE_CONVENTION으로 분리
