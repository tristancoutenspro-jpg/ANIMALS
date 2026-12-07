import { Controller } from "@hotwired/stimulus"

// Dots under a horizontal carousel: highlights the dot of the card in view,
// and tapping a dot scrolls to its card.
// Markup: data-controller="carousel-dots" on a wrapper,
//         data-carousel-dots-target="track" on the scrolling element,
//         data-carousel-dots-target="dot" on each dot (same order as the cards).
export default class extends Controller {
  static targets = ["track", "dot"]

  connect() {
    this.update = this.update.bind(this)
    this.trackTarget.addEventListener("scroll", this.update, { passive: true })
    // After a reload (e.g. a pet was selected), show the selected card without animation
    const selected = this.trackTarget.querySelector(".is-selected")
    if (selected) this.trackTarget.scrollLeft = selected.offsetLeft - this.trackTarget.offsetLeft - 20
    this.update()
  }

  disconnect() {
    this.trackTarget.removeEventListener("scroll", this.update)
  }

  // Active card = the one whose left edge is closest to the track's left edge
  update() {
    const cards = Array.from(this.trackTarget.children)
    const left = this.trackTarget.scrollLeft
    let active = 0
    cards.forEach((card, index) => {
      if (Math.abs(card.offsetLeft - this.trackTarget.offsetLeft - left) <
          Math.abs(cards[active].offsetLeft - this.trackTarget.offsetLeft - left)) active = index
    })
    // At the very end, the last card can't reach the left edge: mark it active
    if (left + this.trackTarget.clientWidth >= this.trackTarget.scrollWidth - 2) active = cards.length - 1

    this.dotTargets.forEach((dot, index) => dot.classList.toggle("is-active", index === active))
  }

  go(event) {
    const card = this.trackTarget.children[Number(event.params.index)]
    if (card) this.trackTarget.scrollTo({ left: card.offsetLeft - this.trackTarget.offsetLeft - 20, behavior: "smooth" })
  }
}
