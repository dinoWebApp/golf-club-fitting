# 05_review.md — ball_speed_mps (INPUT-010) 구현 리뷰 (Phase 5, 절약 모드)

일자: 2026-12-26 / 검증자: golf-club-fitting-reviewer-lite (읽기 전용)
대상: git diff HEAD (마이그레이션·스키마·모델·서비스·컨트롤러·new 뷰) + 실측 검증

## 판정: CHANGES_REQUESTED (1건 WARNING — BLOCKER/CRITICAL 0건)

### WARNING-1 — 상세 화면 입력 요약 배지에 볼 스피드 누락 (FIT-004 재열람 완결성)
- `app/helpers/fittings_helper.rb:29-40` (`summary_items`) — 입력 요약 배지가 이름+기존 7개 입력으로 고정, `ball_speed_mps` 미포함. `app/views/fittings/show.html.erb:27`의 "입력값 요약 배지 8개" 주석도 갱신 필요(9개).
- 근거: (1) 전례 준수 — INPUT-009 golfer_name 추가 때 헬퍼·배지를 함께 갱신하고 flow test case18로 배지를 단정 검증했음. (2) 시스템 프롬프트가 이번 변경으로 reason에 볼 스피드 인용을 **의무화**(generate_service.rb:153-154) — 상세 화면은 그 인용을 대조하는 유일한 입력 요약인데 값이 빠짐. (3) PRD §4.1/§5 "입력값 요약"이 전체 입력값을 대표해야 함.
- 수정안: 헤드스피드 배지 뒤에 `"볼스피드 #{session.ball_speed_mps}m/s"` 추가 + 주석 8개→9개. Phase 7(테스트 갱신)에 자연 흡수 가능. index 목록(`index.html.erb:37-39`)은 애초 일부 필드 요약이므로 변경 불필요.

## 실측 검증 결과 (전부 통과)
1. **INPUT-010 정확성**: 러너 실측 — 29.9✗ / 30.0✓ / 99.9✓ / 100.0✓ / 100.1✗ / nil·blank✗(presence) / "abc"✗(캐스팅→0.0, 범위 위반으로 거부). 스텝 검증기는 `driver_head_speed_mph_step_of_tenth`와 동일 BigDecimal 패턴. decimal(4,1) 캐스팅이 70.05→70.1 반올림으로 스텝 위반을 흡수하는 동작도 기존 헤드스피드와 동일(95.05→95.1 실측) — 방식 일관성 유지.
2. **nullable 컬럼**: 마이그레이션(20261226000001)·schema.rb 버전·컬럼 정의 일치. 기존 행(dev DB id=14, 17) 로드·club_fittings 6행 유지 확인. 재저장 경로 없음(edit/재시도 액션 부재, 서비스 update!는 신규 검증 통과 세션만) — golfer_name 선례와 동일 설계.
3. **AI 프롬프트**: user_message에 `- 볼 스피드: #{@session.ball_speed_mps} m/s` 추가, reason 인용 대상에 볼 스피드 + 거리·샤프트 무게·로프트 핵심 지표 명시. JSON 스키마·FIT-001 6종 완결성 검증 무변경 확인.
4. **폼**: 신규 필드가 헤드스피드 필드와 동일 패턴(min 30 / max 100 / step 0.1 / required / placeholder / 힌트 / field_class / inline_error), 인트로 "8가지"→"9가지" 갱신.
5. **예상 실패 분류**: `bin/rails test` = 77 runs, 12 failures + 36 errors, 0 skips. 48건 **전부** 단일 원인(test 데이터 `valid_params`/`valid_attributes`에 ball_speed_mps 누락 → presence 위반): 모델 실패 11 + flow case13 실패 1 = 12 failures / errors 36 = GenerateService 16 + Job 4 + Flow 5(case14의 `NoMethodError 'status' for nil` 포함 — 생성 422의 연쇄) + ClubFitting 9 + FittingSession 2. 이질적(진짜 소스 버그) 실패 없음.
   - 참고(정보성): 구현 보고서(03_implementation.md)의 세부 집계는 Service 15→16, ClubFitting 9건 누락 등 소소한 오차가 있으나 "48건 전부 공통 원인" 결론은 동일하게 성립.
6. **범위·회귀**: test 파일·seeds·jobs·인증 무변경(git 확인), rubocop 48 files no offenses, AGENTS.md(INPUT-001~010)·PRD(§3.1/§4.1/§5/§7.2 INPUT-010) 구현 전 반영 확인.

## 결론
스키마·검증·서비스·폼 로직은 모두 정합. WARNING-1(상세 요약 배지)만 Phase 7에서 보완하면 된다 — 신규 구현의 로직 오류 아님.
