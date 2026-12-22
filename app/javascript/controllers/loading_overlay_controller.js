import { Controller } from "@hotwired/stimulus"

// 폼 제출 즉시 전체 화면 로딩 오버레이를 띄운다 — AI 생성이 최대 60초 걸릴 수 있어
// 이탈을 막고 상태를 명확히 하기 위함(PRD §4.2, UI-002)
export default class extends Controller {
  static targets = ["overlay"]

  show() {
    // 브라우저 기본 검증이 막은 제출은 submit 이벤트가 발생하지 않으므로 도달 시 실제 전송이다
    this.overlayTarget.classList.remove("hidden")
    this.overlayTarget.classList.add("flex")
    document.body.classList.add("overflow-hidden")
  }

  // 컨트롤러 분리 시 body 스크롤 락을 반드시 해제 — 잔존 시 화면 스크롤이 영구 막힌다
  disconnect() {
    document.body.classList.remove("overflow-hidden")
  }
}
