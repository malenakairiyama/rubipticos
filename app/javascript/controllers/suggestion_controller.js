import { Controller } from "@hotwired/stimulus"

// Copia el nombre sugerido al campo y le da foco, sin enviar el formulario:
// el jugador confirma con el botón normal.
export default class extends Controller {
  static targets = ["input"]

  use(event) {
    event.preventDefault()
    this.inputTarget.value = event.params.name
    this.inputTarget.focus()
  }
}
