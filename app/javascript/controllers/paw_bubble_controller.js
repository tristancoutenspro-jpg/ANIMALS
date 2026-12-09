import { Controller } from "@hotwired/stimulus"

// Paw's bubble (shared/_paw_bubble): "Later" shrinks it back into the paw button, then removes it.
export default class extends Controller {
  dismiss() {
    this.element.classList.add("is-leaving")
    this.element.addEventListener("animationend", () => this.element.remove(), { once: true })
    // No animation (reduced motion): remove right away
    if (getComputedStyle(this.element).animationName === "none") this.element.remove()
  }
}
