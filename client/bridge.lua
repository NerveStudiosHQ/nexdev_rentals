Bridge = {}

-- ── Framework detection ─────────────────────────────────────────────────────
local framework = Config.Framework
if framework == 'auto' then
    if GetResourceState('qbx_core') == 'started' then framework = 'qbx'
    elseif GetResourceState('qb-core') == 'started' then framework = 'qb'
    elseif GetResourceState('es_extended') == 'started' then framework = 'esx'
    else framework = 'none' end
end
Bridge.Framework = framework

local ESX = framework == 'esx' and exports.es_extended:getSharedObject() or nil

function Bridge.Notify(message, ntype)
    if framework == 'esx' then
        ESX.ShowNotification(message)
    elseif framework == 'qb' then
        exports['qb-core']:GetCoreObject().Functions.Notify(message, ntype)
    elseif framework == 'qbx' then
        exports.qbx_core:Notify(message, ntype)
    else
        BeginTextCommandThefeedPost('STRING')
        AddTextComponentSubstringPlayerName(message)
        EndTextCommandThefeedPostTicker(false, false)
    end
end

RegisterNetEvent('nexdev_rentals:client:notify', function(message, ntype)
    Bridge.Notify(message, ntype)
end)

-- ── Third-eye integration (ox_target preferred, qb-target fallback) ─────────
local target = nil
if GetResourceState('ox_target') == 'started' then target = 'ox'
elseif GetResourceState('qb-target') == 'started' then target = 'qb' end
Bridge.Target = target

--- Adds a third-eye option to a rental ped.
function Bridge.AddPedTarget(entity, label, icon, onSelect)
    if target == 'ox' then
        exports.ox_target:addLocalEntity(entity, {
            {
                name = 'nexdev_rentals_open',
                label = label,
                icon = icon,
                distance = 2.5,
                onSelect = function() onSelect(entity) end,
            },
        })
    elseif target == 'qb' then
        exports['qb-target']:AddTargetEntity(entity, {
            options = {
                {
                    label = label,
                    icon = icon,
                    action = function() onSelect(entity) end,
                },
            },
            distance = 2.5,
        })
    end
end
