import { Controller } from "@hotwired/stimulus"

// "Given" check-off for today's treatment doses, saved on this device only
// (localStorage, one key per day + pet + treatment): no database needed.
// Targets: "dose" (each treatment button, data-key="..."), "given" (the counter).
export default class extends Controller {
  static targets = ["dose", "given"]

  connect() {
    this.doseTargets.forEach((dose) => this.render(dose, this.isGiven(dose)))
    this.updateCount()
  }

  toggle(event) {
    event.preventDefault()
    const dose = event.currentTarget
    const given = !this.isGiven(dose)
    if (given) localStorage.setItem(dose.dataset.key, "1")
    else localStorage.removeItem(dose.dataset.key)
    this.render(dose, given)
    this.updateCount()
  }

  isGiven(dose) {
    return localStorage.getItem(dose.dataset.key) === "1"
  }

  render(dose, given) {
    dose.classList.toggle("is-given", given)
    dose.setAttribute("aria-pressed", given)
  }

  updateCount() {
    const given = this.doseTargets.filter((dose) => this.isGiven(dose)).length
    this.givenTargets.forEach((target) => { target.textContent = given })
  }
}
