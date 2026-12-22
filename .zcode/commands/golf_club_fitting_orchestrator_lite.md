---
description: "golf-club-fitting 개발 하네스 실행 — 절약 모드"
model: "account:zai-individual-coding-plan/GLM-5.3-Flash"
skills: "golf-club-fitting-orchestrator"
---

절약 모드로 작업한다. `golf-club-fitting-orchestrator` 스킬의 전체 규칙(Fast/Standard/Full 규모 판별, 승인 게이트, 위임 브리핑, 서킷 브레이커)을 따른다.

사용자 승인(`AskUserQuestion`) 전 Developer/Reviewer/Tester를 호출하지 않고 코드를 수정하지 않는다.

호출 프로필: golf-club-fitting-developer-lite, golf-club-fitting-reviewer-lite, golf-club-fitting-tester-lite.

작업 요청: $ARGUMENTS
