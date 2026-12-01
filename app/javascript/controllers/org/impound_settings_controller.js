import { Controller } from '@hotwired/stimulus'

// Connects to data-controller='org--impound-settings'
// Without JS the form shows the saved next ID
export default class extends Controller {
  static targets = ['prefix', 'nextId', 'unsaved']
  static values = { savedPrefix: String, nextIds: Object, override: Number }

  connect () {
    this.preview()
  }

  preview () {
    // The server saves a blank prefix as none
    const prefix = this.prefixTarget.value.trim() ? this.prefixTarget.value : ''
    const next = this.hasOverrideValue ? this.overrideValue : Object.hasOwn(this.nextIdsValue, prefix) ? this.nextIdsValue[prefix] : 1
    this.nextIdTarget.querySelector('code').textContent = `${prefix}${next}`
    this.unsavedTarget.classList.toggle('tw:hidden', prefix === this.savedPrefixValue)
  }

  use ({ params: { prefix } }) {
    this.prefixTarget.value = prefix
    this.preview()
  }
}
