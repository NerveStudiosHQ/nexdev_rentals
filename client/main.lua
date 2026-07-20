-- Rental peds, panel lifecycle and vehicle spawn/return. Every decision that
-- matters (cooldown, payment, plate) happens server side — this file only
-- presents UI and does the world work after the server approves.
Panel = { open = false, location = nil, busy = false }

local peds = {}
local locationsById = {}
for _, loc in ipairs(Config.Locations) do locationsById[loc.id] = loc end

-- ── Panel ───────────────────────────────────────────────────────────────────
function Panel.Open(locationId)
    if Panel.open then return end
    local data = Callback.Await('getRentalData', { location = locationId })
    if not data then
        Bridge.Notify('Rental service unavailable — try again', 'error')
        return
    end
    Panel.open = true
    Panel.location = locationId
    SetNuiFocus(true, true)
    SendNUIMessage({ action = 'open', data = data })
end

function Panel.Close()
    if not Panel.open then return end
    Panel.open = false
    Panel.location = nil
    SetNuiFocus(false, false)
    SendNUIMessage({ action = 'close' })
end

RegisterNUICallback('close', function(_, cb)
    Panel.Close()
    cb({ ok = true })
end)

-- ── Vehicle spawning (after server approval) ────────────────────────────────
local function findFreeSpawn(loc)
    for _, s in ipairs(loc.spawns) do
        if not IsAnyVehicleNearPoint(s.x, s.y, s.z, 2.5) then
            return s
        end
    end
    return nil
end

local function loadModel(hash)
    if not IsModelInCdimage(hash) or not IsModelAVehicle(hash) then return false end
    RequestModel(hash)
    local deadline = GetGameTimer() + 10000
    while not HasModelLoaded(hash) do
        if GetGameTimer() > deadline then return false end
        Wait(50)
    end
    return true
end

--- Spawns the approved rental. Returns true on success; on failure the
--- transaction is rolled back server side via cancelRental.
local function spawnRental(loc, model, plate)
    local spot = findFreeSpawn(loc)
    local hash = joaat(model)
    if not spot or not loadModel(hash) then
        Callback.Await('cancelRental')
        Bridge.Notify(spot and 'Vehicle could not be loaded — refunded' or 'No free spot at the lot — refunded', 'error')
        return false
    end

    local veh = CreateVehicle(hash, spot.x, spot.y, spot.z, spot.w, true, false)
    SetModelAsNoLongerNeeded(hash)
    if not veh or veh == 0 then
        Callback.Await('cancelRental')
        Bridge.Notify('Vehicle could not be created — refunded', 'error')
        return false
    end

    SetVehicleNumberPlateText(veh, plate)
    SetEntityAsMissionEntity(veh, true, true)
    SetVehicleOnGroundProperly(veh)
    SetVehRadioStation(veh, 'OFF')
    pcall(Config.SetFuel, veh, plate)
    pcall(Config.GiveKeys, veh, plate, model)

    if Config.Rental.WarpIntoVehicle then
        TaskWarpPedIntoVehicle(PlayerPedId(), veh, -1)
    end

    Callback.Await('confirmSpawn', { netId = NetworkGetNetworkIdFromEntity(veh) })
    return true
end

RegisterNUICallback('rent', function(data, cb)
    -- Client-side single-flight guard; the server enforces its own lock and
    -- rate limit regardless.
    if Panel.busy or not Panel.location then
        cb({ ok = false, error = 'slow_down' })
        return
    end
    Panel.busy = true

    local result = Callback.Await('rentVehicle', {
        location = Panel.location,
        model = type(data) == 'table' and data.model or nil,
    }) or { ok = false, error = 'generic' }

    if result.ok then
        local loc = locationsById[Panel.location]
        Panel.Close()
        if spawnRental(loc, result.model, result.plate) then
            Bridge.Notify(('Rental started — plate %s'):format(result.plate), 'success')
        else
            result = { ok = false, error = 'spawn_failed' }
        end
    end

    Panel.busy = false
    cb(result)
end)

-- ── Returning ───────────────────────────────────────────────────────────────
local function findVehicleByPlate(plate)
    plate = plate:gsub('%s+', '')
    for _, veh in ipairs(GetGamePool('CVehicle')) do
        local p = (GetVehicleNumberPlateText(veh) or ''):gsub('%s+', '')
        if p == plate then return veh end
    end
    return nil
end

RegisterNUICallback('returnVehicle', function(data, cb)
    if Panel.busy then
        cb({ ok = false, error = 'slow_down' })
        return
    end
    Panel.busy = true

    local plate = type(data) == 'table' and type(data.plate) == 'string' and data.plate or ''
    local veh = findVehicleByPlate(plate)
    local netId = veh and NetworkGetNetworkIdFromEntity(veh) or nil

    local result = Callback.Await('returnVehicle', { netId = netId }) or { ok = false, error = 'generic' }
    if result.ok then
        -- The server tries to delete it too; make sure it is gone either way.
        if veh and DoesEntityExist(veh) then
            SetEntityAsMissionEntity(veh, true, true)
            DeleteVehicle(veh)
        end
        if (result.refund or 0) > 0 then
            Bridge.Notify(('Vehicle returned — %s%s refunded'):format(Config.CurrencySymbol, result.refund), 'success')
        else
            Bridge.Notify('Vehicle returned', 'success')
        end
    end

    Panel.busy = false
    cb(result)
end)

-- ── Rental peds & blips ─────────────────────────────────────────────────────
CreateThread(function()
    for _, loc in ipairs(Config.Locations) do
        if loc.blip then
            local blip = AddBlipForCoord(loc.ped.coords.x, loc.ped.coords.y, loc.ped.coords.z)
            SetBlipSprite(blip, loc.blip.sprite)
            SetBlipColour(blip, loc.blip.color)
            SetBlipScale(blip, loc.blip.scale)
            SetBlipAsShortRange(blip, true)
            BeginTextCommandSetBlipName('STRING')
            AddTextComponentSubstringPlayerName(loc.label)
            EndTextCommandSetBlipName(blip)
        end

        local hash = joaat(loc.ped.model)
        RequestModel(hash)
        local deadline = GetGameTimer() + 10000
        while not HasModelLoaded(hash) and GetGameTimer() < deadline do Wait(50) end
        if HasModelLoaded(hash) then
            local c = loc.ped.coords
            local ped = CreatePed(4, hash, c.x, c.y, c.z - 1.0, c.w, false, true)
            SetEntityInvincible(ped, true)
            FreezeEntityPosition(ped, true)
            SetBlockingOfNonTemporaryEvents(ped, true)
            SetModelAsNoLongerNeeded(hash)
            peds[#peds + 1] = { entity = ped, location = loc.id }

            Bridge.AddPedTarget(ped, 'Rent a vehicle', 'fa-solid fa-car', function()
                Panel.Open(loc.id)
            end)
        end
    end
end)

-- Keypress fallback when no target resource is running.
if not Bridge.Target then
    CreateThread(function()
        while true do
            local sleep = 800
            local pos = GetEntityCoords(PlayerPedId())
            for _, loc in ipairs(Config.Locations) do
                local c = loc.ped.coords
                if #(pos - vector3(c.x, c.y, c.z)) < 2.5 then
                    sleep = 0
                    if not Panel.open then
                        BeginTextCommandDisplayHelp('STRING')
                        AddTextComponentSubstringPlayerName('Press ~INPUT_CONTEXT~ to rent a vehicle')
                        EndTextCommandDisplayHelp(0, false, true, -1)
                        if IsControlJustReleased(0, 38) then -- E
                            Panel.Open(loc.id)
                        end
                    end
                    break
                end
            end
            Wait(sleep)
        end
    end)
end
