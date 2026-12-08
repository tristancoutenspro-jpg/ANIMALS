import { Controller } from "@hotwired/stimulus"

// On a link targeting the "paw_chat" frame (Paw button, chats on a pet's page):
// opens the Paw sheet right away, while Turbo loads the chat into it.
//   <a href="/paw" data-turbo-frame="paw_chat"
//      data-controller="paw-chat-opener" data-action="paw-chat-opener#open">
export default class extends Controller {
  open() {
    const sheet = document.getElementById("paw-chat")
    if (sheet && !sheet.open) sheet.showModal()
  }
}
