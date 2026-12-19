import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["input", "submit"]

  connect() {
    this.inputTarget.focus()
  }

  disconnect() {
    clearTimeout(this.resetTimeout)
  }

  submit(event) {
    // Prevenir doble envío mientras se procesa. El texto lo maneja turbo_submits_with.
    this.submitTarget.disabled = true

    // Re-habilitar tras un breve timeout por si Turbo no completa la navegación.
    clearTimeout(this.resetTimeout)
    this.resetTimeout = setTimeout(() => {
      this.submitTarget.disabled = false
    }, 2000)
  }

  // Rellena el campo con una sugerencia de ejemplo.
  useSuggestion(event) {
    this.inputTarget.value = event.params.suggestion
    this.inputTarget.focus()
    this.inputTarget.dispatchEvent(new Event("input", { bubbles: true }))
  }

  // Limpiar el input después de enviar (útil si Turbo no reemplaza el formulario)
  clearInput() {
    this.inputTarget.value = ""
  }
}
