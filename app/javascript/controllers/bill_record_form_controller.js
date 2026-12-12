import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["panel", "toggleButton"]
  static values = { closedLabel: { type: String, default: "Edit" } }

  restoreStatusFocus(event) {
    if (document.activeElement === document.body) {
      event.detail.formSubmission.submitter?.focus({ preventScroll: true })
    }
  }

  toggle() {
    const hidden = this.panelTarget.classList.toggle("is-hidden")
    this.toggleButtonTarget.textContent = hidden ? this.closedLabelValue : "Cancel"
    this.toggleButtonTarget.setAttribute("aria-expanded", !hidden)
  }
}
