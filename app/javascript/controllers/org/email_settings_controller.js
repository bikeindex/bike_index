import { Controller } from '@hotwired/stimulus'

// Connects to data-controller='org--email-settings'
// The preview renders the saved email, so it's out of date once the body is edited
export default class extends Controller {
  static targets = ['preview', 'outdated']

  outdate () {
    if (!this.hasPreviewTarget) return

    this.previewTarget.classList.add('tw:hidden')
    this.outdatedTarget.classList.remove('tw:hidden')
  }
}
