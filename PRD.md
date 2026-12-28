# Golf Club Fitting — 제품 요구사항 명세 (PRD)

**버전**: 1.0.0 (2026-12-22 초판 — requirement.md 기반 생성)
**비고**: 본 문서는 `requirement.md`(폐기 예정, 일회성 원료)를 정식 명세로 확장한 것이다.

---

## 1. 개요

골프 클럽 전 종목(드라이버·우드·유틸리티·아이언·웨지·퍼터)을 AI가 피팅해주는 **단일 사용자(관리자 1인) 전용 웹 애플리케이션**.

- 사용자가 신체 조건(키·몸무게·나이)과 골프 이력(구력·G핸디·구질·드라이버 헤드 스피드)을 입력한다.
- AI(ZAI `glm-5.3-flash`, thinking low)가 클럽별 **특정 브랜드·모델·스펙**과 **그 스펙을 피팅한 상세한 이유**를 산출한다.
- 결과는 저장되어 언제든 재열람 가능하다.
- 다른 사람이 사용하지 않으므로 인증은 **관리자 계정 1개 로그인**만 존재한다.
- UI는 uibowl MCP로 세련된 화면 패턴을 참조해 퍼블리싱한다.

**서브에이전트 주의**: 이 PRD를 전문으로 읽지 않는다. 오케스트레이터 브리핑이 지정한 절·행 범위만 부분 읽기한다.

---

## 2. 시스템 아키텍처

Rails 8.1 모놀리스 (루트 `ARCHITECTURE_CONVENTION.md` v1.2.1 준수).

```
Browser (ERB + Tailwind + Turbo + Stimulus)
   │
Router (config/routes.rb)
   │
Controllers (얇은 액션 — SessionsController, FittingsController)
   │
Service 계층 (Fittings::GenerateService — AI 호출·파싱·저장 오케스트레이션)
   │                     │
Model 계층          External: ZAI Chat Completions API
(User, FittingSession, ClubFitting)
```

- **DB**: SQLite (개발/운영 동일, `storage/*.sqlite3`)
- **인증**: Rails 세션 쿠키 기반, `has_secure_password`(bcrypt)
- **AI 클라이언트**: `lib/zai/client.rb` (순수 HTTP — Net::HTTP/Faraday 수준 유지, 신규 무거운 의존성 금지)
- **배포**: Kamal + Docker (본 PRD 범위는 앱 구현, 배포 인프라는 기존 골격 유지)

### 2.1 계정/권한 모델

- `User` 1행 = 관리자. 회원가입 화면은 **존재하지 않는다**.
- 관리자 계정은 `db/seeds.rb`가 Rails credentials의 `admin.email` / `admin.password`를 읽어 생성(upsert)한다.
- 모든 컨트롤러(로그인 제외)는 `before_action :require_login`으로 보호한다.

### 2.2 데이터 격리 원칙

단일 사용자이므로 테넌트 격리는 없다. 단, **인증되지 않은 모든 접근은 차단**한다(AUTH-001).

---

## 3. 데이터 모델

### 3.1 테이블 목록

| 테이블 | 컬럼 | 비고 |
|---|---|---|
| `users` | `email:string`(unique), `password_digest:string` | 관리자 1행 보장(AUTH-002). `has_secure_password` |
| `fitting_sessions` | `golfer_name:string`, `gender:string`, `height_cm:integer`, `weight_kg:integer`, `age:integer`, `golf_experience_years:decimal(4,1)`, `handicap:decimal(4,1)`, `ball_flight:string`, `driver_head_speed_mph:decimal(4,1)`, `ball_speed_mps:decimal(4,1)`, `status:string`, `ai_model:string`, `error_message:text(null)` | status: pending/completed/failed. `golfer_name`: 피팅 대상자 이름(2026-12-22 사용자 요구 신설 — 목록·상세 식별용, AI 프롬프트 미포함). `ball_speed_mps`: 볼 스피드(m/s) — 2026-12-26 사용자 요구 신설, 피팅 도출 입력값(INPUT-010). `gender`: 성별(남성/여자) — 2026-12-28 사용자 요구 신설, 피팅 도출 입력값(INPUT-011 — 여성용 샤프트·경량 선택 판단에 사용, AI 프롬프트 포함) |
| `club_fittings` | `fitting_session:references`, `club_type:string`, `brand:string`, `club_model_name:string`, `specs:json`, `reason:text`, `position:integer` | 세션 1건당 정확히 6행(FIT-001). position 1~6 표시 순서. `club_model_name`은 Rails `ActiveModel#model_name` 예약 충돌로 `model_name`에서 변경(2026-12-22) — AI 응답 JSON의 `model_name`(§6)을 서비스가 매핑 |

### 3.2 관계

- `User` — 단독 (연관 없음)
- `FittingSession has_many :club_fittings, dependent: :destroy`
- `ClubFitting belongs_to :fitting_session`

### 3.3 검증 (INPUT 규칙과 동기화)

`FittingSession` 모델에서 3장의 INPUT-001~008 범위 검증을 수행한다. `club_fittings`는 저장 시점에 세션당 6행 완결성을 서비스 계층이 보장한다(FIT-001).

---

## 4. 기능 명세 (엔드포인트별)

### 4.1 인증 (AUTH 도메인)

| Method | Path | 설명 |
|---|---|---|
| GET | `/login` | 로그인 폼. 이미 로그인 시 `/`로 리다이렉트 |
| POST | `/login` | 이메일+비밀번호 검증 → 세션 생성 → `/` 리다이렉트. 실패 시 ERR-AUTH-001 메시지와 폼 재렌더 |
| DELETE | `/logout` | 세션 파기 → `/login` 리다이렉트 |

### 4.2 피팅 (FITTING 도메인)

| Method | Path | 설명 |
|---|---|---|
| GET | `/` (root) | 대시보드: 피팅 세션 목록(최신순) + "새 피팅" 진입 버튼 |
| GET | `/fittings/new` | 입력 폼 — 이름·성별·볼 스피드 포함 10개 필드(3장 INPUT-001~011) |
| POST | `/fittings` | 세션 생성(pending) → **`FittingGenerationJob`으로 백그라운드 실행 예약(2026-12-22, Cloudflare 524 근본 해소)** → 즉시 `/fittings/:id` 리다이렉트(pending 표시). 생성은 Solid Queue가 처리하고 상세 화면이 폴링으로 완료를 반영 |
| GET | `/fittings/:id` | 상세: 입력값 요약 + 6종 클럽 피팅 카드. failed 상태면 error_message 표시 + 재시도 안내 |
| DELETE | `/fittings/:id` | 세션 삭제(관련 결과 함께) → `/` 리다이렉트 |

**처리 흐름 (POST /fittings — 비동기, 2026-12-22 재설계)**

1. Strong Parameters 검증 + 모델 검증 통과 시 `status: pending` 저장.
2. `FittingGenerationJob.perform_later(session)`으로 백그라운드 실행을 예약하고 **즉시** `/fittings/:id`로 리다이렉트한다 — 요청은 1초 내 끝나므로 Cloudflare 524가 발생하지 않는다.
3. 백그라운드 잡이 `Fittings::GenerateService.call(session)`을 실행한다:
   - 프롬프트 스펙으로 사용자 입력을 담아 ZAI 호출(6장 AI 도메인).
   - JSON 응답 파싱 → 클럽 6종 각각 `brand`, `model_name`, `specs`(해시), `reason` 추출.
   - 파싱 실패 시 1회 재요청(AI-003), 그래도 실패하면 `status: failed` + `error_message`.
   - 성공 시 `club_fittings` 6행 트랜잭션 저장 + `status: completed`.
4. 상세 화면(`status: pending`)은 **Turbo 주기 갱신(3초, morphing)**으로 완료·실패를 자동 반영하고, 세션 목록의 상태 배지도 생성 중임을 함께 표시한다(UI-002 — Cloudflare 프록시 타임아웃이 있으므로 HTTP 요청 안에서 AI를 기다리지 않는다).

---

## 5. UI / 화면 명세

| 화면 | 구성 요건 |
|---|---|
| 로그인 | 중앙 정렬 카드 1개(이메일·비밀번호·로그인 버튼). 에러 메시지 인라인 표시 |
| 피팅 입력 (`/fittings/new`) | 단일 페이지 폼 — 피팅 대상자 이름(최상단)·성별 / 신체 정보(키·몸무게·나이) / 골프 정보(구력·G핸디·구질·헤드스피드·볼 스피드) 섹션 구분. 각 필드에 단위·범위 힌트. 구질은 셀렉트. 제출 시 전체 화면 로딩 오버레이(AI-003 대기) |
| 결과 상세 (`/fittings/:id`) | 상단 입력값 요약 배지(이름·성별 포함), 6개 클럽 섹션(드라이버→우드→유틸리티→아이언→웨지→퍼터 순, FIT-003). 각 카드: 클럽 타입 배지 / 브랜드·모델명 / 주요 스펙 표(로프트·샤프트·플렉스·길이 등) / **피팅 근거**(입력값 인용 서술, FIT-002). pending 동안 "생성 중" 화면 + Turbo 3초 주기 갱신(morphing)으로 완료 시 자동 전환. **세트 구성 항목(아이언 4~P, 웨지 3종 등)은 클럽별 탭 UI로 전환** — 각 탭에 그 클럽의 스펙을 표시하고 세트 공통 스펙(샤프트·플렉스·그립)은 탭 아래 고정 표시(2026-12-26 가독성 개선, UI-002) |
| 세션 목록 (`/`) | 최신순 카드/테이블 — 대상자 이름·생성일시·입력 요약·상태 배지(completed/failed). 행 클릭 시 상세. 삭제 버튼(확인 대화상자) |

- **UI-001**: 화면 구현 전 `uibowl` MCP로 유사 서비스(스포츠/피팅/폼·결제 완료형 화면)의 검증된 UI 패턴을 조회·참조한다. 세련된 톤(골프 프리미엄 브랜드 무드 — 딥그린/화이트/골드 포인트 계열) 유지.
- **UI-002**: Tailwind 유틸리티 기반 스타일링, Turbo Frame/Stream으로 목록·상태 갱신, Stimulus로 로딩 오버레이·폼 힌트 제어.
- **UI-003**: 모바일 우선 반응형(1인 사용자가 폰에서도 사용).

---

## 6. 외부 연동 명세 — ZAI API

| 항목 | 값 |
|---|---|
| 엔드포인트 | ZAI Chat Completions API (기본 `https://api.z.ai/api/paas/v4/chat/completions`, credentials로 변경 가능) |
| 모델 | `glm-5.3-flash` 고정 (AI-001) |
| 추론 설정 | thinking **low** (AI-001) — ZAI 공식 형식: `thinking: {type: "enabled"}` + 최상위 `reasoning_effort: "low"`. glm-5.3-flash는 thinking 비활성 불가, effort 미지정 시 기본값 max(심층)로 동작 |
| 인증 | Bearer 토큰 — Rails credentials `zai.api_key` 에서만 읽음 (AI-002) |
| 타임아웃 | 120초 (AI-004) — 2026-12-22 실측: FIT-002 상세 생성이 60초 초과(60.0초 ReadTimeout), 120초에서 성공 → 60→120 변경 |
| 응답 형식 | JSON 객체 강제 프롬프트 + 파싱 (AI-005) |

**credentials 키 구조** (`config/credentials.yml.enc` — 평문 커밋 금지):

```yaml
zai:
  api_key: "<실제 키>"          # 필수
  base_url: "<선택, 기본값 상수화>"
admin:
  email: "<관리자 이메일>"      # seeds용
  password: "<관리자 비밀번호>"  # seeds용
```

**AI 응답 JSON 스키마** (프롬프트가 이 형식을 강제한다):

```json
{
  "clubs": [
    {
      "club_type": "driver | fairway_wood | utility | iron | wedge | putter",
      "brand": "브랜드명",
      "model_name": "모델명",
      "specs": { "로프트": "...", "샤프트": "...", "플렉스": "...", "스윙 웨이트": "D2", "...": "..." },
      "reason": "입력값(키/몸무게/나이/구력/G핸디/구질/헤드스피드)을 인용한 피팅 근거 서술"
    }
  ]
}
```

---

## 7. 비즈니스 규칙 백과사전 (Rule ID)

### 7.1 AUTH — 인증

- **AUTH-001**: 로그인 없이는 어떤 화면·데이터에도 접근할 수 없다. 비인증 요청은 전부 `/login`으로 리다이렉트한다.
- **AUTH-002**: 관리자 계정은 시스템 전체에서 정확히 1개다. `seeds`가 upsert로 이를 보장하고, 회원가입 경로는 존재하지 않는다.
- **AUTH-003**: 비밀번호는 bcrypt 해시로만 저장한다. 평문 비밀번호·API 키는 credentials 외의 파일(소스·PRD·로그·`_workspace/`)에 기록을 금지한다.
- **AUTH-004**: 로그아웃 시 세션을 완전히 파기(reset)한다.

### 7.2 INPUT — 입력 검증

- **INPUT-001**: 7개 입력(키·몸무게·나이·구력·G핸디·구질·헤드스피드)은 모두 필수다. 하나라도 누락되면 저장하지 않고 필드 단위 에러로 되돌린다.
- **INPUT-002**: 키 `130~220 cm` 정수.
- **INPUT-003**: 몸무게 `30~180 kg` 정수.
- **INPUT-004**: 나이 `10~100` 정수.
- **INPUT-005**: 구력 `0~50년` (0.5년 단위 허용).
- **INPUT-006**: G핸디 `-5.0~40.0`.
- **INPUT-007**: 구질 — enum 한정(9장): 슬라이스/훅/페이드/드로우/스트레이트.
- **INPUT-008**: 드라이버 헤드 스피드 `50~150 mph` (0.1 단위 허용).
- **INPUT-009**: 피팅 대상자 이름 필수, `1~20자`, 앞뒤 공백 제거. 목록·상세 식별용이며 **AI 프롬프트에는 포함하지 않는다**(개인정보 최소화).
- **INPUT-010**: 볼 스피드 필수, `30.0~100.0 m/s`(0.1 단위 허용) — 2026-12-26 사용자 요구 신설. 런치 모니터 기준 볼 스피드이며 **AI 피팅 도출에 사용된다**(거리·샤프트 무게·로프트 산정의 핵심 지표 — reason 서술에 인용).
- **INPUT-011**: 성별 필수, enum 한정(`male: "남성"`, `female: "여자"` — ball_flight와 동일 상수+inclusion 패턴, 키 저장) — 2026-12-28 사용자 요구 신설. **AI 피팅 도출에 사용된다**(여성용 샤프트·경량 선택 등 판단 — reason 서술에 인용). 목록·상세 식별 보조 표시.

### 7.3 FIT — 피팅 결과

- **FIT-001**: 1회 피팅은 6종 클럽(드라이버·우드·유틸리티·아이언·웨지·퍼터) **모두**를 포함해야 한다. 하나라도 빠지면 그 세션은 실패로 처리한다(AI-005 재시도 경유).
- **FIT-002**: 각 클럽 결과는 **특정 브랜드·특정 모델·최대한 상세한 스펙**(로프트/샤프트/플렉스/길이/그립/**스윙 웨이트·CPM·샤프트 무게·킥 포인트·토크** 등 클럽 특성에 맞는 항목 — 스윙 웨이트는 2026-12-23, CPM·샤프트 무게·킥 포인트·토크는 2026-12-26 사용자 요구로 specs 항목에 명시; **2026-12-24 보강**: 한 항목이 여러 로프트를 커버하면(웨지 세트 등) 스윙 웨이트는 범위 표기(D4~D5) 대신 **로프트별 개별 키로 제시** — 예: `스윙 웨이트(50°): D4`, `스윙 웨이트(58°): D6`. **같은 원칙이 세트 구성 전반에 적용**(2026-12-24 확장, **2026-12-26 보강**): **아이언 세트 구성은 4I·5I·6I·7I·8I·9I·PW 7개**(2026-12-27 사용자 요구 — 4번 아이언 포함), 웨지는 50°/54°/58° 3종. 여러 개별 클럽을 커버하는 항목은 길이·스윙 웨이트·라이·**토크·CPM·킥 포인트** 등 클럽별로 달라지는 스펙을 모두 개별 키로 제시 — 예: `길이(4I): 39.0"`, `길이(5I): 38.5"`, `스윙 웨이트(PW): D2.5`, `토크(5I): 3.4`, `CPM(4I): 245`. **CPM은 각 클럽(샤프트+길이 조합)마다 필수**(누락 금지 — 길이에 따라 주파수가 달라지므로), 토크도 **생략 금지 — 각 클럽별로 반드시 제시**(2026-12-26 사용자 요구): 공개 스펙 기준, 필요 시 CPM과 동일하게 추정치임을 표기(스틸 아이언 샤프트는 제조사 공개 여부가 갈리므로 통상 1.5~2.5° 범위의 추정치 허용). **킥 포인트도 2026-12-26 사용자 요구로 필수** — 생략 금지, 클럽별로 제시하되 세트가 동일 샤프트 모델이면 모든 클럽에 동일 값(샤프트 설계 속성이므로). 공개 스펙 미확인 추측 채움만 금지 세트 공통 스펙(샤프트·플렉스·그립)은 단일 키 유지)을 제시하고, **그 스펙을 피팅한 상세한 이유**를 함께 서술한다. 표기 규칙(2026-12-24 사용자 요구): **브랜드·모델명·스펙 값은 영문 원문 그대로**(번역·음역 금지 — 예: TaylorMade, Fujikura Ventus Velocore 6R, Stiff, D2) 표기하고, 스펙 항목명(specs 키)과 피팅 근거 서술은 한국어로 한다. 스펙 키에는 단위 괄호를 포함하지 않는다(2026-12-26 보강 — 단위 괄호가 클럽 식별자로 오인되어 가짜 탭이 생기는 운영 실측 버그): 단위는 **값**에 표기 — 예: `샤프트 무게: 68g`(키 `샤프트 무게(g)` 금지).
- **FIT-003**: 결과 표시 순서는 드라이버 → 우드 → 유틸리티 → 아이언 → 웨지 → 퍼터 고정(`position` 1~6).
- **FIT-004**: 피팅 결과와 입력값은 세션 단위로 영속 저장되며 재열람 가능하다.
- **FIT-005**: 샤프트 추천은 **애프터마켓 피팅샤프트로 한정**한다(2026-12-24 사용자 요구) — 순정·스톡 샤프트(OEM 번들 샤프트)는 제외하며, 샤프트 선택 근거(플렉스·중량·킥포인트 vs 입력값)를 근거 서술에 함께 제시한다. AI 응답 형식 검증으로는 강제하지 않고 프롬프트 수준에서 유도한다(스윙 웨이트와 동일 근거 — 텍스트 판별 한계).

### 7.4 AI — 모델 연동

- **AI-001**: 프로덕트 런타임 모델은 `glm-5.3-flash` + thinking **low** 고정이다. 다른 모델·수준으로 변경 금지(하네스 모델 정책과 무관 — 혼동 금지).
- **AI-002**: API 키는 Rails credentials(`zai.api_key`)에서만 읽는다. 소스·문서·로그에 평문 기록 금지. 키 미설정 시 명확한 안내로 실패 처리(ERR-AI-001).
- **AI-003**: 응답 파싱 실패 시 동일 요청을 **1회만** 재시도하고, 재실패 시 세션을 `failed`로 종료한다.
- **AI-004**: 네트워크·타임아웃 오류는 `failed` + `error_message`로 기록하고 사용자에게 재시도를 안내한다. 예외를 화면에 날로 노출하지 않는다.
- **AI-005**: 프롬프트는 JSON 스키마(6장)를 강제하고, 응답에서 `clubs` 6종 완결성을 검증한다(FIT-001).
- **AI-006**: `ai_model` 컬럼에 실행 당시 모델명을 기록해 재현성을 확보한다.

### 7.5 UI — 화면

- **UI-001**: 신규 화면·컴포넌트 작업 시 uibowl MCP로 실제 출시 화면 패턴을 참조한 뒤 구현한다.
- **UI-002**: 폼 제출·AI 대기·결과 표시는 Turbo/Stimulus 기반의 부드러운 상태 전환을 사용한다.
- **UI-003**: 모바일 우선 반응형을 유지한다.

---

## 8. 에러 코드 전체 목록

| 코드 | 상황 | 사용자 표시 | 처리 |
|---|---|---|---|
| ERR-AUTH-001 | 로그인 자격증명 불일치 | "이메일 또는 비밀번호가 올바르지 않습니다" | 폼 재렌더 |
| ERR-INPUT-001 | 필수 누락·범위 위반 | 필드별 검증 메시지 | 422, 폼 재렌더 |
| ERR-AI-001 | API 키 미설정 | "AI 설정이 없습니다. credentials를 확인하세요" | failed 기록 |
| ERR-AI-002 | 응답 파싱 실패(재시도 후) | "피팅 생성에 실패했습니다. 다시 시도해 주세요" | failed + error_message |
| ERR-AI-003 | 타임아웃/네트워크 오류 | "AI 서버에 연결할 수 없습니다. 다시 시도해 주세요" | failed + error_message |
| ERR-AI-004 | API 4xx/5xx 응답 | "피팅 생성에 실패했습니다" (서버 로그에 상태코드) | failed + error_message |

---

## 9. Enum / 상수 정의

```ruby
# FittingSession
BALL_FLIGHTS = { slice: "슬라이스", hook: "훅", fade: "페이드", draw: "드로우", straight: "스트레이트" }
STATUSES     = { pending: "대기", completed: "완료", failed: "실패" }

# ClubFitting
CLUB_TYPES = { driver: "드라이버", fairway_wood: "우드", utility: "유틸리티",
               iron: "아이언", wedge: "웨지", putter: "퍼터" }

# ZAI 상수 (lib/zai/)
MODEL          = "glm-5.3-flash"
THINKING_LEVEL = "low"
DEFAULT_BASE_URL = "https://api.z.ai/api/paas/v4/chat/completions"
TIMEOUT        = 120
```

---

## 10. 구현 순서 (Rails 계층 — ARCHITECTURE_CONVENTION §9 백엔드 매핑)

1. `bcrypt` Gemfile 추가 → `User` 모델 + 마이그레이션
2. `FittingSession`, `ClubFitting` 모델 + 마이그레이션 + 검증
3. `db/seeds.rb` (관리자 upsert, credentials 기반)
4. `lib/zai/client.rb` (HTTP 클라이언트, credentials 키, 상수)
5. `Fittings::GenerateService` (프롬프트·호출·파싱·트랜잭션 저장)
6. `SessionsController` + `require_login` concern
7. `FittingsController` (7개 액션 중 5개 — 4.2표)
8. 라우팅 (`root`, `resources :fittings`, 세션)
9. ERB 뷰 + Tailwind + Turbo/Stimulus (UI-001: uibowl 참조)
10. 테스트 (Model/Service 단위 + 요청 통합)

## 11. 검증 명령어 (Phase 4/8 표준)

```bash
bin/rails db:prepare && bin/rails db:seed      # 개발 DB 준비
bundle exec rubocop                             # 린트 (omakase)
bin/rails test                                  # 전체 테스트 (로그는 통과/실패 건수 위주로 절단 보고)
bin/rails runner "puts Rails.application.credentials.dig(:zai, :api_key).present?"  # 키 존재 여부(true/false만 출력 — 값 노출 금지)
```
