# 02_prd_update.md — AI 생성 비동기 전환 문서 현행화 (구현 전 반영)

작성: 2026-12-22 / 검증 주체: 오케스트레이터 / 모드: 절약(lite)

## 배경
- 운영에서 동기 실행(37~170초)이 Cloudflare 프록시 타임아웃(~100초)에 걸려 **524 Gateway Timeout** 발생 실측.
- Cloudflare가 끊어도 서버 쪽 생성은 계속됨 — 운영 세션 id=1("test")은 completed로 저장 확인(데이터 무손실).

## PRD.md 변경 (구현 전 반영 완료)
- §4.1 L94: POST /fittings — 동기 실행 → **FittingGenerationJob 백그라운드 예약 + 즉시 리다이렉트**
- §4.2 처리 흐름(L97-108): 비동기 4단계로 재작성(예약→즉시 응답→백그라운드 GenerateService→Turbo 3초 폴링 반영)
- §5 결과 상세(L118): pending 시 "생성 중" 화면 + Turbo 주기 갱신 명시

## AGENTS.md 변경
- 아키텍처 요약에 app/jobs 추가(구현 후), Rule 변경 없음(AI-003·ERR-AI 계열 그대로 — 잡 내 동일 처리)

## 구현 결정 (PRD 미명시 — 구현 기록)
- 잡: `app/jobs/fitting_generation_job.rb` (Active Job 기본 어댑터 = Solid Queue, perform(session_id))
- 폴링: Turbo 8 내장 주기 갱신(`<meta name="turbo-refresh-interval" content="3">` + morphing) — pending 상세에만 주입, 완료 화면엔 없음
- 서비스(Fittings::GenerateService)는 변경 없이 잡에서 재사용 — 524 근본 원인은 "요청 안에서 기다림"이므로
