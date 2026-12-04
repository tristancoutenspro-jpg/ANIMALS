import { Controller } from "@hotwired/stimulus"

// Submits the form as soon as a field changes (e.g. the calendar's month / year selects)
export default class extends Controller {
  submit() {
    this.element.requestSubmit()
  }
}
