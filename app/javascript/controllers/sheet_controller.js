import { Controller } from "@hotwired/stimulus"

// Bottom sheet: a native <dialog class="sheet"> that slides up from the bottom.
// Put data-controller="sheet" on the <dialog> itself. It:
// - closes on a backdrop click, and with data-action="sheet#close" (e.g. a Cancel button);
// - closes with a swipe down on touch screens (the sheet follows the finger);
// - protects unsaved changes: if a form inside has "is-dirty" (see dirty_form_controller.js),
//   the first swipe down or backdrop tap shakes the sheet and shows the "warning" target
//   instead of closing; a second one (or Cancel) closes and discards the changes;
// - opens by itself when data-sheet-open-value="true" (e.g. re-rendered with form errors);
// - previews a chosen photo when it has a "preview" target and the file input calls sheet#preview;
// - lets an inner scrolling area marked data-sheet-scroll scroll back up before a swipe closes.
// To open it from a button elsewhere on the page, use the "sheet-opener" controller.
const CLOSE_DISTANCE_RATIO = 1 / 3 // dragged past a third of its height → close
const CLOSE_VELOCITY = 0.6 // px per ms: a quick flick down also closes
const NO_DRAG_FROM = "input, textarea, select, button, a, label"

export default class extends Controller {
  static targets = ["preview", "warning"]
  static values = { open: Boolean }

  connect() {
    this.originalPreviewSrc = this.hasPreviewTarget ? this.previewTarget.src : null

    this.onTouchStart = this.touchStart.bind(this)
    this.onTouchMove = this.touchMove.bind(this)
    this.onTouchEnd = this.touchEnd.bind(this)
    this.onClose = this.reset.bind(this)
    this.element.addEventListener("touchstart", this.onTouchStart, { passive: true })
    this.element.addEventListener("touchmove", this.onTouchMove, { passive: false }) // may preventDefault
    this.element.addEventListener("touchend", this.onTouchEnd)
    this.element.addEventListener("touchcancel", this.onTouchEnd)
    this.element.addEventListener("close", this.onClose)

    if (this.openValue) this.open()
  }

  disconnect() {
    this.element.removeEventListener("touchstart", this.onTouchStart)
    this.element.removeEventListener("touchmove", this.onTouchMove)
    this.element.removeEventListener("touchend", this.onTouchEnd)
    this.element.removeEventListener("touchcancel", this.onTouchEnd)
    this.element.removeEventListener("close", this.onClose)
    if (this.previewUrl) URL.revokeObjectURL(this.previewUrl)
  }

  open() {
    if (!this.element.open) this.element.showModal()
  }

  // Explicit close (Cancel button): always closes, unsaved changes are discarded
  close() {
    this.element.close()
  }

  // The <dialog> has no padding (its content sits in .sheet__inner), so a click whose
  // target is the dialog element itself is a click on the backdrop
  closeOnBackdrop(event) {
    if (event.target === this.element) this.requestClose()
  }

  preview(event) {
    const file = event.target.files[0]
    if (!file || !this.hasPreviewTarget) return

    if (this.previewUrl) URL.revokeObjectURL(this.previewUrl)
    this.previewUrl = URL.createObjectURL(file)
    this.previewTarget.src = this.previewUrl
  }

  // --- Swipe down to close -------------------------------------------------

  touchStart(event) {
    this.drag = null
    if (event.touches.length !== 1 || event.target.closest(NO_DRAG_FROM)) return
    if (this.element.scrollTop > 0) return // let the content scroll back up first
    // Same for a scrolling area inside the sheet (e.g. Paw's messages), marked data-sheet-scroll
    if (event.target.closest("[data-sheet-scroll]")?.scrollTop > 0) return

    this.drag = { startY: event.touches[0].clientY, startTime: event.timeStamp, distance: 0, active: false }
  }

  touchMove(event) {
    if (!this.drag) return

    const distance = event.touches[0].clientY - this.drag.startY
    if (!this.drag.active && distance <= 0) return // moving up: normal scrolling

    event.preventDefault() // the sheet moves, not the page
    this.drag.active = true
    this.drag.distance = Math.max(distance, 0)
    this.element.classList.add("is-dragging")
    this.element.style.transform = `translateY(${this.drag.distance}px)`
  }

  touchEnd(event) {
    if (!this.drag?.active) return

    const { distance, startTime } = this.drag
    const velocity = distance / Math.max(event.timeStamp - startTime, 1)
    this.drag = null
    this.element.classList.remove("is-dragging")

    if (distance > this.element.offsetHeight * CLOSE_DISTANCE_RATIO || velocity > CLOSE_VELOCITY) {
      this.requestClose({ slideOut: true })
    } else {
      this.element.style.transform = "" // snaps back with the CSS transition
    }
  }

  // --- Closing with unsaved changes ---------------------------------------

  // Swipe or backdrop tap: close, unless there are unsaved changes not yet warned about
  requestClose({ slideOut = false } = {}) {
    if (this.hasUnsavedChanges() && !this.warned) {
      this.warned = true
      this.element.style.transform = ""
      if (this.hasWarningTarget) this.warningTarget.hidden = false
      this.shake()
      return
    }

    if (!slideOut) return this.close()

    // Finish the slide down, then close. The timeout is a fallback for when no transition
    // runs (e.g. reduced motion), so the sheet can never get stuck off-screen.
    this.element.style.transform = "translateY(100%)"
    const finish = () => { clearTimeout(fallback); this.close() }
    const fallback = setTimeout(finish, 400)
    this.element.addEventListener("transitionend", finish, { once: true })
  }

  hasUnsavedChanges() {
    return this.element.querySelector("form.is-dirty") !== null
  }

  shake() {
    this.element.classList.remove("is-shaking")
    void this.element.offsetWidth // restart the animation if it is already running
    this.element.classList.add("is-shaking")
    this.element.addEventListener("animationend", () => this.element.classList.remove("is-shaking"), { once: true })
  }

  // After any close: put everything back so the sheet reopens clean (changes discarded)
  reset() {
    this.warned = false
    this.element.style.transform = ""
    this.element.classList.remove("is-dragging", "is-shaking")
    if (this.hasWarningTarget) this.warningTarget.hidden = true

    const form = this.element.querySelector("form")
    if (form) {
      form.reset()
      form.classList.remove("is-dirty")
    }
    if (this.hasPreviewTarget && this.originalPreviewSrc) this.previewTarget.src = this.originalPreviewSrc
  }
}
