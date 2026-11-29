// Searches the published catalog off the main thread, by the rules the catalog's own search follows
/* global self */

const FORMAT = 6

let models = []
let byId = new Map()
let bases = new Map()
let classifications = {}
let activities = []
let manifest = null
let base = null
let last = null
let rules = null
let similarityUrl = null
let similarity = null
let comparison = null
let lastSimilar = null
let opened = null
let republished = null
let started = null
let comparisonFetch = null
const blocks = new Map()
const orders = new Map()
const sold = new Map()

// A stalled download never fails on its own. The wait restarts with each part, as the index takes most of a minute on 3G
const STALL_TIMEOUT = 30000

const fetchJson = async (url, init) => {
  const stalled = new AbortController()
  let timeout
  const waiting = () => {
    clearTimeout(timeout)
    timeout = setTimeout(() => stalled.abort(), STALL_TIMEOUT)
  }
  waiting()
  try {
    const response = await fetch(url, { ...init, signal: stalled.signal })
    if (!response.ok) throw Object.assign(new Error(`${url} answered ${response.status}`), { status: response.status })
    return await new Response(response.body.pipeThrough(new TransformStream({
      transform: (chunk, stream) => {
        waiting()
        stream.enqueue(chunk)
      }
    }))).json()
  } finally {
    clearTimeout(timeout)
  }
}

const list = (value) => (value ?? '').split(',').filter(Boolean)
const path = (id) => id.replace(/^m\//, '')
const blockKey = (id) => path(id).split('/').slice(0, 2).join('/')

// "California Moped", which its name leaves off the state of, and a group has none; "US Class 3 e-bike"
const classified = ({ e_vehicle_classifications: records }, jurisdictions) => Object.fromEntries(Object.entries(records).map(([id, record]) => {
  const code = record.jurisdiction
  const state = code?.startsWith('US-') && (jurisdictions[code] ?? code)
  const label = [state || code, record.name].filter(Boolean).join(' ')
  // "Alabama (AL)", "United States"
  const jurisdictionName = state ? `${state} (${code.slice(3)})` : code && (jurisdictions[code] ?? code)
  return [id, { ...record, label, jurisdiction_name: jurisdictionName, title: /^Class \d+$/.test(record.name) ? `${label} e-bike` : label }]
}))

// What picked vehicles render from, which needs nothing of the index: the blocks `ids` are in and the vocabulary
function start ({ manifestUrl, ids, jurisdictions, riders, comparing }) {
  opened = fetchJson(manifestUrl).then((published) => {
    if (published.format !== FORMAT) throw new Error(`catalog format ${published.format} isn't ${FORMAT}`)

    manifest = published
    base = new URL(manifestUrl, self.location)
    ids.map(blockKey).filter((key) => manifest.blocks[key]).forEach((key) => block(key).catch(() => {}))
  })
  started = opened.then(() => fetchJson(new URL(manifest.vocabulary, base)))
    .then((vocabulary) => ({ vocabulary: { ...vocabulary, names: { ...vocabulary.names, target_riders: { ...riders, ...vocabulary.names.target_riders } }, e_vehicle_classifications: classified(vocabulary, jurisdictions) } }))
  if (comparing) fetchComparison()
  return started
}

// After `start`, whose manifest and files it waits on
async function load ({ rulesUrl, similarityUrl: similarityModule }) {
  similarityUrl = similarityModule
  const [index, { vocabulary }, featuredRules] = await Promise.all([opened.then(() => fetchJson(new URL(manifest.index, base))), started, import(rulesUrl)])
  rules = featuredRules
  const currentYear = new Date().getFullYear()
  const activityNames = vocabulary.names.primary_activity ?? {}
  const typeNames = Object.fromEntries(index.vehicle_types.map(({ slug, name }) => [slug, name]))
  activities = index.primary_activities
  models = index.models.map((model, position) => ({
    ...model,
    position,
    // an extension at its own path, or the whole URL of a photo it shares with another model
    stock_photo: model.photo && (model.photo.includes('://') ? model.photo : `${index.stock_photos}/${path(model.id)}.${model.photo}`),
    activity_name: activityNames[model.primary_activity],
    type_name: typeNames[model.vehicle_type],
    // by its maker, as makers share names, and its first word where it has no group
    group_key: `${model.manufacturer}/${model.model_group ?? model.model.split(' ')[0]}`,
    searchText: `${model.display}\n${model.id}`.toLowerCase(),
    // a current model's first year where it's sold ahead of the calendar
    sortYear: model.final_year ?? Math.max(model.first_year, currentYear),
    // drawn per worker, which each page load starts, and again by `rotate`, so a reload features others and the page's
    // own changes the same
    chance: Math.random()
  }))
  // a market variant is its base's row under its own id and markets
  const variants = models.flatMap((model) => model.variants.map(({ id, markets }) => [{ ...model, id, markets, variants: [] }, model]))
  bases = new Map(variants.map(([variant, model]) => [variant.id, model]))
  byId = new Map([...models, ...variants.map(([variant]) => variant)].map((model) => [model.id, model]))
  // the index labels the out of class markers, which the vocabulary has no record of: "Out of class in California"
  const labels = Object.entries(index.filter_options.e_vehicle_classification).map(([id, label]) => [id, { label, title: label, marker: true }])
  classifications = { ...Object.fromEntries(labels), ...vocabulary.e_vehicle_classifications }
  return { vocabulary: { ...vocabulary, e_vehicle_classifications: classifications }, options: options(index, vocabulary.names) }
}

const fetchComparison = () => (comparisonFetch ??= opened.then(() => manifest.comparison && fetchJson(new URL(manifest.comparison, base))).catch(() => null))

// The comparison, once the index, whose order it's in, has loaded, for its frame materials as well as how alike models are;
// without it neither is offered. Fetched when it's asked for, leaving the index the connection, unless `start` is told the
// page is of what it adds
async function compare () {
  comparison = await fetchComparison()
  if (!comparison) return { comparable: false, frameMaterials: [] }

  last = null
  return { comparable: true, frameMaterials: named('frame_material', 'frame.material', (await started).vocabulary.names) }
}

// a model's riders as a single choice: "kid,woman" is the kids' women's models alone
const ridersOf = ({ target_riders: riders }) => (riders ?? []).join(',')

const counted = (name, choices) => choices.map(([value, display]) => ({ value, display, count: models.filter(filter({ [name]: value })).length }))

// by the vocabulary, as the index offers no choices of these
const named = (name, vocabulary, names) => counted(name, Object.entries(names[vocabulary] ?? {})).filter(({ count }) => count)

// Each filter's choices, with how many models choosing it alone matches. Propulsion's checkboxes show no counts
function options ({ manufacturers, vehicle_types: vehicleTypes, filter_options: { electric, e_vehicle_classification: classification, market, ...filterOptions } }, names) {
  const sellers = new Set(models.flatMap(marketsOf))
  const perManufacturer = models.reduce((counts, { manufacturer }) => counts.set(manufacturer, (counts.get(manufacturer) ?? 0) + 1), new Map())
  return {
    primary_activity: counted('primary_activity', activities.map(({ slug, name }) => [slug, name])),
    manufacturer: Object.entries(manufacturers).filter(([slug]) => perManufacturer.has(slug)).sort(([, a], [, b]) => a.localeCompare(b))
      .map(([value, display]) => ({ value, display, count: perManufacturer.get(value) })),
    vehicle_type: counted('vehicle_type', vehicleTypes.map(({ slug, name }) => [slug, name])),
    // "Canada (CA)", as UI::Forms::ComboboxState shows a state; only those with models sold there, as most have none
    market: Object.entries(market).sort(([, a], [, b]) => a.localeCompare(b)).filter(([value]) => sellers.has(value))
      .map(([value, display]) => ({ value, name: display, display: `${display} (${value})` })),
    ...Object.fromEntries(Object.entries(filterOptions).map(([name, labels]) => [name, counted(name, Object.entries(labels))])),
    handlebar_type: named('handlebar_type', 'handlebar_type', names),
    target_riders: counted('target_riders', [...new Set(models.map(ridersOf).filter(Boolean))]
      .map((value) => [value, value.split(',').map((rider) => names.target_riders[rider] ?? rider).join(' & ')]))
      .sort((a, b) => b.count - a.count),
    frame_material: []
  }
}

const withYearRecords = (vehicle) => vehicle.years
  ? { ...vehicle, years: Object.entries(vehicle.years).map(([year, record]) => ({ year: Number(year), ...record })).sort((a, b) => b.year - a.year) }
  : vehicle

// A failed fetch is forgotten, so the next ask tries again
const block = (key) => {
  if (!blocks.has(key)) {
    blocks.set(key, blockFile(key).then(({ models }) => Object.fromEntries(Object.entries(models).map(([id, data]) => [id, withYearRecords(data)])), (error) => {
      blocks.delete(key)
      throw error
    }))
  }
  return blocks.get(key)
}

// A publish deletes the blocks it renames, which a manifest read before it still names
const blockFile = (key) => {
  const file = manifest.blocks[key]
  return fetchJson(new URL(file, base)).catch(async (error) => {
    if (error.status !== 404) throw error

    if (manifest.blocks[key] === file) manifest = await (republished ??= fetchJson(base, { cache: 'no-cache' }).finally(() => { republished = null }))
    const renamed = manifest.blocks[key]
    if (!renamed || renamed === file) throw error
    return fetchJson(new URL(renamed, base))
  })
}

const blockData = async (id) => manifest.blocks[blockKey(id)] && (await block(blockKey(id)))[id]

// A block leaves out the markets of a model sold in its maker's primary market alone, which the index resolves. Its final
// year says whether it's current, which a market variant's row, its base's, doesn't. `outsideMarket` where it isn't sold
// in `market`, blank for any
async function vehicles ({ ids, market }) {
  const found = await Promise.all(ids.map(async (value) => {
    const data = await blockData(value)
    const model = byId.get(value)
    return {
      value,
      display: model?.display,
      data: data && { ...data, markets: data.markets ?? model?.markets },
      outsideMarket: Boolean(market) && !model?.markets.includes(market),
      current: Boolean(model) && data?.final_year == null
    }
  }))
  return found.filter(({ data }) => data)
}

// Imported once something asks how alike models are. Null without a comparison, or one in a format the scorer doesn't know
const scorer = () => {
  similarity ??= import(similarityUrl).then(({ scorer }) => comparison && scorer(models, comparison, activities), (error) => {
    similarity = null
    throw error
  })
  return similarity
}

// the last scoring kept, as the page asks again on each render while the section is open. Of the models the search's
// `filters` leave, of the model's own propulsion and vehicle type where they pick none
async function similar ({ model, settings, filters: { sort, year_dir: yearDir, price_dir: priceDir, ...filters } }) {
  const score = await scorer()
  const key = JSON.stringify({ model, settings, filters })
  if (lastSimilar?.key !== key) {
    const own = baseOf(model)
    const matches = filter({ ...filters, electric: filters.electric || (own?.electric ? '1' : '0'), vehicle_type: filters.vehicle_type || own?.vehicle_type })
    // current as `vehicles` says
    const includeNotCurrent = settings.includeNotCurrent ?? (await blockData(model))?.final_year != null
    const result = own && score?.(own.id, { ...settings, includeNotCurrent }, matches)
    lastSimilar = { key, result: result ? { ...result, models: result.models.map((each) => soldIn(each, filters.market)) } : null }
  }
  return lastSimilar.result
}

function displays ({ ids }) {
  return ids.map((id) => byId.get(id)?.display ?? null)
}

function search ({ params, page, perPage }) {
  const key = JSON.stringify(params)
  if (last?.key !== key) last = { key, ...matching(params) }

  const start = page * perPage
  return {
    total: last.matches.length,
    filteredCount: last.filteredCount,
    unfiltered: last.unfiltered,
    models: last.matches.slice(start, start + perPage),
    nextPage: last.matches.length > start + perPage ? page + 1 : null
  }
}

// A model's exact id finds it though the filters leave it out, which `unfiltered` says
function matching (params) {
  const passes = filter(params)
  const filtered = sorted(params).filter(passes)
  const needle = (params.q ?? '').trim().toLowerCase()
  // a citation key's market is upper case: m/specialized/2025/haul-st@CA
  const exact = needle.startsWith('m/') && byId.get(needle.replace(/@[a-z]+$/, (market) => market.toUpperCase()))
  const words = needle.split(/\s+/).filter(Boolean)
  const found = exact ? [exact] : filtered.filter(({ searchText }) => words.every((word) => searchText.includes(word))).map((model) => soldIn(model, params.market))
  const whole = ({ searchText }) => searchText.includes(needle)
  const matches = needle ? [...found.filter(whole), ...found.filter((model) => !whole(model))] : found
  // by its own markets rather than its variants'
  return { filteredCount: filtered.length, matches, unfiltered: Boolean(exact) && matches.length > 0 && !passes({ ...exact, variants: [] }) }
}

// The `count` of models the filters leave, and featured_rules' `COUNT` of them, by its rules, the models tying on them
// by `chance`, shown cheapest first unless the reader picked a sort, and whether a rotation could pick others.
// `legalClasses` are the e-bike classes legal where the visitor is, by which every e-bike is legal where there are none
function featured ({ params, legalClasses }) {
  const { COUNT, requirements, preferences, quotas, maximums } = rules
  const legalEbike = (model) => !legalClasses.length || legalClasses.some((propulsion) => propelled(model, propulsion, params.jurisdiction))
  const filtered = models.filter(filter(params))
  const candidates = relaxed(filtered, requirements.map((requirement) => (model) => requirement(model, { legalEbike, params })), COUNT)
    .toSorted((a, b) => a.chance - b.chance)
  const count = Math.min(COUNT, candidates.length)
  // a share's models and the others each at least their part of the picks
  const minimums = quotas.flatMap(({ matches, share, minimum = Math.round(count * share) }) => share == null
    ? [{ matches, minimum }]
    : [{ matches, minimum }, { matches: (model) => !matches(model), minimum: count - minimum }])
  // each candidate's quota matches, and the different ones among them, which bound the ranks any can reach
  const matched = new Map(candidates.map((model) => [model, quotas.map(({ matches }) => matches(model))]))
  const kinds = [...new Map([...matched.values()].map((each) => [each.join(), each])).values()]
  const picked = []
  while (picked.length < count) {
    const capped = maximums.reduce((models, { matches, maximum }) => picked.filter(matches).length < maximum
      ? models
      : narrow(models, (model) => !matches(model)), candidates.filter((model) => !picked.includes(model)))
    const pool = minimums.reduce((models, { matches, minimum }) => minimum - picked.filter(matches).length >= count - picked.length
      ? narrow(models, matches)
      : models, capped)
    // a share's models while the picks fall short of it and the others while they're over, a minimum's until it's met.
    // A quota met ranks every model alike
    const behind = quotas.map(({ matches, share, minimum }) => (share == null ? minimum : share * picked.length) - picked.filter(matches).length)
    const helps = (matching) => quotas.map(({ share }, index) => share == null
      ? behind[index] <= 0 || matching[index]
      : behind[index] === 0 || (behind[index] > 0) === matching[index])
    const ranks = (model) => [...preferences.map((prefers) => prefers(model, { picked })), ...helps(matched.get(model))]
    // no model outranks one reaching the ranks a model with every preference would
    const ceiling = kinds.map((each) => [...preferences.map(() => true), ...helps(each)]).reduce((top, each) => outranks(each, top) ? each : top)
    let best = null
    for (const model of pool) {
      const modelRanks = ranks(model)
      if (!best || outranks(modelRanks, best.ranks)) best = { model, ranks: modelRanks }
      if (!outranks(ceiling, modelRanks)) break
    }
    picked.push(best.model)
  }
  const shown = params.sort || params.year_dir || params.price_dir ? params : { sort: 'price' }
  const featured = sorted(shown).filter((model) => picked.includes(model)).map((model) => soldIn(model, params.market))
  return { count: filtered.length, featured, rotatable: candidates.length > COUNT }
}

// featured's picks drawn afresh, as a reload would
function rotate () {
  for (const model of models) model.chance = Math.random()
}

// The models of the `model` id's group by year, newest first, each under the newest it's sold in - so each once, and a
// current one in this year. Those `market` leaves out by its `scope`, as a search would, but the model itself
function group ({ model: id, market, scope }) {
  const model = baseOf(id)
  if (!model?.model_group) return null

  const years = new Map()
  for (const each of sorted({}).filter((each) => each.manufacturer === model.manufacturer && each.model_group === model.model_group && each.first_year &&
    (each === model || !market || inMarket(each, market, scope)))) {
    years.set(each.sortYear, [...(years.get(each.sortYear) ?? []), soldIn(each, market)])
  }
  return {
    name: model.model_group,
    manufacturer: model.manufacturer_name,
    years: [...years].sort(([a], [b]) => b - a).map(([year, models]) => ({ year, models }))
  }
}

// The `models` passing every one of `requirements`, or where they're fewer than `count`, those passing all but the fewest
// that reach it, the last listed relaxed first. Short of it either way, those relaxing them leaves the most of
const relaxed = (models, requirements, count) => {
  const failed = models.map((model) => requirements.reduce((bits, passes, index) => passes(model) ? bits : bits | 1 << index, 0))
  // tallied by which requirements they fail, as there are far fewer of those than models
  const tally = [...Map.groupBy(failed, (bits) => bits)]
  const keeps = (bits) => tally.reduce((sum, [fails, each]) => fails & ~bits ? sum : sum + each.length, 0)
  const size = (bits) => bits.toString(2).replaceAll('0', '').length
  const subsets = [...Array(2 ** requirements.length).keys()].sort((a, b) => size(a) - size(b) || b - a)
  const best = subsets.find((bits) => keeps(bits) >= count) ?? subsets.reduce((most, bits) => keeps(bits) > keeps(most) ? bits : most)
  return models.filter((_, index) => !(failed[index] & ~best))
}

// `models` that `keep` keeps, unless that's none
const narrow = (models, keep) => (kept => kept.length ? kept : models)(models.filter(keep))

// Whether `a` wins at the first rank the two differ at
const outranks = (a, b) => {
  const index = a.findIndex((value, each) => value !== b[each])
  return index !== -1 && a[index]
}

// Newest and cheapest first unless asked otherwise, by year then price unless `sort` puts price first, the unpriced last
// either way. Kept per order, so a query only has to filter
function sorted ({ sort, year_dir: yearDir, price_dir: priceDir }) {
  const key = `${sort}/${yearDir}/${priceDir}`
  if (!orders.has(key)) {
    const byYear = (a, b) => (yearDir === 'asc' ? 1 : -1) * (a.sortYear - b.sortYear)
    const byPrice = (a, b) => (a.msrp_cents == null) - (b.msrp_cents == null) || (priceDir === 'desc' ? -1 : 1) * (a.msrp_cents - b.msrp_cents)
    const [first, second] = sort === 'price' ? [byPrice, byYear] : [byYear, byPrice]
    orders.set(key, [...models].sort((a, b) => first(a, b) || second(a, b) || (a.id < b.id ? -1 : 1)))
  }
  return orders.get(key)
}

// the manufacturers with models sold in `market`
const sellingIn = (market) => {
  if (!sold.has(market)) sold.set(market, new Set(models.filter((model) => marketsOf(model).includes(market)).map(({ manufacturer }) => manufacturer)))
  return sold.get(market)
}

// Its own models alone `only`, or every one for `any`. Preferring it, the default, adds the models sold elsewhere but
// for e-vehicles, which its own laws class, and the makers it sells any of
const inMarket = (model, market, scope) => scope === 'any' || marketsOf(model).includes(market) ||
  (scope !== 'only' && !model.electric && !sellingIn(market).has(model.manufacturer))

const baseOf = (id) => bases.get(id) ?? byId.get(id)

// its own and its market variants'
const marketsOf = (model) => [...model.markets, ...model.variants.flatMap(({ markets }) => markets)]

// The model's market variant sold in `market`, where it has one
const soldIn = (model, market) => {
  const variant = market && model.variants.find(({ markets }) => markets.includes(market))
  return variant ? byId.get(variant.id) : model
}

// A family matches its flavors; slugs naming no activity filter nothing
function filter (params) {
  const chosen = list(params.primary_activity)
  const allowed = new Set(activities.filter(({ slug, family }) => chosen.includes(slug) || chosen.includes(family)).map(({ slug }) => slug))
  const manufacturers = list(params.manufacturer)
  // checked classes are the e-vehicles wanted, which the e-Vehicle (motorized) they check would widen to all of them
  const electric = list(params.electric)
  const classes = electric.filter((value) => value !== '0' && value !== '1')
  const propulsions = classes.length ? classes : electric
  const types = list(params.vehicle_type)
  const [yearMin, yearMax, priceMin, priceMax] = ['year_min', 'year_max', 'price_min', 'price_max']
    .map((name) => params[name] ? parseInt(params[name], 10) || 0 : null)

  return (model) =>
    (allowed.size === 0 || allowed.has(model.primary_activity)) &&
    (manufacturers.length === 0 || manufacturers.includes(model.manufacturer)) &&
    (propulsions.length === 0 || propulsions.some((propulsion) => propelled(model, propulsion, params.jurisdiction))) &&
    (!params.suspension || (params.suspension === 'has' ? model.suspension !== 'rigid' : model.suspension === params.suspension)) &&
    (types.length === 0 || types.includes(model.vehicle_type)) &&
    (!params.model_configuration || model.model_configuration === params.model_configuration) &&
    (!params.handlebar_type || model.handlebar_type === params.handlebar_type) &&
    (!params.target_riders || ridersOf(model) === params.target_riders) &&
    (!params.frame_material || comparison?.fields.frame_material?.[model.position] === params.frame_material) &&
    (!params.market || inMarket(model, params.market, params.market_scope)) &&
    (yearMin == null || model.sortYear >= yearMin) &&
    (yearMax == null || (model.first_year ?? 0) <= yearMax) &&
    ((priceMin == null && priceMax == null) || (model.msrp_cents > 0 &&
      (priceMin == null || model.msrp_cents >= priceMin * 100) && (priceMax == null || model.msrp_cents <= priceMax * 100)))
}

// evc/out-of-class is the catalog's own marker, as a model with no classified mode is unknown rather than out of class,
// and evc/out-of-class/us/ca its marker for one in no class in that state alone, where it's out of class rather than the US
// classes it carries. A state's class matches the models carrying its groups
function propelled ({ electric, e_vehicle_classifications: carried = [] }, propulsion, jurisdiction) {
  if (propulsion === '0' || propulsion === '1') return electric === (propulsion === '1')
  const id = propulsion.replace(/^class-/, 'evc/us/class-')
  if (/^evc\/(out-of-class|us\/class-\d)$/.test(id) && carried.includes(`evc/out-of-class/us/${jurisdiction?.toLowerCase()}`)) return id === 'evc/out-of-class'
  return [id, ...(classifications[id]?.groups ?? [])].some((classification) => carried.includes(classification))
}

self.onmessage = async ({ data: { id, type, ...args } }) => {
  try {
    self.postMessage({ id, result: await { start, load, comparison: compare, search, featured, rotate, group, vehicles, displays, similar }[type](args) })
  } catch (error) {
    self.postMessage({ id, error: error.message })
  }
}
