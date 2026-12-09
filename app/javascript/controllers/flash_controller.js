import { Controller } from "@hotwired/stimulus"

// Flash message (shared/_flashes): leaves on its own after a few seconds, or with its ✕.
export default class extends Controller {
  static values = { delay: { type: Number, default: 4000 } }

  connect() {
    this.timer = setTimeout(() => this.dismiss(), this.delayValue)
  }

  disconnect() {
    clearTimeout(this.timer)
  }

  // Slides back up, then is removed (at once when motion is reduced: no animation)
  dismiss() {
    clearTimeout(this.timer)
    this.element.classList.add("is-leaving")
    if (getComputedStyle(this.element).animationName === "none") return this.element.remove()
    this.element.addEventListener("animationend", () => this.element.remove(), { once: true })
  }
}
