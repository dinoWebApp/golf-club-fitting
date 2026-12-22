# Phase 3a 구현 보고 — AI 도메인 (ZAI 클라이언트 + 피팅 생성 서비스)

날짜: 2026-12-22 / 파이프라인: Full(절약) / 승인 완료 상태로 3단계(3a) 수행

## 변경 파일

| 파일 | 변경 |
|---|---|
| `lib/zai/client.rb` | 신규 — Zai::Client (Net::HTTP, 상수 4종, 키 credentials 전용) |
| `app/services/fitting/generate_service.rb` | 신규 — Fittings::GenerateService (PRD §4.2 2단계) |
| `config/initializers/zeitwerk_inflector.rb` | 신규 — Zeitwerk 인플렉터 (fitting → Fittings 매핑) |

## 설계 결정

1. **예외 인터페이스**: Client는 네트워크/타임아웃을 `ConnectionError`(ERR-AI-003 매핑), HTTP 4xx/5xx를 `ApiError`(status 포함, ERR-AI-004 매핑)로 통일해 던진다. 성공 시 파싱된 바디 해시 반환. Service는 모든 예외를 포착해 세션 status/error_message로 전달하므로 컨트롤러는 `session.reload` 후 status만 판단하면 된다(PRD §4.2). Service.call 반환값: `:success` / `:failure` 신호만.
2. **ai_model 실패 시 기록**: AI-006 재현성 관점에서 실패 시에도 기록한다. 단, 키 미설정(ERR-AI-001)은 호출 전 종료이므로 기록하지 않음.
3. **thinking 파라미터**: `THINKING_PARAM = { "type" => "enabled", "value" => "low" }` 상수화 + "왜" 주석(PRD §6 L136: 구현 시점 공식 문서 파라미터 반영 요구).
4. **RecordInvalid 방어**: AI 응답이 specs 등 모델 검증을 통과 못하면 파싱 실패(ERR-AI-002) 흐름으로 귀속시켜 예외가 컨트롤러로 새지 않게 함.
5. **인플렉터**: 디렉터리는 컨벤션대로 `app/services/fitting/`, 네임스페이스는 PRD 명세대로 `Fittings::` — Zeitwerk 커스텀 인플렉터로 매핑. `ActiveSupport inflect.irregular`는 camelize에 반영되지 않아 Zeitwerk Inflector 서브클래스로 구현.
6. **Ruby 4.0 주의**: `ClubFitting.CLUB_TYPES` 형태의 상수 메서드 호출 문법이 지원되지 않음 → `ClubFitting::CLUB_TYPES` 사용.

## stub 검증 결과 (AI 실호출 없음, Zai::Client 재정의, test DB, 러너 일회성 후 삭제)

| 케이스 | 결과 |
|---|---|
| ① 정상 6종 → completed + 6행 + position 순서 + club_model_name 매핑 | PASS |
| ② 파싱 실패 2회 → 1회 재시도 후 failed (ERR-AI-002 문구) | PASS |
| ③ 첫 실패 → 재시도 성공 → completed | PASS |
| ④ 5종 응답 → 완결성 실패 → failed | PASS |
| ⑤ 네트워크 예외 → ERR-AI-003 문구 | PASS |
| ⑥ 키 미설정 → ERR-AI-001 문구 | PASS |
| ⑦ 코드펜스 포함 응답 → 파싱 성공 | PASS |

## 검증 명령어

- `bundle exec rubocop`: 41 files inspected, no offenses
- `bin/rails test`: 43 runs, 241 assertions, 0 failures, 0 errors (기존 43건 회귀 없음)

## 미해결 사항

- 없음 (Phase 3b 컨트롤러·뷰는 별도 단계)
