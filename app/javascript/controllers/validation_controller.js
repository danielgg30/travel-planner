import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["input", "errorMessage"]

  static values = {
    min: Number,
    max: Number,
    pattern: String
  }

  connect() {
    this.boundValidate = this.validate.bind(this)
    this.inputTarget.addEventListener("input", this.boundValidate)
    this.inputTarget.addEventListener("blur", this.boundValidate)
  }

  disconnect() {
    this.inputTarget.removeEventListener("input", this.boundValidate)
    this.inputTarget.removeEventListener("blur", this.boundValidate)
  }

  validate() {
    const value = this.inputTarget.value.trim()
    const errors = []

    // Validar requerido
    if (this.inputTarget.hasAttribute("required") && value === "") {
      errors.push("Este campo es obligatorio.")
    }

    // Validar mínimo
    if (this.hasMinValue && value !== "" && parseFloat(value) < this.minValue) {
      errors.push(`El valor mínimo es ${this.minValue}.`)
    }

    // Validar máximo
    if (this.hasMaxValue && value !== "" && parseFloat(value) > this.maxValue) {
      errors.push(`El valor máximo es ${this.maxValue}.`)
    }

    // Validar patrón (regex)
    if (this.patternValue && value !== "" && !new RegExp(this.patternValue).test(value)) {
      errors.push("El formato no es válido.")
    }

    this.toggleError(errors.length > 0, errors.join(" "))
  }

  toggleError(show, message) {
    if (show) {
      this.inputTarget.classList.add("is-invalid")
      this.inputTarget.classList.remove("is-valid")

      if (this.errorMessageTarget) {
        this.errorMessageTarget.textContent = message
        this.errorMessageTarget.classList.remove("d-none")
      }
    } else {
      this.inputTarget.classList.remove("is-invalid")
      this.inputTarget.classList.add("is-valid")

      if (this.errorMessageTarget) {
        this.errorMessageTarget.classList.add("d-none")
      }
    }
  }
}
