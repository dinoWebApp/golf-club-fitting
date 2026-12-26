# Phase 3 구현 보고 — 세트 클럽별 스펙 탭 UX + 토크·CPM 클럽별 제시

## 변경 파일

1. `app/services/fitting/generate_service.rb` — system_message L148-151만 수정
   - 세트 개별 스펙 키 규칙에 토크·CPM·킥 포인트 추가(예: `"토크(5I)": "3.4"`, `"CPM(5I)": "258(측정 조건에 따른 추정치)"`, `"킥 포인트(5I)": "High Tip"`)
   - CPM "생략 가능" 완화 표현 제거 → "각 클럽(샤프트+길이 조합)마다 반드시 제시(길이가 짧아질수록 주파수 상승) + 추정치 표기" 필수화
   - 샤프트 무게·토크·킥 포인트는 공개 스펙 기준 + 확인 불가 시 생략 허용(기존 유지)
   - `user_message`·나머지 로직 미수정
2. `app/helpers/fittings_helper.rb` — `grouped_specs(specs)` 신규. 접미 `(식별자)` 파싱 → `{ common:, clubs: }`, 라벨 접미 제거, 삽입 순서 보존
3. `app/views/fittings/_club_fitting.html.erb` — clubs 그룹 ≥2면 탭 UI(Stimulus `spec-tabs`), common은 "세트 공통" 라벨로 탭 아래 고정 표시. ≤1이면 기존 단일 표(하위 호환)
4. `app/views/fittings/_spec_table.html.erb` 신규 — key-value 2열 표 부분 템플릿(단일/탭 패널 공용)
5. `app/javascript/controllers/spec_tabs_controller.js` 신규 — 탭 클릭 → 패널 hidden 전환, aria-selected/aria-controls/aria-labelledby 접근성, 딥그린/골드/스톤 톤. 서버 통신·상태 저장 없음
   - `index.js`는 `eagerLoadControllersFrom` 자동 등록 방식이라 수동 등록 불필요

## uibowl 조회 결과 (UI-001)

`search_components(component_type="탭")` 3건 — [닥터다이어리](https://uibowl.io/name/%EB%8B%A5%ED%84%B0%EB%8B%A4%EC%9D%B4%EC%96%B4%EB%A6%AC?patterns=%EC%9D%B8%EC%A6%9D%ED%95%98%EA%B8%B0&imgId=cmr7e8ty6000tl1045z5br0sk) — pill형 세그먼트 탭(활성 탭 강조), [더벤티](https://uibowl.io/name/%EB%8D%94%EB%B2%A4%ED%8B%B0?patterns=%EA%B3%B5%EC%A7%80%EC%82%AC%ED%95%AD&imgId=cmvg2k8mz001xjh06ktcyn61v) — 언더라인 탭, [워크온](https://uibowl.io/name/%EC%9B%8C%ED%81%AC%EC%98%A8?patterns=%EA%B2%80%EC%83%89&imgId=cmudxb9u6001uld04jqpigfgg) — 하단 네비 연계 탭. → 모바일 우선에 맞는 **pill형 + 가로 스크롤** 채택(활성 탭 딥그린 배경+골드 텍스트로 브랜드 톤 유지)

## grouped_specs 설계

- 정규식 `\A(.+)\(([^()]+)\)\z` — 값에 괄호가 들어가는 `"CPM(5I)": "258(측정 조건...)"`도 키 파싱은 안전(값은 파싱 대상 아님)
- 접미 없는 키 → common. 운영 유사 데이터(`길이(5I)`·`스윙 웨이트(50°)`) 러너 검증 통과

## 결정 사항

- `_spec_table.html.erb` 분리: 단일 표/탭 패널/공통 표 3곳에서 동일 마크업 재사용
- 탭 상태는 URL·서버 저장 없음(브리핑 명시) — Turbo 갱신 시 기본 탭으로 리셋 허용

## 검증

- 자체 러너(일회성, 삭제 완료): 세트형 혼합 키 분류·접미 제거·단일/기존 데이터 하위 호환 — OK (DB 미기록, 잔여 행 없음)
- `bundle exec rubocop`: no offenses (-a로 2건 자동 수정 후 0)
- `bin/rails test`: 84 runs, 506 assertions, 0 failures, 0 errors (회귀 없음)
- `bin/rails tailwindcss:build`: Done (54ms)
- AI 실호출 없음
