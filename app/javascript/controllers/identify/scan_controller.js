import { Controller } from '@hotwired/stimulus'
import { Turbo } from '@hotwired/turbo-rails'
import { collapse } from 'utils/collapse_utils'
import { readQrLink } from 'utils/qr_link'

// Connects to data-controller='identify--scan'
// Decodes QR codes from the camera on the phone itself. A Bike Index sticker opens its bike; any other link is shown,
// and opened only when tapped. jsQR is fetched on the first scan, as most lookups never use the camera
export default class extends Controller {
  static targets = ['identify', 'scanner', 'scanning', 'cameraError', 'video', 'openLink', 'host', 'url', 'openLinkButton', 'makeAndModel']
  static values = { hosts: Array, scannedUrl: String, makeAndModelUrl: String }

  disconnect () {
    this.#release()
  }

  async start () {
    this.#show(this.scannerTarget)
    collapse('show', this.scanningTarget, 0)
    collapse('hide', this.cameraErrorTarget, 0)
    try {
      const [{ default: jsQR }, stream] = await Promise.all([
        import('jsqr'),
        navigator.mediaDevices.getUserMedia({ video: { facingMode: 'environment' }, audio: false })
      ])
      this.stream = stream
      this.videoTarget.srcObject = stream
      await this.videoTarget.play()
      this.#scan(jsQR)
    } catch (error) {
      console.error(error)
      this.#release()
      collapse('hide', this.scanningTarget, 0)
      collapse('show', this.cameraErrorTarget)
    }
  }

  stop () {
    this.#release()
    this.#show(this.identifyTarget)
  }

  // Text that's no web address is ignored, and scanning goes on
  #scan (jsQR) {
    const canvas = document.createElement('canvas')
    const context = canvas.getContext('2d', { willReadFrequently: true })
    const frame = () => {
      if (!this.stream) return

      const { videoWidth: width, videoHeight: height } = this.videoTarget
      if (width && height) {
        canvas.width = width
        canvas.height = height
        context.drawImage(this.videoTarget, 0, 0, width, height)
        const code = jsQR(context.getImageData(0, 0, width, height).data, width, height, { inversionAttempts: 'dontInvert' })
        const link = code?.data && readQrLink(code.data, this.hostsValue)
        if (link) return this.#read(link)
      }
      this.frame = window.requestAnimationFrame(frame)
    }
    frame()
  }

  #read (link) {
    this.#release()
    if (link.sticker) return Turbo.visit(this.scannedUrlValue.replace('SCANNED_ID', encodeURIComponent(link.sticker)))

    this.hostTarget.textContent = link.host
    this.urlTarget.textContent = link.url
    this.openLinkButtonTarget.href = link.url
    this.makeAndModelTarget.href = this.makeAndModelUrlValue.replace('QR_HOST', encodeURIComponent(link.host))
    this.#show(this.openLinkTarget)
  }

  #show (section) {
    for (const target of [this.identifyTarget, this.scannerTarget, this.openLinkTarget]) {
      collapse(target === section ? 'show' : 'hide', target, 0)
    }
    window.scrollTo({ top: 0 })
  }

  #release () {
    window.cancelAnimationFrame(this.frame)
    this.stream?.getTracks().forEach((track) => track.stop())
    this.stream = null
    this.videoTarget.srcObject = null
  }
}
