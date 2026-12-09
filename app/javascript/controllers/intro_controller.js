import { Controller } from "@hotwired/stimulus"

// Opening animation: logo fades in on black, flies to [data-intro-landing]
// (the navbar logo) or to the top right, then the page fades in.
// Plays on every full page load; any click or key skips it.
export default class extends Controller {
  static targets = ["brand", "logo"]

  connect() {
    const root = document.documentElement
    if (!root.classList.contains("intro-pending")) {
      this.element.remove()
      return
    }

    const reduced = window.matchMedia("(prefers-reduced-motion: reduce)").matches
    this.timers = []
    this.later(() => this.element.classList.add("is-in"), 50)          // logo + name appear
    this.later(() => this.fly(), reduced ? 300 : 1500)                 // logo moves to its place
    this.later(() => this.finish(), reduced ? 700 : 2400)              // overlay gone
  }

  disconnect() {
    (this.timers || []).forEach(clearTimeout)
  }

  fly() {
    const from = this.logoTarget.getBoundingClientRect()
    const landing = document.querySelector("[data-intro-landing]")
    let to
    if (landing) {
      to = landing.getBoundingClientRect()
    } else {
      const size = 32
      to = { left: window.innerWidth - size - 20, top: 20, width: size, height: size }
      this.element.classList.add("is-fading-logo")
    }

    const dx = (to.left + to.width / 2) - (from.left + from.width / 2)
    const dy = (to.top + to.height / 2) - (from.top + from.height / 2)
    const scale = to.width / from.width

    this.logoTarget.style.transform = `translate(${dx}px, ${dy}px) scale(${scale})`
    this.element.classList.add("is-flying")
    document.documentElement.classList.remove("intro-pending")     // page content fades in
  }

  skip() {
    this.finish()
  }

  finish() {
    if (this.done) return
    this.done = true
    ;(this.timers || []).forEach(clearTimeout)
    document.documentElement.classList.remove("intro-pending")
    this.element.classList.add("is-done")
    setTimeout(() => this.element.remove(), 350)
  }

  later(fn, ms) {
    this.timers.push(setTimeout(fn, ms))
  }
}
