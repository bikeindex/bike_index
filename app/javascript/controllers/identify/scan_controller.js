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
    const attempt = this.attempt = {}
    try {
      const [{ default: jsQR }, stream] = await Promise.all([
        import('jsqr'),
        navigator.mediaDevices.getUserMedia({ video: { facingMode: 'environment' }, audio: false })
      ])
      // Left before the camera answered
      if (attempt !== this.attempt) return stream.getTracks().forEach((track) => track.stop())

      this.stream = stream
      this.videoTarget.srcObject = stream
      await this.videoTarget.play()
      this.#scan(jsQR)
    } catch (error) {
      if (attempt !== this.attempt) return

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

  // Text that's no web address is ignored, and scanning goes on. Five decodes a second of a frame at most 640px
  // across reads a sticker as fast as a full-size frame every repaint, without heating the phone
  #scan (jsQR) {
    const canvas = document.createElement('canvas')
    const context = canvas.getContext('2d', { willReadFrequently: true })
    let decodedAt = 0
    const frame = (now) => {
      if (!this.stream) return

      const { videoWidth, videoHeight } = this.videoTarget
      if (videoWidth && now - decodedAt >= 200) {
        decodedAt = now
        const scale = Math.min(1, 640 / Math.max(videoWidth, videoHeight))
        const [width, height] = [Math.round(videoWidth * scale), Math.round(videoHeight * scale)]
        if (canvas.width !== width || canvas.height !== height) Object.assign(canvas, { width, height })
        context.drawImage(this.videoTarget, 0, 0, width, height)
        const code = jsQR(context.getImageData(0, 0, width, height).data, width, height, { inversionAttempts: 'dontInvert' })
        const link = code?.data && readQrLink(code.data, this.hostsValue)
        if (link) return this.#read(link)
      }
      this.frame = window.requestAnimationFrame(frame)
    }
    this.frame = window.requestAnimationFrame(frame)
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
    this.attempt = null
    window.cancelAnimationFrame(this.frame)
    this.stream?.getTracks().forEach((track) => track.stop())
    this.stream = null
    this.videoTarget.srcObject = null
  }
}
