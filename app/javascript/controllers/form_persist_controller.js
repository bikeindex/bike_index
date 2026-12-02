import { Controller } from '@hotwired/stimulus'
import { storage } from 'utils/storage'
import { collapse } from 'utils/collapse_utils'

/* global setTimeout, clearTimeout, Date, window, document, CustomEvent, Event, CSS */

// Connects to data-controller="form-persist"
// Mirrors form fields to localStorage so a draft survives page reloads —
// text fields by value, checkboxes/radios by checked state, and
// hotwire_combobox pairs (hidden value + display text) together.
// Wire data-action="input->form-persist#save change->form-persist#save
// hw-combobox:selection->form-persist#save submit->form-persist#clear".
// The storage key defaults to pathname + the form's action (see derivedKey);
// set data-form-persist-key-value only when that isn't unique per form. save-value writes the
// form as rendered, for a server that sent back what was submitted - submit cleared the draft.
// A restore that changed something is announced as form-persist:restored on window - one
// that found no draft announces nothing. A controller whose UI hangs off restored fields
// listens for it and reconciles in its own connect, since a lazily loaded module can
// arrive after the announcement.
// A scope target narrows the draft to the fields inside it. version-value ties the draft to
// the record version it was typed over, discarding it under any other. An unsaved target
// shows while the fields differ from what the server rendered, and revert puts them back.
// Writes are debounced (DEBOUNCE_MS) and a restored draft is discarded once
// older than TTL_MS.
const DEBOUNCE_MS = 400
const TTL_MS = 604800000 // 1 week

export default class extends Controller {
  static targets = ['scope', 'unsaved']
  static values = { key: String, save: Boolean, version: String }

  connect () {
    // Deferred so siblings connecting alongside this one hear the restore. A later one
    // won't, whatever the delay -- it reconciles in its own connect.
    this.restoreTimer = setTimeout(() => {
      this.restore()
      this.syncUnsaved()
      if (this.saveValue) this.write()
    }, 0)
    // Flush a pending debounced write before the page unloads, so quickly
    // typing then reloading doesn't drop the last keystrokes.
    this.boundFlush = this.flush.bind(this)
    window.addEventListener('pagehide', this.boundFlush)
  }

  // Flushed rather than dropped: a Turbo visit swaps the body without a pagehide, so
  // leaving mid-keystroke through a step's Back link would lose the last of what was
  // typed. clear() nulls the timer, so a submit still leaves nothing to write back
  disconnect () {
    this.flush()
    clearTimeout(this.restoreTimer)
    window.removeEventListener('pagehide', this.boundFlush)
  }

  // Debounced so a burst of keystrokes writes once, not per character.
  save () {
    clearTimeout(this.timer)
    this.timer = setTimeout(() => this.write(), DEBOUNCE_MS)
    this.syncUnsaved()
  }

  // Text is reverted through execCommand so undo brings the draft back - assigning value
  // empties the undo stack. Its input event queues a save, which clear() then cancels
  revert () {
    this.fields.filter((field) => this.changed(field)).forEach((field) => {
      if (field.type === 'checkbox' || field.type === 'radio') {
        field.checked = field.defaultChecked
      } else if (field.tagName === 'SELECT') {
        [...field.options].forEach((option) => { option.selected = option.defaultSelected })
      } else {
        field.focus()
        field.select()
        const command = field.defaultValue ? 'insertText' : 'delete'
        if (!document.execCommand(command, false, field.defaultValue)) field.value = field.defaultValue
      }
    })
    this.clear()
    this.syncUnsaved()
  }

  syncUnsaved () {
    if (this.hasUnsavedTarget) collapse(this.fields.some((field) => this.changed(field)) ? 'show' : 'hide', this.unsavedTarget)
  }

  changed (field) {
    if (field.type === 'checkbox' || field.type === 'radio') return field.checked !== field.defaultChecked
    if (field.tagName === 'SELECT') return [...field.options].some((option) => option.selected !== option.defaultSelected)
    return field.value !== field.defaultValue
  }

  flush () {
    if (this.timer) this.write()
  }

  // timer is nulled as well as cancelled: a pending write left behind would have
  // pagehide's flush put the draft straight back, and submitting mid-keystroke is
  // exactly when there's one pending
  clear () {
    clearTimeout(this.timer)
    this.timer = null
    storage.removeItem(this.storageKey)
  }

  // Without a version, stored values only fill fields the server rendered empty — a field the
  // server filled is at least as fresh as the draft. Checkboxes, selects and
  // comboboxes have no empty state to detect (they render with a default
  // selection), so the draft wins for them.
  restore () {
    const stored = this.read()
    const restoredFields = this.fields.filter((field) => this.restoreField(field, stored[field.name])).length
    const comboboxes = this.comboboxes.filter(({ hidden }) => stored[hidden.name] != null)
    comboboxes.forEach(({ hidden, display }) => {
      hidden.value = stored[hidden.name]
      display.value = stored[`${hidden.name}::display`] || stored[hidden.name]
    })
    // Controllers whose UI hangs off restored fields (collapsed rows, checkbox driven
    // sections) reconcile on this event. Only when there was a draft: announcing an
    // empty one has them collapse and disable fields under whatever is being typed.
    if (restoredFields || comboboxes.length) window.dispatchEvent(new CustomEvent('form-persist:restored'))
  }

  // Whether the draft carried this field, and it was this one's to take
  restoreField (field, value) {
    if (value == null) return false
    if (field.type === 'radio') {
      if (this.radioGroupChecked(field.name)) return false
      field.checked = field.value === value
    } else if (field.type === 'checkbox') {
      field.checked = value === true
    } else if (field.tagName === 'SELECT') {
      field.value = value
      // A select drives sibling fields (org--impound-update, address-group),
      // and assigning the value fires nothing - so say what a user pick says
      field.dispatchEvent(new Event('change', { bubbles: true }))
    } else {
      if (field.value && !this.versionValue) return false
      field.value = value
    }
    return true
  }

  write () {
    clearTimeout(this.timer)
    this.timer = null
    const data = {}
    this.fields.forEach((field) => {
      if (field.type === 'radio') {
        if (field.checked) data[field.name] = field.value
      } else if (field.type === 'checkbox') {
        data[field.name] = field.checked
      } else {
        data[field.name] = field.value
      }
    })
    this.comboboxes.forEach(({ hidden, display }) => {
      data[hidden.name] = hidden.value
      data[`${hidden.name}::display`] = display.value
    })
    storage.setItem(this.storageKey, JSON.stringify({ savedAt: Date.now(), version: this.versionValue, data }))
  }

  read () {
    try {
      const { savedAt, version, data } = JSON.parse(storage.getItem(this.storageKey)) || {}
      // ?? '' so a draft saved before versions existed still matches an unversioned form
      if (savedAt == null || Date.now() - savedAt > TTL_MS || (version ?? '') !== this.versionValue) {
        this.clear()
        return {}
      }
      return data || {}
    } catch {
      return {}
    }
  }

  radioGroupChecked (name) {
    return this.root.querySelector(`input[type=radio][name="${CSS.escape(name)}"]:checked`)
  }

  // Nameless fields would all share one key — hotwire_combobox renders two of
  // them per combobox (the display input and its small-viewport twin).
  get fields () {
    return [...this.root.querySelectorAll(
      'textarea, select, input:not([type=hidden]):not([type=file]):not([type=submit]):not([type=button])'
    )].filter((field) => field.name)
  }

  // hotwire_combobox splits each field into a nameless display input and a
  // hidden field carrying the real name/value — persist them as a pair.
  get comboboxes () {
    return [...this.root.querySelectorAll('fieldset.hw-combobox')].map((fieldset) => ({
      hidden: fieldset.querySelector('input[data-hw-combobox-target="hiddenField"]'),
      display: fieldset.querySelector('.hw-combobox__input')
    })).filter(({ hidden, display }) => hidden?.name && display)
  }

  get root () {
    return this.hasScopeTarget ? this.scopeTarget : this.element
  }

  get storageKey () {
    return `form-persist:${this.keyValue || this.derivedKey}`
  }

  // Fallback when no key-value is set: the form's action is resource-specific and
  // stable across reloads; pathname disambiguates forms that share an action.
  get derivedKey () {
    const action = this.element.getAttribute('action') || this.element.id || ''
    return `${window.location.pathname}${action}`
  }
}
