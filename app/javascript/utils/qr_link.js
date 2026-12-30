// What a QR code's text is on /identify: a Bike Index sticker's code, by the paths BikesController#scanned answers on
// `hosts`, or else a web address to show before opening. Anything that isn't http or https is neither
const STICKER_PATHS = [/^\/(?:bikes\/scanned|stickers|s)\/([^/]+)\/?$/, /^\/bikes\/([^/]+)\/scanned\/?$/]

export function readQrLink (text, hosts) {
  let url
  try {
    url = new URL(String(text).trim())
  } catch {
    return null
  }
  if (!['http:', 'https:'].includes(url.protocol)) return null

  if (hosts.includes(url.host)) {
    const code = STICKER_PATHS.map((path) => url.pathname.match(path)?.[1]).find(Boolean) ??
      (url.pathname.replace(/\/$/, '') === '/bikes/scanned' ? url.searchParams.get('scanned_id') : null)
    if (code) return { sticker: decodeURIComponent(code) }
  }
  return { url: url.href, host: url.host }
}
