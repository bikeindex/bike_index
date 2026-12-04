import { Controller } from '@hotwired/stimulus'

/* global document */

// Read by SharedBlocks::MainContent::OrganizedDonationAsk::Component
const COOKIE_MAX_AGE_SECONDS = 60 * 60 * 24 * 30

// Connects to data-controller='org--donation-ask'
export default class extends Controller {
  static values = { organizationId: Number }

  dismiss () {
    document.cookie = `donation_ask_dismissed_org_${this.organizationIdValue}=1; max-age=${COOKIE_MAX_AGE_SECONDS}; path=/; samesite=lax`
    this.element.remove()
  }
}
