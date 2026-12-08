import { Controller } from "@hotwired/stimulus"

// The Paw conversation (chats/_panel), in the Paw sheet or on the full chat page.
// - starts scrolled to the latest message;
// - on send: shows the owner's message and "Paw is typing" at once, while the
//   server waits for the answer (then Turbo swaps in the updated conversation);
// - Enter sends on a computer (Shift+Enter: new line); on a phone Enter is a new line;
// - the text box grows with the message (up to a few lines).
export default class extends Controller {
  static targets = ["messages", "input", "form", "typing"]

  connect() {
    this.scrollToEnd()
  }

  send(event) {
    const text = this.inputTarget.value.trim()
    if (!text || this.sending) {
      event.preventDefault()
      return
    }

    const bubble = document.createElement("div")
    bubble.className = "paw-chat__msg paw-chat__msg--user paw-chat__msg--pending"
    bubble.textContent = text // plain text: never injected as HTML
    this.messagesTarget.append(bubble, this.typingTarget.content.cloneNode(true))
    this.scrollToEnd()
  }

  // Turbo has read the form: empty and lock it until the answer is in
  lock() {
    this.sending = true
    this.inputTarget.value = ""
    this.inputTarget.readOnly = true
    this.autosize()
  }

  submitOnEnter(event) {
    if (event.key !== "Enter" || event.shiftKey || event.isComposing) return
    if (!window.matchMedia("(hover: hover)").matches) return // touch keyboard: new line

    event.preventDefault()
    this.formTarget.requestSubmit()
  }

  autosize() {
    const input = this.inputTarget
    input.style.height = "auto"
    input.style.height = `${Math.min(input.scrollHeight, 120)}px`
  }

  // In the sheet: close it. On the full page: go back.
  close() {
    const sheet = this.element.closest("dialog")
    sheet ? sheet.close() : history.back()
  }

  scrollToEnd() {
    this.messagesTarget.scrollTop = this.messagesTarget.scrollHeight
  }
}
