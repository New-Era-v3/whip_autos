-- Work orders: a mechanic picks parts on the Whiplash screen, and another resource (nerp_mechanic) has them paid for and
-- fitted by hand. OpenOrder opens the screen, 'whip_autos:orderPlaced' hands over the priced lines, FitOrder puts one
-- line on the car. A mechanic's visit charges nothing; an owner's own visit (`pay`) is paid at the basket.

AutosOrder = {}

local NAMES = { tint = 'Window tint', neon = 'Neon layout', neoncolor = 'Neon colour', [48] = 'Livery',
    engine = 'Engine swap', ecu = 'ECU', stance = 'Stance', setup = 'Handling setup', drive = 'Drivetrain' }

local function nameOf(slot)
    if NAMES[slot] then return NAMES[slot] end
    if ShopExtraOf(slot) then return 'Extra ' .. ShopExtraOf(slot) end
    for _, list in ipairs({ Config.Cosmetics, Config.Wheels, Config.Performance, Config.Toggles, Config.PaintTargets, Config.PaintExtras }) do
        for _, def in ipairs(list or {}) do
            if def.id == slot then return def.name end
        end
    end
    return 'Part ' .. tostring(slot)
end

local function from(list, key, value)
    for _, o in ipairs(list) do
        if o[key] == value then return o.name end
    end
end

-- What a line is, in words. Built here, so the customer never reads a text the mechanic's game made up.
local function labelOf(line)
    local slot, index, name = line.slot, line.index, nameOf(line.slot)
    if slot == 'ecu' then return ('%s: %s'):format(name, index == 0 and 'off' or 'on') end
    if line.tuning then
        if slot == 'engine' then
            local e = line.engine ~= 'stock' and Engines.get(line.engine)
            return name .. ': ' .. (e and e.label or line.engine)
        end
        return line.layout and ('%s: %s'):format(name, line.layout:upper()) or name
    end
    local choice
    if SHOP_PAINT_PROP[slot] then choice = from(Config.Colours, 'index', index)
    elseif slot == 'tint' then choice = from(Config.WindowTints.options, 'index', index)
    elseif slot == 22 and index > 0 then choice = Config.XenonColours.options[index].name
    elseif slot == 20 and index > 0 then choice = Config.TyreSmokeColours.options[index].name
    elseif slot == 'neoncolor' then choice = Config.Neon.colours[index].name
    elseif slot == 18 or slot == 20 or slot == 22 or slot == 'neon' or ShopExtraOf(slot) then choice = index == 0 and 'off' or 'on'
    elseif index == -1 then choice = 'back to stock'
    else
        choice = 'option ' .. (index + 1)
        if line.wheelType then choice = ('%s, %s'):format(Config.WheelCategories[line.wheelType] or 'range ' .. line.wheelType, choice) end
    end
    return choice and ('%s: %s'):format(name, choice) or name
end

--- Called by onPurchase (server/main.lua) with lines it has checked and priced.
---@param visit table  { pay, free }: how OpenOrder opened it
---@param paid number  what the basket took
function AutosOrder.place(source, charId, vehicleId, lines, visit, paid)
    local out = {}
    for _, line in ipairs(lines) do
        if not SHOP_SERVICES[line.slot] then
            local change = line.change
            out[#out + 1] = {
                slot = line.slot, price = line.price, label = labelOf(line),
                -- Plain data the other resource keeps and hands back to FitOrder.
                entry = {
                    slot = line.slot, index = line.index, wheelType = line.wheelType, tuning = line.tuning,
                    change = change and { key = change.key, value = change.value, clear = change.value == nil or nil } or nil,
                },
            }
        end
    end
    -- Server only, not a net event.
    if #out > 0 then
        TriggerEvent('whip_autos:orderPlaced', { source = source, charId = charId, vehicleId = vehicleId, lines = out, pay = visit.pay, paid = paid })
    end
end

--- Opens the parts screen for `source`, who must be at the wheel of the car. The caller checks who may do this.
--- `opts.pay`: the owner's own visit, paid at the basket ('whip_autos:orderPlaced' says pay = true and how much was paid;
--- giving it back is then the other resource's). `opts.free`: every price shows as $0 and nothing is charged.
exports('OpenOrder', function(source, vehicleId, opts)
    if not exports.whip_core:IsPlayerDrivingVehicle(source, vehicleId) then return false, "Sit in the driver's seat first" end
    local v = exports.whip_core:GetVehicle(vehicleId)
    if not v or not v.entity then return false, 'That vehicle is gone' end
    local visit = { pay = opts ~= nil and opts.pay == true, free = opts ~= nil and opts.free == true }
    if not DirectorGoals.openOrder(source, v.entity, visit) then return false, 'That car is part of a running scenario' end
    return true
end)

--- What the car's engine makes at the crank, for a dyno: { hp, torque (Nm), engine, psi }, or false and why. From the
--- engine swapped in, else the car's own model (engines.json); a turbo adds its torque at full boost.
exports('PowerFigures', function(vehicleId)
    local v = exports.whip_core:GetVehicle(vehicleId)
    if not v then return false, 'That vehicle is gone' end
    local swapped = TuningServer.current(vehicleId)
    local model = swapped and swapped.model or (type(v.model) == 'string' and v.model:lower())
    local e = model and Engines.get(model)
    local hp, torque = false, false
    if e then hp, torque = Engines.power(e) end
    if not hp then return false, 'There are no power figures for this model' end
    local turbo = exports.whip_core:GetVehicleData(vehicleId, TUNING_TURBO_KEY)
    local psi = type(turbo) == 'table' and tonumber(turbo.psi) or 0
    local gain = 1 + Config.Turbo.TorquePerPsi * psi
    return { hp = hp * gain, torque = torque * gain, engine = e.label, psi = psi }
end)

--- Fits ordered lines: `entries` are the `entry` of lines 'whip_autos:orderPlaced' gave out. One write: all or none.
exports('FitOrder', function(vehicleId, entries)
    -- Leaving the parts screen takes its previews off, and would take a part fitted meanwhile off with them.
    if AutosSessions.inUse(vehicleId) then return false, 'somebody is choosing parts in this car. Ask them to leave the screen first.' end
    local parts, changes = {}, {}
    for _, e in ipairs(entries) do
        if not e.tuning then parts[#parts + 1] = e end
        if e.change then
            local value = nil
            if not e.change.clear then value = e.change.value end
            changes[#changes + 1] = { key = e.change.key, value = value }
        end
    end
    return TuningServer.write(vehicleId, changes, #parts > 0 and ShopPropsFromLines(parts) or {})
end)
