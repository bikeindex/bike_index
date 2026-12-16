import { Controller } from '@hotwired/stimulus'
import { catalogAt, mountCatalogCombobox } from 'bikebook/catalog'
import { collapse } from 'utils/collapse_utils'

// Connects to data-controller='identify--search'
// The make and model field is a stand-in until the catalog loads, as the rules checker's is. Picking a model submits
// the form to its quick check; typed text Bike Book doesn't list goes to the questions with it
export default class extends Controller {
  static targets = ['combobox', 'slot', 'notListed', 'notListedLink']
  static values = { manifestUrl: String, failedText: String, questionsUrl: String }

  connect () {
    mountCatalogCombobox(catalogAt(this.manifestUrlValue), this.comboboxTarget, this.slotTarget, { failedText: this.failedTextValue })
  }

  choose ({ detail }) {
    if (detail?.value && !detail.isNewAndAllowed) this.element.requestSubmit()
  }

  typed ({ target }) {
    if (target.getAttribute('role') !== 'combobox') return

    const text = target.value.trim()
    this.notListedLinkTarget.href = this.questionsUrlValue.replace('SEARCH', encodeURIComponent(text))
    collapse(text.length > 1 ? 'show' : 'hide', this.notListedTarget)
  }
}
