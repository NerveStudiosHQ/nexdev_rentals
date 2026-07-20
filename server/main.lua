-- Rental state. Everything that matters is decided here — the client only
-- ever asks; it is never trusted.
--   rentals[identifier] = { model, plate, netId?, time, prevLast, src, location }
--   lastRent[identifier] = os.time() of the last successful rent (KVP-backed,
--                          so reconnects and resource restarts keep the cooldown)
local rentals  = {}
local lastRent = {}
local busy     = {} -- src → true while a rent transaction is in flight

local KVP_LAST = 'nexdev_rentals:last:'

local catalog = {}
for _, v in ipairs(Config.Vehicles) do catalog[v.model] = v end

local locations = {}
for _, l in ipairs(Config.Locations) do locations[l.id] = l end

local function cooldownTotal()
    return math.floor((Config.Rental.CooldownMinutes or 30) * 60)
end

local function getLastRent(identifier)
    local v = lastRent[identifier]
    if v == nil then
        v = tonumber(GetResourceKvpString(KVP_LAST .. identifier) or '') or 0
        lastRent[identifier] = v
    end
    return v
end

local function setLastRent(identifier, t)
    lastRent[identifier] = t
    SetResourceKvp(KVP_LAST .. identifier, tostring(t))
end

--- Seconds until this identifier may rent again (0 = ready).
local function cooldownRemaining(identifier)
    local rem = cooldownTotal() - (os.time() - getLastRent(identifier))
    return rem > 0 and rem or 0
end

local plateCounter = math.random(0, 999)
local function makePlate()
    plateCounter = (plateCounter + 1) % 1000
    return ('RNT%03d%02d'):format(plateCounter, math.random(0, 99))
end

--- Models offered at a location (nil vehicles = full catalog).
local function locationCatalog(loc)
    local allowed
    if loc.vehicles then
        allowed = {}
        for _, m in ipairs(loc.vehicles) do allowed[m] = true end
    end
    local list = {}
    for _, v in ipairs(Config.Vehicles) do
        if not allowed or allowed[v.model] then
            list[#list + 1] = { model = v.model, label = v.label, category = v.category, price = v.price }
        end
    end
    return list, allowed
end

--- Best-effort server-side delete of a rental vehicle (needs OneSync; the
--- client also cleans up, so a miss here is not fatal).
local function deleteRentalVehicle(r)
    if not r or not r.netId then return end
    pcall(function()
        local ent = NetworkGetEntityFromNetworkId(r.netId)
        if ent and ent ~= 0 and DoesEntityExist(ent) then
            DeleteEntity(ent)
        end
    end)
end

local function activeRentalInfo(identifier)
    local r = rentals[identifier]
    if not r then return nil end
    local def = catalog[r.model]
    return { model = r.model, label = def and def.label or r.model, plate = r.plate }
end

-- ── Panel data ──────────────────────────────────────────────────────────────
Callback.Register('getRentalData', function(src, payload)
    local loc = type(payload) == 'table' and locations[payload.location] or nil
    if not loc then return nil end
    local identifier = Bridge.GetIdentifier(src)
    if not identifier then return nil end
    if Util.PlayerDistance(src, loc.ped.coords) > Config.Rental.InteractRadius then return nil end

    local list = locationCatalog(loc)
    return {
        location        = loc.id,
        locationLabel   = loc.label,
        vehicles        = list,
        currency        = Config.CurrencySymbol,
        refundPercent   = Config.Rental.RefundPercent or 0,
        cooldownSeconds = cooldownRemaining(identifier),
        cooldownTotal   = cooldownTotal(),
        activeRental    = activeRentalInfo(identifier),
    }
end)

-- ── Renting ─────────────────────────────────────────────────────────────────
local function doRent(src, payload)
    local loc = locations[payload.location]
    if not loc then return { ok = false, error = 'bad_request' } end
    if Util.PlayerDistance(src, loc.ped.coords) > Config.Rental.InteractRadius then
        return { ok = false, error = 'too_far' }
    end

    local identifier = Bridge.GetIdentifier(src)
    if not identifier then return { ok = false, error = 'generic' } end

    local model = Util.SanitizeName(payload.model)
    local def = model and catalog[model] or nil
    if not def then return { ok = false, error = 'bad_request' } end
    local _, allowed = locationCatalog(loc)
    if allowed and not allowed[model] then return { ok = false, error = 'bad_request' } end

    -- THE rule: one rental per cooldown window, no exceptions.
    local rem = cooldownRemaining(identifier)
    if rem > 0 then
        return { ok = false, error = 'cooldown', cooldownSeconds = rem }
    end

    -- Charge before anything spawns.
    local account = Config.Rental.PayFrom or 'cash'
    local paidFrom = account
    if not Bridge.RemoveMoney(src, def.price, account) then
        if Config.Rental.TryBankFallback and account ~= 'bank' and Bridge.RemoveMoney(src, def.price, 'bank') then
            paidFrom = 'bank'
        else
            return { ok = false, error = 'no_money' }
        end
    end

    -- A previous (unreturned) rental is retired when a new one starts.
    deleteRentalVehicle(rentals[identifier])

    local prevLast = getLastRent(identifier)
    setLastRent(identifier, os.time())

    local plate = makePlate()
    rentals[identifier] = {
        model    = model,
        plate    = plate,
        netId    = nil,
        time     = os.time(),
        prevLast = prevLast,
        paid     = def.price,
        paidFrom = paidFrom,
        src      = src,
        location = loc.id,
    }

    Util.Debug(('rent: %s → %s (%s)'):format(identifier, model, plate))
    return { ok = true, model = model, plate = plate, cooldownSeconds = cooldownTotal() }
end

Callback.Register('rentVehicle', function(src, payload)
    if type(payload) ~= 'table' then return { ok = false, error = 'bad_request' } end
    -- Belt and braces against spam: per-call rate limit + in-flight lock on
    -- top of the cooldown itself.
    if not Util.RateLimit(src, 'rent', 2000) then return { ok = false, error = 'slow_down' } end
    if busy[src] then return { ok = false, error = 'slow_down' } end
    busy[src] = true
    local ok, result = pcall(doRent, src, payload)
    busy[src] = nil
    if not ok then
        Util.Debug('rent failed: ' .. tostring(result))
        return { ok = false, error = 'generic' }
    end
    return result
end)

-- Client reports the spawned vehicle so the server can clean it up later.
Callback.Register('confirmSpawn', function(src, payload)
    if type(payload) ~= 'table' or type(payload.netId) ~= 'number' then return { ok = false } end
    local identifier = Bridge.GetIdentifier(src)
    local r = identifier and rentals[identifier] or nil
    if not r or r.src ~= src or r.netId then return { ok = false } end
    r.netId = payload.netId
    return { ok = true }
end)

-- The client could not spawn the vehicle (no free space / model failure).
-- Undo the transaction — but only within a short window, only while nothing
-- was spawned, so it cannot be abused as a free cooldown reset.
Callback.Register('cancelRental', function(src, _)
    local identifier = Bridge.GetIdentifier(src)
    local r = identifier and rentals[identifier] or nil
    if not r or r.src ~= src or r.netId then return { ok = false } end
    if os.time() - r.time > 20 then return { ok = false } end
    rentals[identifier] = nil
    setLastRent(identifier, r.prevLast)
    Bridge.AddMoney(src, r.paid, r.paidFrom)
    Util.Debug(('rent cancelled: %s (%s refunded)'):format(identifier, r.paid))
    return { ok = true }
end)

-- ── Returning ───────────────────────────────────────────────────────────────
Callback.Register('returnVehicle', function(src, payload)
    if type(payload) ~= 'table' then return { ok = false, error = 'bad_request' } end
    if not Util.RateLimit(src, 'return', 2000) then return { ok = false, error = 'slow_down' } end

    local identifier = Bridge.GetIdentifier(src)
    local r = identifier and rentals[identifier] or nil
    if not r then return { ok = false, error = 'no_rental' } end

    local loc = locations[r.location]
    if loc and Util.PlayerDistance(src, loc.ped.coords) > Config.Rental.ReturnRadius then
        return { ok = false, error = 'too_far' }
    end

    -- Verify the vehicle being returned really is the rental (plate check on
    -- the server's copy of the entity when OneSync exposes it).
    if type(payload.netId) == 'number' then
        pcall(function()
            local ent = NetworkGetEntityFromNetworkId(payload.netId)
            if ent and ent ~= 0 and DoesEntityExist(ent) then
                local plate = (GetVehicleNumberPlateText(ent) or ''):gsub('%s+', '')
                if plate == r.plate:gsub('%s+', '') then
                    r.netId = payload.netId
                end
            end
        end)
    end

    deleteRentalVehicle(r)
    rentals[identifier] = nil

    local refund = 0
    local pct = Config.Rental.RefundPercent or 0
    if pct > 0 then
        refund = math.floor(r.paid * pct / 100)
        if refund > 0 then Bridge.AddMoney(src, refund, r.paidFrom) end
    end

    Util.Debug(('return: %s (%s), refund %s'):format(identifier, r.plate, refund))
    return { ok = true, refund = refund, cooldownSeconds = cooldownRemaining(identifier) }
end)

-- ── Cleanup ─────────────────────────────────────────────────────────────────
AddEventHandler('playerDropped', function()
    local src = source
    busy[src] = nil
    if not Config.Rental.DeleteOnDrop then return end
    for identifier, r in pairs(rentals) do
        if r.src == src then
            deleteRentalVehicle(r)
            rentals[identifier] = nil -- cooldown persists via KVP either way
            break
        end
    end
end)
