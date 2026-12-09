import { Controller } from "@hotwired/stimulus"

// Adds "is-stuck" to the fixed top bar once the page is scrolled,
// so the CSS can fade its title out and leave only the floating glass buttons.
// It reads the scroll position instead of watching an invisible marker placed before the bar:
// a marker in the page confused Turbo's morphing refresh (clinic page), which then
// removed the top bar and the flash message.
export default class extends Controller {
  connect() {
    this.update = () => this.element.classList.toggle("is-stuck", window.scrollY > 0)
    window.addEventListener("scroll", this.update, { passive: true })
    // A morphing refresh resets the bar's classes but keeps the scroll: check again
    document.addEventListener("turbo:morph", this.update)
    this.update()
  }

  disconnect() {
    window.removeEventListener("scroll", this.update)
    document.removeEventListener("turbo:morph", this.update)
  }
}
