import { Controller } from '@hotwired/stimulus'
import { collapse } from 'utils/collapse_utils'
import { storage } from 'utils/storage'

const KEY = 'bikebook_correction_dismissed'

// Connects to data-controller='bikebook--correction'
export default class extends Controller {
  static targets = ['floating', 'link']
  static values = { modalParam: String }

  connect () {
    if (storage.getItem(KEY) !== '1') collapse('show', this.floatingTarget)
  }

  dismiss () {
    storage.setItem(KEY, '1')
    collapse('hide', this.floatingTarget)
    this.linkTarget.focus()
  }

  // The page as it is at the click, which bikebook--page keeps in the URL. Appended rather than set through
  // URLSearchParams, which would re-encode the slashes in its vehicle_models
  signIn (event) {
    const { pathname, search } = window.location
    const href = new URL(event.currentTarget.href)
    href.searchParams.set('return_to', `${pathname}${search}${search ? '&' : '?'}${this.modalParamValue}=1`)
    event.currentTarget.href = href
  }
}
