import { Controller } from "@hotwired/stimulus"
import consumer from "channels/consumer"

export default class extends Controller {
  static values = { chatId: Number }

  connect() {
    this.activeBubbles = new Map() // message_id -> { bubble, body }
    this.subscription = consumer.subscriptions.create(
      { channel: "ChatChannel", id: this.chatIdValue },
      { received: (data) => this.handleReceived(data) }
    )
  }

  disconnect() {
    this.subscription?.unsubscribe()
    this.subscription = null
    this.activeBubbles.clear()
  }

  handleReceived(data) {
    if (!data || data.type !== "chat_chunk") return

    this.appendChunk(data.message_id, data.fragment)
  }

  appendChunk(messageId, fragment) {
    if (!messageId || !fragment) return

    let bubbleData = this.activeBubbles.get(messageId)
    if (!bubbleData) {
      bubbleData = this.findExistingBubble(messageId) || this.createBubble(messageId)
      this.activeBubbles.set(messageId, bubbleData)
    }

    bubbleData.body.insertAdjacentText("beforeend", fragment)
  }

  // Si la página se recargó a mitad del streaming, ya existe el mensaje vacío
  // renderizado por el servidor: reutilizamos su burbuja en lugar de duplicarla.
  findExistingBubble(messageId) {
    const bubble = document.getElementById(`message_${messageId}`)
    if (!bubble) return null

    const body = bubble.querySelector(".message-body")
    if (!body) return null

    // La burbuja pudo renderizarse en el servidor (placeholder vacío antes de
    // que llegara el primer chunk). La marcamos para aplicar los estilos
    // de texto en streaming hasta que Turbo la reemplace por la versión final.
    bubble.dataset.streaming = "true"
    return { bubble, body }
  }

  createBubble(messageId) {
    const bubble = document.createElement("div")
    bubble.id = `message_${messageId}`
    bubble.className = "message message-assistant"
    bubble.dataset.streaming = "true"

    const avatar = document.createElement("div")
    avatar.className = "message-avatar"
    avatar.innerHTML = '<i class="fa-solid fa-compass" aria-hidden="true"></i>'

    const content = document.createElement("div")
    content.className = "message-content"

    const author = document.createElement("span")
    author.className = "message-author"
    author.textContent = "Travel Planner IA"

    const body = document.createElement("div")
    body.className = "message-body"

    content.appendChild(author)
    content.appendChild(body)
    bubble.appendChild(avatar)
    bubble.appendChild(content)

    this.element.appendChild(bubble)

    return { bubble, body }
  }
}
