import { Controller } from '@hotwired/stimulus'
import { collapse } from 'utils/collapse_utils'
import { storage } from 'utils/storage'
import { vehicleIds } from 'bikebook/vehicle_models'

const KEY = 'bikebook_correction_dismissed'

// Connects to data-controller='bikebook--correction'
export default class extends Controller {
  static targets = ['floating', 'link', 'vehicles']
  static values = { modalParam: String }

  connect () {
    if (storage.getItem(KEY) !== '1') collapse('show', this.floatingTarget)
    this.fill()
  }

  // The page's vehicles as they are at opening, unless the field's been edited since
  fill () {
    if (!this.hasVehiclesTarget || this.vehiclesTarget.value !== (this.filled ?? '')) return

    this.filled = this.vehiclesTarget.value = [...new Set(vehicleIds(new URL(window.location.href)))].join('\n')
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
