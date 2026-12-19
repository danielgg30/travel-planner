import { Controller } from "@hotwired/stimulus"

const STORAGE_KEY = "travel-theme"

export default class extends Controller {
  static targets = ["toggle"]

  connect() {
    this.sync()
  }

  toggle() {
    const current = document.documentElement.dataset.theme === "dark" ? "dark" : "light"
    const next = current === "dark" ? "light" : "dark"

    this.apply(next)

    try {
      localStorage.setItem(STORAGE_KEY, next)
    } catch (error) {
      // El switch sigue funcionando aunque localStorage no esté disponible.
    }
  }

  sync() {
    this.update(document.documentElement.dataset.theme === "dark" ? "dark" : "light")
  }

  apply(theme) {
    document.documentElement.dataset.theme = theme
    this.update(theme)
  }

  update(theme) {
    if (!this.hasToggleTarget) return

    const dark = theme === "dark"
    this.toggleTarget.setAttribute("aria-checked", dark ? "true" : "false")
    this.toggleTarget.setAttribute("aria-label", dark ? "Activar modo claro" : "Activar modo oscuro")
  }
}
