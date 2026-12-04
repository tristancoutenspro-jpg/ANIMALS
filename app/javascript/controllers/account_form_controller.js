import { Controller } from "@hotwired/stimulus"

// Account page only (devise/registrations/edit). Works next to dirty-form, which still
// adds "is-dirty" (that reveals the current-password card). This one decides whether
// Save may be used: it adds "is-ready" on the form and enables the button only when
//   - the current password is filled, and
//   - if a new password is being typed: both fields are filled, long enough and identical.
// The password hint in the card tells what is missing.
//   <form data-controller="dirty-form account-form" data-account-form-min-length-value="6"
//         data-action="input->account-form#check ...">
export default class extends Controller {
  static targets = ["current", "password", "confirmation", "hint", "submit"]
  static values = { minLength: Number }

  connect() {
    this.defaultHint = this.hasHintTarget ? this.hintTarget.textContent.trim() : ""
    this.check()
  }

  check() {
    const status = this.passwordStatus()
    const ready = this.element.classList.contains("is-dirty") &&
                  this.currentTarget.value !== "" &&
                  status.ok

    this.element.classList.toggle("is-ready", ready)
    this.submitTarget.disabled = !ready
    this.showHint(status)
  }

  // { ok, message, state } for the two new-password fields
  passwordStatus() {
    const password = this.passwordTarget.value
    const confirmation = this.confirmationTarget.value

    if (password === "" && confirmation === "") return { ok: true, message: this.defaultHint, state: null }
    if (password.length < this.minLengthValue) {
      const missing = this.minLengthValue - password.length
      return { ok: false, message: `${missing} more character${missing > 1 ? "s" : ""}`, state: "pending" }
    }
    if (confirmation === "") return { ok: false, message: "Now repeat it below", state: "pending" }
    if (password !== confirmation) return { ok: false, message: "The two passwords don't match", state: "error" }
    return { ok: true, message: "Passwords match", state: "ok" }
  }

  showHint({ message, state }) {
    if (!this.hasHintTarget) return
    this.hintTarget.textContent = message
    this.hintTarget.dataset.state = state || ""
  }
}
