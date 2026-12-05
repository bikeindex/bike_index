import { Controller } from '@hotwired/stimulus'

// An input left empty counts as its placeholder, the default it shows
const number = (input) => Math.max(0, parseFloat(input.value || input.placeholder) || 0)

// Connects to data-controller='org--climate-estimator'
export default class extends Controller {
  static targets = ['bikes', 'miles', 'share', 'tons', 'cars']
  static values = { kgPerMile: Number, tonsPerCar: Number }

  connect () {
    this.update()
  }

  update () {
    const carMiles = number(this.bikesTarget) * number(this.milesTarget) * Math.min(100, number(this.shareTarget)) / 100
    const tons = carMiles * this.kgPerMileValue / 1000
    this.tonsTarget.textContent = Math.round(tons).toLocaleString()
    this.carsTarget.textContent = Math.round(tons / this.tonsPerCarValue).toLocaleString()
  }
}
