import { Controller } from "@hotwired/stimulus"

// Closes the account menu (<details>) on an outside click, on Escape,
// and before Turbo caches the page (so it never comes back open).
export default class extends Controller {
  closeOnOutsideClick(event) {
    if (!this.element.contains(event.target)) this.close()
  }

  closeOnEscape(event) {
    if (event.key !== "Escape" || !this.element.open) return

    this.close()
    this.element.querySelector("summary").focus()
  }

  close() {
    this.element.open = false
  }
}
