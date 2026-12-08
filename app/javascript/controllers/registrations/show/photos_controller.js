import { Controller } from '@hotwired/stimulus'
import { collapse } from 'utils/collapse_utils'

// Connects to data-controller='registrations--show--photos'
// Swaps the large photo in [data-registrations--show--photos-target=main] to match
// the clicked [data-registrations--show--photos-target=thumbnail], points the
// enclosing link at the selected photo's original, and marks the selected
// thumbnail aria-current. The stock photo, the last thumbnail, shows its badge over the large photo.
// The arrow buttons and keys step through the thumbnails, without wrapping.
// A broken main image drops its enclosing link so it isn't clickable.
export default class extends Controller {
  static targets = ['main', 'link', 'thumbnail', 'stockBadge', 'previousButton', 'nextButton']

  connect () {
    // The error event may have fired before this controller connected
    if (this.hasMainTarget && this.mainTarget.complete && this.mainTarget.naturalWidth === 0) {
      this.disableLink()
    }
  }

  select (event) {
    this.show(event.currentTarget)
  }

  previous (event) {
    this.step(event, -1)
  }

  next (event) {
    this.step(event, 1)
  }

  // An arrow key typed into a field moves its cursor, not the gallery
  step (event, offset) {
    if (event.target.closest('input, textarea, select, [contenteditable]')) return

    const current = this.thumbnailTargets.findIndex((el) => el.getAttribute('aria-current') === 'true')
    const thumbnail = this.thumbnailTargets[current + offset]
    if (thumbnail) this.show(thumbnail)
  }

  show (thumbnail) {
    this.mainTarget.src = thumbnail.dataset.largeUrl
    this.mainTarget.alt = thumbnail.dataset.photoAlt
    if (this.hasLinkTarget) {
      this.linkTarget.setAttribute('href', thumbnail.dataset.originalUrl)
      this.linkTarget.classList.remove('tw:cursor-default')
    }
    this.thumbnailTargets.forEach((el) => el.setAttribute('aria-current', el === thumbnail))
    if (this.hasStockBadgeTarget) collapse(thumbnail.dataset.stock === 'true' ? 'show' : 'hide', this.stockBadgeTarget, 0)

    const index = this.thumbnailTargets.indexOf(thumbnail)
    // Not collapse(): it reads the unhovered buttons' opacity-0 as already hidden
    this.previousButtonTarget.classList.toggle('tw:hidden!', index === 0)
    this.nextButtonTarget.classList.toggle('tw:hidden!', index === this.thumbnailTargets.length - 1)
  }

  // A broken main image drops its enclosing link: without an href an <a> isn't a
  // hyperlink and reverts to the default cursor
  disableLink () {
    if (!this.hasLinkTarget) return
    this.linkTarget.removeAttribute('href')
    this.linkTarget.classList.add('tw:cursor-default')
  }
}
