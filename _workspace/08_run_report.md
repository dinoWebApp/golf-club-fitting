# 08_run_report.md — AUTH 도메인 실행 검증 (Full 파이프라인 Phase 8)

작성: 2026-12-22 / 검증 주체: 오케스트레이터

## 부팅 및 헬스체크 결과

| 항목 | 결과 |
|---|---|
| `bin/rails server` 부팅 | 성공 — Puma 8.2.0 / Ruby 4.0.10 / development, `127.0.0.1:3000` 리스닝 |
| `GET /up` | **200** (Rails health check) |
| `GET /` (비인증) | **302 → /login** (AUTH-001 전면 차단) |
| `GET /login` | **200** — 로그인 카드 렌더 확인(키워드 3건) |
| WARN/ERROR/FATAL 로그 | **0건** (부팅~요청 처리 전 구간) |
| 서버 정리 | 완료(백그라운드 태스크 stop) |

## 로그 분류

- 경고·오류 없음. 요청 로그에 credentials/비밀번호 평문 없음(AUTH-003 — 테스트 로그 `[FILTERED]`는 07 보고서 확인済).

## 환경 관찰 (앱 결함 아님 — 분류 기록)

- `bin/dev`(foreman 러너)는 **비-TTY 백그라운드 실행 시** `css.1`(tailwindcss watch v4.3.5)이 즉시 종료(code 0) → 러너가 전체 SIGTERM으로 부팅이 유지되지 않음. 사용자 터미널(TTY)에서의 `bin/dev` 사용에는 영향 없음. `bin/rails tailwindcss:build`는 정상(Phase 3에서 산출물 확인).
- Phase 8 검증은 웹 서버 단독 부팅으로 수행 — 헬스체크 목적 충족.

## 미해결 (운영 준비 시 사용자 조치)

- **credentials `admin.email` / `admin.password` 미설정** → `bin/rails db:seed`는 설계된 조기 실패(안내 메시지만 출력, 값 노출 없음). 실제 로그인 사용 전 사용자가 `bin/rails credentials:edit`로 직접 설정 필요.
- 배포 단계 참고(재리뷰 범위 외 참고 사항): `production.rb`의 `assume_ssl`/`force_ssl` 주석 상태 — 배포 시 세션 쿠키 Secure 플래그 확인.
