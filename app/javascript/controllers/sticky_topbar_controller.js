import { Controller } from "@hotwired/stimulus"

// Adds "is-stuck" to a sticky top bar once it sticks to the top of the screen,
// so the CSS can fade its title out and leave only the floating glass buttons.
// How: an invisible marker is placed right before the bar; when the marker
// scrolls out of view, the bar is stuck.
export default class extends Controller {
  connect() {
    this.marker = document.createElement("div")
    this.marker.setAttribute("aria-hidden", "true")
    this.element.before(this.marker)

    this.observer = new IntersectionObserver(([entry]) => {
      this.element.classList.toggle("is-stuck", !entry.isIntersecting)
    })
    this.observer.observe(this.marker)
  }

  disconnect() {
    this.observer.disconnect()
    this.marker.remove()
  }
}
