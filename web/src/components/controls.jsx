// Mantine-inspired dark primitives, shared style with nex_watermark.
// Strictly black and white: Mantine's dark gray scale with white as the
// only accent.
//   #1a1b1e body · #141517 dark.8 · #25262b dark.6 (surfaces/inputs)
//   #2c2e33 dark.5 (dividers/hover) · #373a40 dark.4 (borders)
//   #c1c2c5 text · #909296 dimmed · #ffffff accent

export function Icon({ name, className = 'w-4 h-4', strokeWidth = 2 }) {
  const paths = {
    close: <path d="M18 6 6 18M6 6l12 12" />,
    check: <path d="M20 6 9 17l-5-5" />,
    clock: (
      <>
        <circle cx="12" cy="12" r="9" />
        <path d="M12 7v5l3 2" />
      </>
    ),
    grid: (
      <>
        <rect x="3" y="3" width="7" height="7" rx="1.5" />
        <rect x="14" y="3" width="7" height="7" rx="1.5" />
        <rect x="3" y="14" width="7" height="7" rx="1.5" />
        <rect x="14" y="14" width="7" height="7" rx="1.5" />
      </>
    ),
    car: (
      <>
        <path d="M5 11l1.7-4.2A2 2 0 0 1 8.6 5.5h6.8a2 2 0 0 1 1.9 1.3L19 11" />
        <path d="M4 11h16a1 1 0 0 1 1 1v4a1 1 0 0 1-1 1h-1M3 12v4a1 1 0 0 0 1 1h1" />
        <circle cx="7.5" cy="16.5" r="1.8" />
        <circle cx="16.5" cy="16.5" r="1.8" />
      </>
    ),
    bike: (
      <>
        <circle cx="6" cy="16" r="3.5" />
        <circle cx="18" cy="16" r="3.5" />
        <path d="M6 16l3.5-7h5L18 16M9.5 9h-2M12 16l2.5-7" />
      </>
    ),
    motorcycle: (
      <>
        <circle cx="5.5" cy="16.5" r="3" />
        <circle cx="18.5" cy="16.5" r="3" />
        <path d="M5.5 16.5 9 10h3l2 3.5h2.5l2 3M9 10 7.5 7.5H5.5M12 10l-1.5-2.5h2.5" />
      </>
    ),
    van: (
      <>
        <path d="M2 7h12v9H2zM14 9h4.5L21 12.5V16h-7" />
        <circle cx="6" cy="17" r="1.8" />
        <circle cx="17" cy="17" r="1.8" />
      </>
    ),
    suv: (
      <>
        <path d="M3 11l1.5-4A2 2 0 0 1 6.4 5.7H15l3.5 5.3" />
        <path d="M3 11h17a1 1 0 0 1 1 1v3.5a1 1 0 0 1-1 1h-1.2M3 11v5.5h2.2" />
        <circle cx="7.5" cy="16.5" r="2" />
        <circle cx="16.5" cy="16.5" r="2" />
      </>
    ),
    sports: (
      <>
        <path d="M2.5 13l3-3.5a3 3 0 0 1 2.3-1h6.4a3 3 0 0 1 2 .8L19 12h1.5a1 1 0 0 1 1 1v2a1 1 0 0 1-1 1h-1M2.5 13v2a1 1 0 0 0 1 1h1.3" />
        <circle cx="7" cy="16" r="1.8" />
        <circle cx="17" cy="16" r="1.8" />
      </>
    ),
    key: (
      <>
        <circle cx="7.5" cy="15.5" r="4" />
        <path d="M10.5 12.5 20 3M15 8l3 3M17.5 5.5l2.5 2.5" />
      </>
    ),
  }
  return (
    <svg
      viewBox="0 0 24 24"
      fill="none"
      stroke="currentColor"
      strokeWidth={strokeWidth}
      strokeLinecap="round"
      strokeLinejoin="round"
      className={className}
    >
      {paths[name] ?? paths.car}
    </svg>
  )
}

/** Mantine filled button (white). */
export function PrimaryButton({ children, onClick, small, disabled, className = '' }) {
  return (
    <div
      onClick={disabled ? undefined : onClick}
      className={`${small ? 'h-8 px-3.5 text-[13px]' : 'h-9 px-[18px] text-[14px]'} inline-flex items-center justify-center gap-2 bg-white text-black rounded-[8px] font-semibold cursor-pointer whitespace-nowrap hover:bg-white/[0.85] transition-colors ${
        disabled ? 'opacity-40 pointer-events-none' : ''
      } ${className}`}
    >
      {children}
    </div>
  )
}

/** Mantine default variant (dark surface + border); muted = subtle variant. */
export function OutlineButton({ children, onClick, muted, small, disabled, className = '' }) {
  return (
    <div
      onClick={disabled ? undefined : onClick}
      className={`${small ? 'h-8 px-3.5 text-[13px]' : 'h-9 px-[18px] text-[14px]'} inline-flex items-center justify-center gap-2 rounded-[8px] font-medium cursor-pointer whitespace-nowrap transition-colors ${
        muted
          ? 'text-[#909296] hover:bg-[#25262b] hover:text-[#c1c2c5]'
          : 'bg-[#25262b] border border-[#373a40] text-[#c1c2c5] hover:bg-[#2c2e33] hover:text-white'
      } ${disabled ? 'opacity-40 pointer-events-none' : ''} ${className}`}
    >
      {children}
    </div>
  )
}

/** Paper: bordered dark surface. */
export function Card({ children, className = '' }) {
  return (
    <div className={`rounded-[8px] border border-[#373a40] bg-[#25262b] ${className}`}>
      {children}
    </div>
  )
}
