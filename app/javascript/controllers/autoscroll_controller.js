import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  connect() {
    this.scrollToBottom()
    this.observer = new MutationObserver(() => this.scrollToBottom())
    this.observer.observe(this.element, { childList: true, subtree: true })
  }

  disconnect() {
    this.observer?.disconnect()
  }

  scrollToBottom() {
    const lastMessage = this.element.lastElementChild
    if (!lastMessage) return

    // El composer es sticky y tapa la parte inferior del viewport. Dejamos
    // espacio para que el último mensaje quede visible por encima de él.
    const composer = document.querySelector(".composer-card")
    const composerHeight = composer ? composer.getBoundingClientRect().height : 0
    const lastMessageBottom = lastMessage.getBoundingClientRect().bottom + window.scrollY
    const targetTop = lastMessageBottom - window.innerHeight + composerHeight + 24

    const behavior = window.matchMedia("(prefers-reduced-motion: reduce)").matches ? "auto" : "smooth"
    window.scrollTo({ top: Math.max(0, targetTop), behavior })
  }
}
