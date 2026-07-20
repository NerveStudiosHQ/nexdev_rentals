Util = {}

local rateBuckets = {}

--- Simple per-player rate limiter. Returns true when the call is allowed.
---@param src number
---@param key string
---@param cooldownMs number
function Util.RateLimit(src, key, cooldownMs)
    local id = ('%s:%s'):format(src, key)
    local now = GetGameTimer()
    local last = rateBuckets[id]
    if last and (now - last) < cooldownMs then
        return false
    end
    rateBuckets[id] = now
    return true
end

AddEventHandler('playerDropped', function()
    local src = tostring(source)
    for id in pairs(rateBuckets) do
        if id:sub(1, #src + 1) == src .. ':' then
            rateBuckets[id] = nil
        end
    end
end)

--- Strips anything that isn't a safe identifier (vehicle model names).
function Util.SanitizeName(str)
    if type(str) ~= 'string' then return nil end
    str = str:gsub('[^%w_%-]', ''):sub(1, 48)
    if #str == 0 then return nil end
    return str:lower()
end

--- Distance between a player's server-side ped position and a coord.
function Util.PlayerDistance(src, coords)
    local ped = GetPlayerPed(src)
    if not ped or ped == 0 then return math.huge end
    local pos = GetEntityCoords(ped)
    return #(pos - vector3(coords.x, coords.y, coords.z))
end

function Util.Debug(...)
    if Config.Debug then
        print('^3[nexdev_rentals]^0', ...)
    end
end

math.randomseed(os.time())
