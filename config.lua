Config = {}

-- ═══════════════════════════════════════════════════════════════════════════
-- FRAMEWORK
-- ═══════════════════════════════════════════════════════════════════════════
-- 'auto' detects qbx_core > qb-core > es_extended at runtime.
Config.Framework = 'auto' -- 'auto' | 'esx' | 'qb' | 'qbx'

Config.Debug = false

-- ═══════════════════════════════════════════════════════════════════════════
-- RENTAL RULES (all enforced SERVER SIDE)
-- ═══════════════════════════════════════════════════════════════════════════
Config.Rental = {
    -- One rental per player per this many minutes. Tracked by framework
    -- identifier and persisted to KVP, so reconnecting or restarting the
    -- resource does not reset it.
    CooldownMinutes = 30,

    -- Account money is taken from: 'cash' | 'bank'. If TryBankFallback is
    -- true and cash is short, bank is tried next.
    PayFrom         = 'cash',
    TryBankFallback = true,

    -- Percent of the rental price refunded when the vehicle is returned at
    -- the rental lot (0 disables refunds).
    RefundPercent   = 25,

    -- Delete a player's active rental vehicle when they disconnect.
    DeleteOnDrop    = true,

    -- Max distance (m) from the rental ped for renting / returning.
    InteractRadius  = 20.0,
    ReturnRadius    = 40.0,

    -- Put the player in the driver seat after spawning.
    WarpIntoVehicle = true,
}

Config.CurrencySymbol = '$'

-- ═══════════════════════════════════════════════════════════════════════════
-- VEHICLE CATALOG
-- ═══════════════════════════════════════════════════════════════════════════
-- category is free-form; the UI groups by it (known icons: bikes,
-- motorcycles, compacts, sedans, suvs, sports, vans — anything else gets a
-- generic car icon).
Config.Vehicles = {
    { model = 'bmx',       label = 'BMX',            category = 'bikes',       price = 25  },
    { model = 'cruiser',   label = 'Cruiser',        category = 'bikes',       price = 25  },
    { model = 'faggio',    label = 'Faggio',         category = 'motorcycles', price = 75  },
    { model = 'sanchez',   label = 'Sanchez',        category = 'motorcycles', price = 150 },
    { model = 'blista',    label = 'Blista',         category = 'compacts',    price = 200 },
    { model = 'issi2',     label = 'Issi',           category = 'compacts',    price = 200 },
    { model = 'asea',      label = 'Asea',           category = 'sedans',      price = 250 },
    { model = 'fugitive',  label = 'Fugitive',       category = 'sedans',      price = 300 },
    { model = 'minivan',   label = 'Minivan',        category = 'vans',        price = 275 },
    { model = 'rumpo',     label = 'Rumpo',          category = 'vans',        price = 325 },
    { model = 'seminole',  label = 'Seminole',       category = 'suvs',        price = 350 },
    { model = 'prairie',   label = 'Prairie',        category = 'sports',      price = 450 },
}

-- ═══════════════════════════════════════════════════════════════════════════
-- RENTAL LOCATIONS
-- ═══════════════════════════════════════════════════════════════════════════
-- vehicles: list of models offered at this lot; omit to offer the full
-- catalog. spawns: checked in order, first unobstructed spot is used.
Config.Locations = {
    {
        id    = 'city',
        label = 'Downtown Rentals',
        ped   = { model = 's_m_m_gentransport', coords = vector4(215.83, -810.05, 30.73, 248.19) },
        blip  = { sprite = 227, color = 3, scale = 0.7 },
        spawns = {
            vector4(222.06, -800.16, 30.63, 247.9),
            vector4(224.5, -793.77, 30.61, 249.34),
            vector4(227.11, -786.83, 30.55, 250.0),
        },
    },
    {
        id    = 'airport',
        label = 'Airport Rentals',
        ped   = { model = 's_m_m_gentransport', coords = vector4(-1034.67, -2733.5, 20.17, 331.11) },
        blip  = { sprite = 227, color = 3, scale = 0.7 },
        spawns = {
            vector4(-1024.24, -2730.51, 20.07, 240.0),
            vector4(-1021.15, -2725.51, 20.07, 240.0),
            vector4(-1018.05, -2720.32, 20.07, 240.0),
        },
    },
}

-- ═══════════════════════════════════════════════════════════════════════════
-- INTEGRATION HOOKS (run CLIENT SIDE after the vehicle spawns)
-- ═══════════════════════════════════════════════════════════════════════════
Config.GiveKeys = function(vehicle, plate, model)
    if GetResourceState('qb-vehiclekeys') == 'started' then
        TriggerEvent('vehiclekeys:client:SetOwner', plate)
    elseif GetResourceState('qbx_vehiclekeys') == 'started' then
        TriggerEvent('vehiclekeys:client:SetOwner', plate)
    elseif GetResourceState('qs-vehiclekeys') == 'started' then
        exports['qs-vehiclekeys']:GiveKeys(plate, model, true)
    elseif GetResourceState('wasabi_carlock') == 'started' then
        exports.wasabi_carlock:GiveKey(plate)
    elseif GetResourceState('MrNewbVehicleKeys') == 'started' then
        exports.MrNewbVehicleKeys:GiveKeysByPlate(plate)
    end
end

Config.SetFuel = function(vehicle, plate)
    if GetResourceState('ox_fuel') == 'started' then
        Entity(vehicle).state.fuel = 100.0
    elseif GetResourceState('LegacyFuel') == 'started' then
        exports['LegacyFuel']:SetFuel(vehicle, 100.0)
    elseif GetResourceState('ps-fuel') == 'started' then
        exports['ps-fuel']:SetFuel(vehicle, 100.0)
    elseif GetResourceState('cdn-fuel') == 'started' then
        exports['cdn-fuel']:SetFuel(vehicle, 100.0)
    else
        SetVehicleFuelLevel(vehicle, 100.0)
    end
end
