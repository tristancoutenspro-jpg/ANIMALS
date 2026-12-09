import { Controller } from "@hotwired/stimulus"

// "Add a pet", one question per screen (pets/_wizard). One single form:
// - shows one step (<section data-pet-wizard-target="step">) at a time, with the progress bar;
// - Continue checks the step's fields (required, min, max...) before moving on,
//   and sends the form at the last step. It looks like the profile's Save button: pale while
//   the step isn't answered, forest green with a pop once it is (.is-dirty on the actions);
// - Back goes one step back (step 1: the close link leaves the flow);
// - Enter in a one-line field = Continue (it would send the whole form otherwise);
// - after a failed save (form shown again with errors): opens on the first step with an error;
// - once the sex is chosen, the words marked "pronoun" follow it: their → his / her
//   (each one carries its own words: data-male="does he" data-female="does she");
// - "Something else" opens a sheet to type any species: it becomes that card's value and label;
// - birthday: the chosen date is written in words in its box ("2 April 2021").
export default class extends Controller {
  static targets = ["step", "segment", "count", "progress", "close", "back", "continue", "actions",
                    "preview", "photoEmpty", "name", "petName", "pronoun",
                    "otherRadio", "otherLabel", "speciesSheet", "speciesInput", "speciesActions",
                    "dateInput", "dateText"]

  connect() {
    this.showDate()
    const withError = this.stepTargets.findIndex((step) => step.querySelector(".pet-wizard__error"))
    this.show(Math.max(withError, 0))
  }

  next() {
    if (!this.currentStepIsValid()) return

    if (this.index === this.stepTargets.length - 1) {
      this.element.requestSubmit()
    } else {
      this.show(this.index + 1)
    }
  }

  // Any typing or choice: is the current step answered now?
  refresh() {
    if (this.hasPetNameTarget) this.petNameTarget.textContent = this.petName()
    this.updatePronouns()
    this.actionsTarget.classList.toggle("is-dirty", this.stepFields().every((field) => field.checkValidity()))
  }

  // --- Birthday ---

  // A computer opens the picker only on its small icon: open it from anywhere in the box.
  // (Phones open it on any tap of the invisible date input already.)
  openDatePicker() {
    try { this.dateInputTarget.showPicker() } catch { /* not supported: the tap still focuses it */ }
  }

  showDate() {
    if (!this.hasDateInputTarget) return

    const [year, month, day] = this.dateInputTarget.value.split("-").map(Number)
    const box = this.dateTextTarget
    box.classList.toggle("is-set", Boolean(year))
    box.textContent = year
      ? new Date(year, month - 1, day).toLocaleDateString("en-GB", { day: "numeric", month: "long", year: "numeric" })
      : "Choose a date"
  }

  // --- Something else: any species, typed in a sheet ---

  openSpecies(event) {
    event.preventDefault() // the card gets chosen once a species is given, not on this tap
    const typed = this.otherRadioTarget.value
    this.speciesInputTarget.value = typed === "other" ? "" : this.capitalize(typed)
    this.speciesTyped()
    this.speciesSheetTarget.showModal()
    this.speciesInputTarget.focus()
  }

  // The sheet's button lights up (like Save) as soon as there is a word
  speciesTyped() {
    this.speciesActionsTarget.classList.toggle("is-dirty", this.speciesInputTarget.value.trim() !== "")
  }

  suggestSpecies(event) {
    this.speciesInputTarget.value = event.currentTarget.dataset.species
    this.useSpecies()
  }

  useSpecies() {
    const species = this.speciesInputTarget.value.trim().replace(/\s+/g, " ").toLowerCase()
    if (!species) return this.speciesInputTarget.focus()

    // Typed one of the cards (e.g. "Cat"): choose that card instead
    const card = this.element.querySelector(`input[name='pet[species]'][value='${CSS.escape(species)}']`)
    const radio = card && card !== this.otherRadioTarget ? card : this.otherRadioTarget
    if (radio === this.otherRadioTarget) {
      radio.value = species
      this.otherLabelTarget.textContent = this.capitalize(species)
    }
    radio.checked = true
    this.speciesSheetTarget.close()
    this.refresh()
  }

  back() {
    if (this.index > 0) this.show(this.index - 1)
  }

  nextOnEnter(event) {
    if (event.key !== "Enter" || event.target.tagName === "TEXTAREA" || event.target.tagName === "BUTTON") return

    event.preventDefault()
    this.next()
  }

  // Step 3: show the chosen photo
  preview(event) {
    const file = event.target.files[0]
    if (!file) return

    if (this.previewUrl) URL.revokeObjectURL(this.previewUrl)
    this.previewUrl = URL.createObjectURL(file)
    this.previewTarget.src = this.previewUrl
    this.previewTarget.hidden = false
    this.photoEmptyTarget.hidden = true
  }

  disconnect() {
    if (this.previewUrl) URL.revokeObjectURL(this.previewUrl)
  }

  // --- private ---

  show(index) {
    this.index = index
    const last = index === this.stepTargets.length - 1

    this.stepTargets.forEach((step, i) => { step.hidden = i !== index })
    this.segmentTargets.forEach((segment, i) => segment.classList.toggle("is-done", i <= index))
    this.countTarget.textContent = `${index + 1}/${this.stepTargets.length}`
    this.progressTarget.setAttribute("aria-valuenow", index + 1)
    this.closeTarget.hidden = index > 0
    this.backTarget.hidden = index === 0
    this.continueTarget.textContent = last ? `Add ${this.petName()}` : "Continue"
    this.refresh()

    window.scrollTo(0, 0)
    this.focusField()
  }

  // The browser's own checks (required, min, max...), with its message on the first wrong field
  currentStepIsValid() {
    const invalid = this.stepFields().find((field) => !field.checkValidity())
    if (!invalid) return true

    invalid.reportValidity()
    return false
  }

  stepFields() {
    return [...this.stepTargets[this.index].querySelectorAll("input, textarea, select")]
  }

  // Text fields get the focus (keyboard opens); choice cards and the date don't (on a phone,
  // focusing the date would pop its picker open before the question is even read)
  focusField() {
    const field = this.stepTargets[this.index].querySelector("input[type=text], input[type=number]")
    if (field) field.focus({ preventScroll: true })
    else document.activeElement?.blur() // the last step's field is hidden now: close the phone's keyboard
  }

  updatePronouns() {
    const sex = this.element.querySelector("input[name='pet[sex]']:checked")?.value
    this.pronounTargets.forEach((word) => {
      word.dataset.neutral ??= word.textContent // "their", kept for when no sex is chosen
      word.textContent = word.dataset[sex] || word.dataset.neutral
    })
  }

  capitalize(text) {
    return text.charAt(0).toUpperCase() + text.slice(1)
  }

  petName() {
    return this.hasNameTarget && this.nameTarget.value.trim() ? this.nameTarget.value.trim() : "your pet"
  }
}
