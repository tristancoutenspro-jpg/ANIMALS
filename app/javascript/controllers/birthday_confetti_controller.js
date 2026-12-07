import { Controller } from "@hotwired/stimulus"

// On a pet's birthday, a short burst of confetti falls over its homepage card,
// in the pet's color (--pet-color, see pages/_home.scss) with white and gold.
// Only once per pet and per day (remembered in localStorage), never with reduced motion.
export default class extends Controller {
  static values = { key: String }

  connect() {
    if (window.matchMedia("(prefers-reduced-motion: reduce)").matches) return

    const storageKey = `birthday-confetti-${this.keyValue}`
    try {
      if (localStorage.getItem(storageKey)) return
      localStorage.setItem(storageKey, "1")
    } catch {
      // Private browsing without storage: just play it
    }
    this.burst()
  }

  disconnect() {
    clearTimeout(this.timer)
    this.layer?.remove()
  }

  burst() {
    const petColor = getComputedStyle(this.element).getPropertyValue("--pet-color").trim() || "#7C8BDB"
    const colors = [petColor, petColor, "#ffffff", "#F3B23E"]

    this.layer = document.createElement("div")
    this.layer.className = "birthday-confetti"
    this.layer.setAttribute("aria-hidden", "true")

    for (let i = 0; i < 36; i++) {
      const piece = document.createElement("i")
      piece.style.left = `${Math.random() * 100}%`
      piece.style.background = colors[i % colors.length]
      piece.style.animationDelay = `${Math.random() * 0.4}s`
      piece.style.setProperty("--drift", `${(Math.random() - 0.5) * 80}px`)
      piece.style.setProperty("--spin", `${(Math.random() - 0.5) * 720}deg`)
      this.layer.append(piece)
    }
    this.element.append(this.layer)
    this.timer = setTimeout(() => this.layer?.remove(), 2200)
  }
}
