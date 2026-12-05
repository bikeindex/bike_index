import { Controller } from '@hotwired/stimulus'

// An input left empty counts as its placeholder, the default it shows
const number = (input) => Math.max(0, parseFloat(input.value || input.placeholder) || 0)

// Connects to data-controller='org--staff-time-estimator'
// Each minutes target carries its action's count, and pairs by index with an hours target
export default class extends Controller {
  static targets = ['minutes', 'hours', 'total']

  connect () {
    this.update()
  }

  update () {
    const hours = this.minutesTargets.map((input) => Math.round(Number(input.dataset.count) * number(input) / 60))
    hours.forEach((count, index) => { this.hoursTargets[index].textContent = count.toLocaleString() })
    this.totalTarget.textContent = hours.reduce((sum, count) => sum + count, 0).toLocaleString()
  }
}
