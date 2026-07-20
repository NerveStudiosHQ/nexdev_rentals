Bridge = {}

local framework = Config.Framework
if framework == 'auto' then
    if GetResourceState('qbx_core') == 'started' then framework = 'qbx'
    elseif GetResourceState('qb-core') == 'started' then framework = 'qb'
    elseif GetResourceState('es_extended') == 'started' then framework = 'esx'
    else
        print('^1[nexdev_rentals] No supported framework found (qbx_core / qb-core / es_extended)^0')
        framework = 'none'
    end
end
Bridge.Framework = framework

local ESX, QBCore
if framework == 'esx' then
    ESX = exports.es_extended:getSharedObject()
elseif framework == 'qb' then
    QBCore = exports['qb-core']:GetCoreObject()
end

local function getPlayer(src)
    if framework == 'esx' then return ESX.GetPlayerFromId(src) end
    if framework == 'qb' then return QBCore.Functions.GetPlayer(src) end
    if framework == 'qbx' then return exports.qbx_core:GetPlayer(src) end
    return nil
end
Bridge.GetPlayer = getPlayer

--- Durable per-character identifier the cooldown is keyed on.
function Bridge.GetIdentifier(src)
    local p = getPlayer(src)
    if not p then return nil end
    if framework == 'esx' then return p.identifier end
    return p.PlayerData.citizenid
end

local function getAccountMoney(p, account)
    if framework == 'esx' then
        local acc = p.getAccount(account == 'cash' and 'money' or account)
        return acc and acc.money or 0
    end
    return p.PlayerData.money[account] or 0
end

--- Takes `amount` from `account` ('cash' | 'bank'). Returns true on success.
function Bridge.RemoveMoney(src, amount, account)
    local p = getPlayer(src)
    if not p then return false end
    amount = math.floor(amount)
    if amount <= 0 then return true end
    if getAccountMoney(p, account) < amount then return false end
    if framework == 'esx' then
        p.removeAccountMoney(account == 'cash' and 'money' or account, amount, 'vehicle-rental')
    else
        p.Functions.RemoveMoney(account, amount, 'vehicle-rental')
    end
    return true
end

function Bridge.AddMoney(src, amount, account)
    local p = getPlayer(src)
    if not p then return false end
    amount = math.floor(amount)
    if amount <= 0 then return false end
    if framework == 'esx' then
        p.addAccountMoney(account == 'cash' and 'money' or account, amount, 'vehicle-rental')
    else
        p.Functions.AddMoney(account, amount, 'vehicle-rental')
    end
    return true
end

function Bridge.Notify(src, message, ntype)
    TriggerClientEvent('nexdev_rentals:client:notify', src, message, ntype or 'info')
end
