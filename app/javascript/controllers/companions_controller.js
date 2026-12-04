import { Controller } from "@hotwired/stimulus"

// "Edit" mode of the profile's companion list, like deleting apps on a phone:
// the pet squares wiggle and a remove button (✕) appears on each one.
// The CSS does the visuals from the "is-editing" class; this only toggles it.
export default class extends Controller {
  static targets = ["toggle"]

  toggle() {
    const editing = this.element.classList.toggle("is-editing")
    this.toggleTarget.textContent = editing ? "Done" : "Edit"
    this.toggleTarget.setAttribute("aria-pressed", editing)
  }
}
