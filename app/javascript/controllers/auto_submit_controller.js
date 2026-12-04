import { Controller } from '@hotwired/stimulus'

// Connects to data-controller='auto-submit', on a form or around fields joined to one by its id
// Submits the field's form when a wired event fires, such as a select change or a combobox selection
export default class extends Controller {
  // A multiselect fires hw-combobox:selection before it writes the pick into its hidden field.
  // The combobox also announces a blur that picked nothing
  submit (event) {
    if (event.type === 'hw-combobox:selection' && !event.detail.value) return

    const form = event.target.form ?? this.element
    setTimeout(() => form.requestSubmit(), 0)
  }
}
