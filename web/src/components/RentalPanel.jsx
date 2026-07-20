import { useEffect, useMemo, useRef, useState } from 'react'
import { Icon, Card, PrimaryButton, OutlineButton } from './controls.jsx'

const CATEGORY_ICONS = {
  all: 'grid',
  bikes: 'bike',
  motorcycles: 'motorcycle',
  compacts: 'car',
  sedans: 'car',
  suvs: 'suv',
  sports: 'sports',
  vans: 'van',
}

function fmtTime(totalSeconds) {
  const s = Math.max(0, Math.floor(totalSeconds))
  const m = Math.floor(s / 60)
  const r = s % 60
  return `${String(m).padStart(2, '0')}:${String(r).padStart(2, '0')}`
}

/* Mantine NavLink: flat row, raised neutral background when active. */
function TabItem({ icon, label, count, active, onClick }) {
  return (
    <div
      onClick={onClick}
      className={`flex items-center gap-3 h-10 px-3 rounded-[8px] cursor-pointer transition-colors ${
        active ? 'bg-[#2c2e33] text-white' : 'text-[#909296] hover:bg-[#25262b] hover:text-[#c1c2c5]'
      }`}
    >
      <Icon name={icon} className="w-[18px] h-[18px] flex-shrink-0" strokeWidth={1.75} />
      <span className="text-[14px] font-medium flex-1 truncate">{label}</span>
      <span className={`text-[12px] tabular-nums ${active ? 'text-[#909296]' : 'text-[#5c5f66]'}`}>{count}</span>
    </div>
  )
}

function VehicleCard({ vehicle, currency, t, disabled, busy, onRent }) {
  return (
    <Card className="p-4 flex flex-col gap-3">
      <div className="flex items-start justify-between gap-3">
        <div className="flex flex-col min-w-0">
          <span className="text-[14px] font-semibold text-white leading-snug truncate">{vehicle.label}</span>
          <span className="text-[12px] text-[#909296] capitalize">{t(`categories.${vehicle.category}`)}</span>
        </div>
        <div className="flex h-9 w-9 items-center justify-center rounded-[8px] bg-[#141517] border border-[#2c2e33] text-[#c1c2c5] flex-shrink-0">
          <Icon name={CATEGORY_ICONS[vehicle.category] || 'car'} className="w-[18px] h-[18px]" strokeWidth={1.75} />
        </div>
      </div>
      <div className="flex items-center justify-between gap-3">
        <span className="text-[14px] font-semibold text-white tabular-nums">
          {currency}
          {vehicle.price}
        </span>
        <PrimaryButton small disabled={disabled} onClick={() => onRent(vehicle)}>
          {busy ? t('renting') : t('rent')}
          {!busy && <Icon name="key" className="w-3.5 h-3.5" strokeWidth={1.75} />}
        </PrimaryButton>
      </div>
    </Card>
  )
}

export default function RentalPanel({ data, t, onClose, onRent, onReturn }) {
  const { vehicles = [], currency = '$', refundPercent = 0 } = data

  // Category tabs derive from whatever the config offers.
  const categories = useMemo(() => {
    const seen = []
    for (const v of vehicles) {
      if (v.category && !seen.includes(v.category)) seen.push(v.category)
    }
    return ['all', ...seen]
  }, [vehicles])

  // Tab switching runs in two phases: the sidebar highlights the target
  // immediately, the old content plays its exit animation, then the content
  // swaps and plays the entrance (same pattern as the watermark editor).
  const [activeTab, setActiveTab] = useState('all')
  const [shownTab, setShownTab] = useState('all')
  const [tabAnim, setTabAnim] = useState('in')
  const targetRef = useRef('all')

  const switchTab = (id) => {
    if (id === targetRef.current) return
    targetRef.current = id
    setActiveTab(id)
    setTabAnim('out')
    setTimeout(() => {
      setShownTab(targetRef.current)
      setTabAnim('in')
    }, 140)
  }

  // Server-provided cooldown, ticked down locally for display only — the
  // server re-checks on every rent no matter what this shows.
  const [cooldownEnd, setCooldownEnd] = useState(() => Date.now() + (data.cooldownSeconds || 0) * 1000)
  const [now, setNow] = useState(Date.now())
  useEffect(() => {
    const id = setInterval(() => setNow(Date.now()), 500)
    return () => clearInterval(id)
  }, [])
  const remaining = Math.max(0, (cooldownEnd - now) / 1000)
  const onCooldown = remaining > 0

  const [activeRental, setActiveRental] = useState(data.activeRental || null)
  const [busyModel, setBusyModel] = useState(null) // model with a rent in flight
  const [returning, setReturning] = useState(false)
  const [error, setError] = useState(null)

  // Errors auto-clear so the footer never shows a stale message.
  useEffect(() => {
    if (!error) return
    const id = setTimeout(() => setError(null), 4000)
    return () => clearTimeout(id)
  }, [error])

  const shown = shownTab === 'all' ? vehicles : vehicles.filter((v) => v.category === shownTab)
  const countFor = (id) => (id === 'all' ? vehicles.length : vehicles.filter((v) => v.category === id).length)

  const rent = async (vehicle) => {
    if (busyModel || returning || onCooldown) return
    setError(null)
    setBusyModel(vehicle.model)
    const res = await onRent(vehicle.model)
    setBusyModel(null)
    if (!res || res.ok === false) {
      if (res?.cooldownSeconds) setCooldownEnd(Date.now() + res.cooldownSeconds * 1000)
      setError(t(`errors.${res?.error || 'generic'}`))
    }
    // On success the Lua client closes the panel and spawns the vehicle.
  }

  const returnVehicle = async () => {
    if (busyModel || returning || !activeRental) return
    setError(null)
    setReturning(true)
    const res = await onReturn(activeRental.plate)
    setReturning(false)
    if (res?.ok) {
      setActiveRental(null)
      if (typeof res.cooldownSeconds === 'number') setCooldownEnd(Date.now() + res.cooldownSeconds * 1000)
    } else {
      setError(t(`errors.${res?.error || 'generic'}`))
    }
  }

  return (
    <div className="pointer-events-auto absolute inset-0 flex items-center justify-center p-6">
      <div
        className="nex-panel-in relative w-[800px] max-w-full flex flex-col overflow-hidden rounded-[12px] border border-[#2c2e33] bg-[#1a1b1e] text-[#c1c2c5] shadow-[0_20px_60px_rgba(0,0,0,0.65)]"
        style={{ height: 'min(520px, 88vh)' }}
      >
        {/* Header */}
        <div className="flex items-center justify-between h-[56px] px-4 border-b border-[#2c2e33] bg-[#141517] flex-shrink-0">
          <div className="flex items-center gap-2.5">
            <div className="flex h-8 w-8 items-center justify-center rounded-[8px] bg-[#25262b] border border-[#373a40] text-white">
              <Icon name="car" className="w-[18px] h-[18px]" strokeWidth={1.75} />
            </div>
            <div className="flex flex-col leading-tight">
              <span className="text-[14px] font-semibold text-white whitespace-nowrap">{t('title')}</span>
              <span className="text-[11px] text-[#909296] whitespace-nowrap">{data.locationLabel}</span>
            </div>
          </div>
          <div
            onClick={onClose}
            className="flex h-8 w-8 items-center justify-center rounded-[8px] text-[#909296] cursor-pointer hover:bg-[#25262b] hover:text-white transition-colors"
          >
            <Icon name="close" className="w-4 h-4" />
          </div>
        </div>

        {/* Body */}
        <div className="flex flex-1 min-h-0">
          {/* Sidebar */}
          <div className="w-[212px] flex-shrink-0 flex flex-col border-r border-[#2c2e33] bg-[#141517] p-3">
            <div className="flex flex-col gap-1">
              {categories.map((id) => (
                <TabItem
                  key={id}
                  icon={CATEGORY_ICONS[id] || 'car'}
                  label={t(`categories.${id}`)}
                  count={countFor(id)}
                  active={activeTab === id}
                  onClick={() => switchTab(id)}
                />
              ))}
            </div>
          </div>

          {/* Content */}
          <div className="relative flex-1 flex flex-col min-w-0">
            <div
              key={shownTab}
              className={`${tabAnim === 'out' ? 'nex-tab-out' : 'nex-tab-in'} flex-1 overflow-y-auto [scrollbar-gutter:stable] px-5 pt-5 pb-4 flex flex-col gap-3 min-h-0`}
            >
              {activeRental && (
                <Card className="p-4 flex items-center justify-between gap-4 border-[#2c2e33] bg-[#141517]">
                  <div className="flex items-center gap-3 min-w-0">
                    <div className="flex h-9 w-9 items-center justify-center rounded-[8px] bg-[#25262b] border border-[#373a40] text-white flex-shrink-0">
                      <Icon name="key" className="w-[18px] h-[18px]" strokeWidth={1.75} />
                    </div>
                    <div className="flex flex-col min-w-0">
                      <span className="text-[13px] font-semibold text-white truncate">
                        {t('active_title')} — {activeRental.label}{' '}
                        <span className="text-[#909296] font-medium tabular-nums">({activeRental.plate})</span>
                      </span>
                      <span className="text-[12px] text-[#909296]">{t('active_hint')}</span>
                    </div>
                  </div>
                  <OutlineButton small disabled={returning} onClick={returnVehicle}>
                    {returning ? t('returning') : t('return_btn')}
                  </OutlineButton>
                </Card>
              )}

              <div className="grid grid-cols-2 gap-3">
                {shown.map((v) => (
                  <VehicleCard
                    key={v.model}
                    vehicle={v}
                    currency={currency}
                    t={t}
                    disabled={onCooldown || (busyModel !== null && busyModel !== v.model) || returning}
                    busy={busyModel === v.model}
                    onRent={rent}
                  />
                ))}
              </div>

              {refundPercent > 0 && (
                <p className="px-1 text-[12px] leading-relaxed text-[#909296]">
                  {refundPercent}% {t('refund_hint')}
                </p>
              )}
            </div>

            {/* Footer */}
            <div className="flex items-center justify-between gap-3 px-5 py-3.5 border-t border-[#2c2e33]">
              <div
                className={`inline-flex items-center gap-2 h-8 px-3 rounded-[8px] text-[13px] font-medium tabular-nums ${
                  onCooldown
                    ? 'bg-[#25262b] border border-[#373a40] text-white'
                    : 'text-[#909296]'
                }`}
              >
                <Icon name={onCooldown ? 'clock' : 'check'} className="w-4 h-4" strokeWidth={1.75} />
                {onCooldown ? `${t('next_rental')} ${fmtTime(remaining)}` : t('ready')}
              </div>
              {error && <span className="nex-fade-in text-[13px] font-medium text-white text-right">{error}</span>}
            </div>
          </div>
        </div>
      </div>
    </div>
  )
}
