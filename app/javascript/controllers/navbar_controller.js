import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["menu"]

  toggleMenu(event) {
    const open = this.menuTarget.classList.toggle("is-active")
    event.currentTarget.classList.toggle("is-active", open)
    event.currentTarget.setAttribute("aria-expanded", open)
  }
}
