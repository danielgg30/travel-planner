import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["input", "list", "item"]

  static values = {
    minLength: Number
  }

  // Destinos populares de México para sugerir
  static get destinations() {
    return [
      "Ciudad de México",
      "Oaxaca",
      "Cancún",
      "Playa del Carmen",
      "Tulum",
      "Puerto Vallarta",
      "Guadalajara",
      "Monterrey",
      "San Miguel de Allende",
      "Mérida",
      "Puebla",
      "Querétaro",
      "Guanajuato",
      "San Cristóbal de las Casas",
      "Huatulco",
      "Cabo San Lucas",
      "Valle de Bravo",
      "Taxco",
      "Acapulco",
      "León"
    ]
  }

  connect() {
    this.boundInput = this.onInput.bind(this)
    this.boundDocumentClick = this.onDocumentClick.bind(this)
    this.inputTarget.addEventListener("input", this.boundInput)
    document.addEventListener("click", this.boundDocumentClick, true)
  }

  disconnect() {
    this.inputTarget.removeEventListener("input", this.boundInput)
    document.removeEventListener("click", this.boundDocumentClick, true)
  }

  onInput() {
    const value = this.inputTarget.value.trim()

    if (value.length < this.minLengthValue) {
      this.hideList()
      return
    }

    const filtered = this.destinations.filter(d =>
      d.toLowerCase().includes(value.toLowerCase())
    )

    if (filtered.length === 0) {
      this.hideList()
      return
    }

    this.renderList(filtered)
    this.listTarget.classList.remove("d-none")
  }

  renderList(items) {
    this.listTarget.innerHTML = ""
    items.forEach(item => {
      const li = document.createElement("li")
      li.className = "autocomplete-item list-group-item list-group-item-action"
      li.textContent = item
      li.addEventListener("click", () => this.selectItem(item))
      this.listTarget.appendChild(li)
    })
  }

  selectItem(value) {
    this.inputTarget.value = value
    this.hideList()
    this.inputTarget.dispatchEvent(new Event("input", { bubbles: true }))
  }

  hideList() {
    this.listTarget.classList.add("d-none")
  }

  onDocumentClick(event) {
    if (!this.element.contains(event.target)) {
      this.hideList()
    }
  }
}
