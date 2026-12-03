import { Controller } from '@hotwired/stimulus'
import { collapse } from 'utils/collapse_utils'
import { storage } from 'utils/storage'
import { vehicleIds } from 'bikebook/vehicle_models'

const KEY = 'bikebook_correction_dismissed'
const VEHICLES_KEY = 'bikebook_correction_vehicles'

// Connects to data-controller='bikebook--correction'
export default class extends Controller {
  static targets = ['floating', 'link', 'vehicles', 'included']
  static values = { modalParam: String }

  connect () {
    if (storage.getItem(KEY) !== '1') collapse('show', this.floatingTarget)
    this.fill()
  }

  // The vehicles as edited, or untouched, the page's as they are at opening
  fill () {
    if (!this.hasVehiclesTarget) return

    this.filled = [...new Set(vehicleIds(new URL(window.location.href)))].join('\n')
    this.vehiclesTarget.value = storage.getItem(VEHICLES_KEY) ?? this.filled
    this.includedTarget.classList.toggle('tw:hidden', !this.filled)
  }

  edited () {
    const { value } = this.vehiclesTarget
    value === this.filled ? storage.removeItem(VEHICLES_KEY) : storage.setItem(VEHICLES_KEY, value)
  }

  submitted () {
    storage.removeItem(VEHICLES_KEY)
  }

  dismiss () {
    storage.setItem(KEY, '1')
    collapse('hide', this.floatingTarget)
    this.linkTarget.focus()
  }

  restore () {
    storage.removeItem(KEY)
    collapse('show', this.floatingTarget)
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
