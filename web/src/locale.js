// UI strings with English defaults. The game client may ship a localized
// subtree together with the open message; any key missing from a translation
// falls back to these values so the panel never renders an empty label.

export const UI_DEFAULTS = {
  title: 'Vehicle Rentals',
  categories: {
    all: 'All vehicles',
    bikes: 'Bikes',
    motorcycles: 'Motorcycles',
    compacts: 'Compacts',
    sedans: 'Sedans',
    suvs: 'SUVs',
    sports: 'Sports',
    vans: 'Vans',
  },
  rent: 'Rent',
  renting: 'Renting…',
  ready: 'Ready to rent',
  next_rental: 'Next rental in',
  refund_hint: 'refunded when you bring it back',
  active_title: 'Active rental',
  active_hint: 'Renting another vehicle retires this one.',
  return_btn: 'Return vehicle',
  returning: 'Returning…',
  errors: {
    cooldown: 'You can only rent one vehicle per cooldown window',
    no_money: 'You cannot afford this rental',
    slow_down: 'Slow down…',
    too_far: 'You are too far from the rental lot',
    no_rental: 'You have no active rental',
    spawn_failed: 'No space to spawn the vehicle — you were refunded',
    bad_request: 'Something went wrong',
    generic: 'Something went wrong',
  },
}

function lookup(obj, path) {
  return path.split('.').reduce((node, key) => (node && typeof node === 'object' ? node[key] : undefined), obj)
}

/** Returns t(key): localized string, falling back to English, then the key. */
export function createT(overrides) {
  return (key) => {
    const o = overrides ? lookup(overrides, key) : undefined
    if (typeof o === 'string' && o !== '') return o
    const d = lookup(UI_DEFAULTS, key)
    return typeof d === 'string' ? d : key
  }
}
