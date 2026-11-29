import { html } from 'lit-html'
import { tooltip } from 'bikebook/templates/ui/tooltip'
import { array, blank, compact, join, present } from 'bikebook/templates/values'

// A colorway's swatch by its name, else its colors, with its code and colors a tooltip away. Without a code, Bike Index's
// swatches of its colors in its swatch's place, and no tooltip. A `photoless` one's swatch says it has no stock photo
export const colorway = (presenter, { name, color_code: hex, colors }, photoless = false) => {
  const label = name ?? join(array(colors), ', ')
  const swatches = blank(hex)
    ? array(colors).map((color) => presenter.paintSwatch(color))
    : [html`<span class="tw:inline-block tw:h-3 tw:w-3 tw:rounded-full tw:border tw:border-gray-300 tw:dark:border-gray-600"
      style=${`background-color: ${hex}`}></span>`]
  const named = join(compact([...swatches, label]))
  const shown = photoless
    ? tooltip({ content: html`<span class="tw:inline-flex tw:items-baseline tw:gap-1">${named}</span>`, body: html`No stock photo available for ${label}` })
    : named
  if (blank(hex)) return html`<span class="tw:inline-flex tw:items-baseline tw:gap-1">${shown}</span>`

  const lines = compact([html`Code: <code>${hex}</code>`, present(colors) ? join(['Colors: ', join(array(colors).map((color) => presenter.paintColor(color)), ', ')]) : null])
  return html`<span class="tw:inline-flex tw:items-baseline tw:gap-1">${shown}${tooltip({ body: join(lines.map((line) => html`<span class="tw:block">${line}</span>`)) })}</span>`
}

export const colorways = (presenter, each) => html`<div class="tw:flex tw:flex-wrap tw:items-baseline tw:gap-x-3 tw:gap-y-1 tw:text-xs tw:text-gray-600
  tw:dark:text-gray-400">${each.map((one) => colorway(presenter, one))}</div>`
