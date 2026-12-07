import { Controller } from "@hotwired/stimulus"

// Eye button next to a password field: shows or hides what was typed.
//   <div data-controller="password-visibility">
//     <input type="password" data-password-visibility-target="input">
//     <button type="button" data-action="password-visibility#toggle">
//       <i class="fa-regular fa-eye" data-password-visibility-target="icon"></i>
//     </button>
//   </div>
export default class extends Controller {
  static targets = ["input", "icon"]

  toggle(event) {
    const show = this.inputTarget.type === "password"
    this.inputTarget.type = show ? "text" : "password"
    this.iconTarget.classList.toggle("fa-eye", !show)
    this.iconTarget.classList.toggle("fa-eye-slash", show)
    event.currentTarget.setAttribute("aria-pressed", show)
    event.currentTarget.setAttribute("aria-label", show ? "Hide password" : "Show password")
  }
}
