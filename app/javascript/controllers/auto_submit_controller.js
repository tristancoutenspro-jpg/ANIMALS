import { Controller } from "@hotwired/stimulus"

// Envoie le formulaire dès qu'un champ change (ex : menus mois / année du calendrier)
export default class extends Controller {
  submit() {
    this.element.requestSubmit()
  }
}
