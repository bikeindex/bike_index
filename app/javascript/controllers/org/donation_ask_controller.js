import { Controller } from '@hotwired/stimulus'

/* global document */

// Connects to data-controller='org--donation-ask'
export default class extends Controller {
  static values = { cookieName: String }

  dismiss () {
    document.cookie = `${this.cookieNameValue}=1; max-age=${60 * 60 * 24 * 30}; path=/; samesite=lax`
    this.element.remove()
  }
}
