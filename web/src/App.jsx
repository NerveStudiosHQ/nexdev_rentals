import { useEffect, useMemo, useState } from 'react'
import { createT } from './locale.js'
import { nui, isBrowser } from './nui.js'
import RentalPanel from './components/RentalPanel.jsx'

// Dev preview data so the panel is visible in a plain browser.
const MOCK_DATA = {
  location: 'city',
  locationLabel: 'Downtown Rentals',
  currency: '$',
  refundPercent: 25,
  cooldownSeconds: 0,
  cooldownTotal: 1800,
  activeRental: { model: 'blista', label: 'Blista', plate: 'RNT00112' },
  vehicles: [
    { model: 'bmx', label: 'BMX', category: 'bikes', price: 25 },
    { model: 'faggio', label: 'Faggio', category: 'motorcycles', price: 75 },
    { model: 'sanchez', label: 'Sanchez', category: 'motorcycles', price: 150 },
    { model: 'blista', label: 'Blista', category: 'compacts', price: 200 },
    { model: 'asea', label: 'Asea', category: 'sedans', price: 250 },
    { model: 'seminole', label: 'Seminole', category: 'suvs', price: 350 },
    { model: 'prairie', label: 'Prairie', category: 'sports', price: 450 },
    { model: 'rumpo', label: 'Rumpo', category: 'vans', price: 325 },
  ],
}

export default function App() {
  const [data, setData] = useState(isBrowser ? MOCK_DATA : null)
  const [uiLocale, setUiLocale] = useState(null)
  const t = useMemo(() => createT(uiLocale), [uiLocale])

  // ---- Messages from the Lua client ----
  useEffect(() => {
    const onMessage = (e) => {
      const d = e.data || {}
      switch (d.action) {
        case 'open':
          if (d.locale) setUiLocale(d.locale)
          setData(d.data || null)
          break
        case 'close':
          setData(null)
          break
        default:
          break
      }
    }
    window.addEventListener('message', onMessage)
    return () => window.removeEventListener('message', onMessage)
  }, [])

  // ---- ESC closes the panel ----
  useEffect(() => {
    const onKey = (e) => {
      if (e.key === 'Escape' && data) close()
    }
    window.addEventListener('keydown', onKey)
    return () => window.removeEventListener('keydown', onKey)
  })

  const close = () => {
    setData(null)
    nui('close')
  }

  // The Lua side answers with the server verdict; the panel disables its
  // buttons while a call is in flight so it cannot be spammed from the UI.
  const rent = (model) => nui('rent', { model })
  const returnVehicle = (plate) => nui('returnVehicle', { plate })

  return (
    <div className={`relative h-full w-full ${isBrowser ? 'browser-bg' : ''}`}>
      {data && (
        <RentalPanel data={data} t={t} onClose={close} onRent={rent} onReturn={returnVehicle} />
      )}
    </div>
  )
}
