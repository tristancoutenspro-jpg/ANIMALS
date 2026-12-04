import { Controller } from "@hotwired/stimulus"

// Opens a bottom sheet (<dialog class="sheet">) by its id, from any button on the page:
//   <button data-controller="sheet-opener" data-sheet-opener-id-value="edit-profile-sheet"
//           data-action="sheet-opener#open">
export default class extends Controller {
  static values = { id: String }

  open() {
    document.getElementById(this.idValue)?.showModal()
  }
}
