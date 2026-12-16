import { Controller } from '@hotwired/stimulus'

// Connects to data-controller='identify--check'
// Flags a question pre-filled from Bike Book once its answer differs from the spec's, which its classes then show
export default class extends Controller {
  static targets = ['question']

  update () {
    for (const question of this.questionTargets) {
      const field = question.querySelector('input:checked, input[type=number]')
      const { spec } = question.dataset
      question.toggleAttribute('data-changed', spec !== undefined && !!field?.value && field.value !== spec)
    }
  }
}
