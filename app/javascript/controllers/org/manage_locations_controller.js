import { Controller } from '@hotwired/stimulus'
import { collapse } from 'utils/collapse_utils'

// Connects to data-controller='org--manage-locations'
export default class extends Controller {
  static targets = ['showOnMap', 'publiclyVisible', 'impoundCheck', 'defaultWrapper', 'defaultCheck', 'remove']

  connect () {
    this.update()
  }

  update () {
    this.updateVisibility()
    this.updateImpound()
    this.updateRemove()
  }

  // Without the checkbox (lock_show_on_map), the server rendered the saved state
  updateVisibility () {
    if (!this.hasShowOnMapTarget) return

    this.publiclyVisibleTargets.forEach(element => this.setShown(element, this.showOnMapTarget.checked))
  }

  // The default only matters between several impound locations - one is the default by itself
  updateImpound () {
    const checked = this.impoundCheckTargets.filter(check => check.checked)
    this.defaultWrapperTargets.forEach(element => this.setShown(element, checked.length > 1))
    if (checked.length === 1) this.checkOnly(this.defaultCheckFor(checked[0]))
  }

  chooseDefault (event) {
    if (event.target.checked) this.checkOnly(event.target)
    this.updateImpound()
  }

  // The last location can't be removed
  updateRemove () {
    const kept = this.removeTargets.filter(element =>
      element.closest('fieldset').querySelector("input[name*='_destroy']")?.value !== '1')
    kept.forEach(element => this.setShown(element, kept.length > 1))
  }

  checkOnly (defaultCheck) {
    this.defaultCheckTargets.forEach(check => { check.checked = check === defaultCheck })
  }

  defaultCheckFor (impoundCheck) {
    return this.defaultCheckTargets.find(check => check.closest('fieldset') === impoundCheck.closest('fieldset'))
  }

  // collapse hides with tw:hidden!, and the server renders tw:hidden
  setShown (element, shown) {
    const hidden = element.classList.contains('tw:hidden') || element.classList.contains('tw:hidden!')
    if (hidden === shown) collapse(shown ? 'show' : 'hide', element)
  }
}
