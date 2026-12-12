import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["menu", "toggle"]

  connect() {
    this.onKeydown = this.onKeydown.bind(this)
    document.addEventListener("keydown", this.onKeydown)
  }

  disconnect() {
    document.removeEventListener("keydown", this.onKeydown)
  }

  toggle() {
    const open = this.element.classList.toggle("is-open")
    this.toggleTarget.setAttribute("aria-expanded", open)
  }

  close() {
    if (this.element.classList.contains("is-open")) {
      this.element.classList.remove("is-open")
      this.toggleTarget.setAttribute("aria-expanded", "false")
    }
  }

  onKeydown(event) {
    if (event.key === "Escape") this.close()
  }
}
