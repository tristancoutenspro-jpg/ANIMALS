import { Controller } from "@hotwired/stimulus"

// Wakes up a form's submit button as soon as something changes:
// adds "is-dirty" on the form (the CSS darkens the button with a little pop),
// and removes it again if every field goes back to its starting value.
//   <form data-controller="dirty-form" data-action="input->dirty-form#check change->dirty-form#check">
export default class extends Controller {
  connect() {
    this.initial = this.snapshot()
  }

  check() {
    this.element.classList.toggle("is-dirty", this.snapshot() !== this.initial)
  }

  // Text values + chosen file names, as one string to compare
  snapshot() {
    return Array.from(this.element.elements)
      .filter((field) => field.name && field.type !== "hidden" && field.type !== "submit")
      .map((field) => (field.type === "file" ? Array.from(field.files).map((f) => f.name).join(",") : field.value))
      .join("|")
  }
}
