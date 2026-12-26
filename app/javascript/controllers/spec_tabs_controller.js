import { Controller } from "@hotwired/stimulus"

// 세트 스펙 클럽별 탭 전환 — 뷰 내 상태 전환만(서버 통신·상태 저장 없음, UI-002)
export default class extends Controller {
  static targets = ["tab", "panel"]

  select(event) {
    const id = event.currentTarget.id

    this.tabTargets.forEach((tab) => {
      const active = tab.id === id
      tab.setAttribute("aria-selected", active ? "true" : "false")
      tab.classList.toggle("bg-emerald-900", active)
      tab.classList.toggle("text-amber-300", active)
      tab.classList.toggle("bg-stone-100", !active)
      tab.classList.toggle("text-stone-600", !active)
    })

    this.panelTargets.forEach((panel) => {
      panel.hidden = panel.getAttribute("aria-labelledby") !== id
    })
  }
}
