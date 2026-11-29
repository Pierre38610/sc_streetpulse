local KVP_UNIT_KEY = 'sc_streetpulse:unit'

local state = {
    unit = (Config and Config.DefaultUnit == 'mph') and 'mph' or 'kmh',
    forcedVisible = false,
    userHidden = false,
    inVehicle = false,
    vehicle = 0,
    seatbeltOn = false,
    seatbeltSupported = false,
    hudVisible = false,
    lastStreet = '',
    lastCrossing = '',
    lastZoneCode = '',
    lastZoneLabel = '',
    lastPayloadKey = '',
    lastAlertBeepAt = 0
}

-- Pure helpers (also exported on global table for automated unit tests)
local StreetPulse = {}
_G.StreetPulse = StreetPulse

local CARDINALS = { 'N', 'NE', 'E', 'SE', 'S', 'SW', 'W', 'NW' }

--- Converts FiveM entity heading (0 = North, counter-clockwise) into standard
--- compass bearing (0 = North, 90 = East, 180 = South, 270 = West).
function StreetPulse.HeadingToCompass(entityHeading)
    local raw = tonumber(entityHeading) or 0.0
    local bearing = (360.0 - (raw % 360.0)) % 360.0
    local rounded = math.floor(bearing + 0.5) % 360
    local idx = (math.floor((rounded + 22.5) / 45.0) % 8) + 1
    return rounded, CARDINALS[idx]
end

--- Converts speed in meters/sec to km/h or mph (integer).
function StreetPulse.ConvertSpeed(metersPerSecond, unit)
    local mps = math.max(0.0, tonumber(metersPerSecond) or 0.0)
    if unit == 'mph' then
        return math.floor((mps * 2.236936) + 0.5)
    end
    return math.floor((mps * 3.6) + 0.5)
end

--- Converts a km/h threshold into the active display unit.
function StreetPulse.ConvertThresholdKmh(limitKmh, unit)
    local kmh = math.max(0.0, tonumber(limitKmh) or 0.0)
    if unit == 'mph' then
        return math.floor((kmh * 0.621371) + 0.5)
    end
    return math.floor(kmh + 0.5)
end

--- Resolves a zone code from GetNameOfZone() into a human-readable label.
function StreetPulse.ResolveZoneLabel(zoneCode)
    if not zoneCode or zoneCode == '' then
        return 'UNKNOWN SECTOR'
    end
    local key = string.upper(zoneCode)
    if Config.ZoneLabels and Config.ZoneLabels[key] then
        return Config.ZoneLabels[key]
    end
    return key
end

--- Resolves the speed limit (in km/h) for a given zone code.
function StreetPulse.GetSpeedLimitKmh(zoneCode)
    if zoneCode and Config.ZoneSpeedLimits then
        local override = Config.ZoneSpeedLimits[string.upper(zoneCode)]
        if override then
            return override
        end
    end
    return Config.DefaultSpeedLimitKmh or 120
end

--- Checks whether a vehicle class supports the seatbelt toggle.
function StreetPulse.SupportsSeatbelt(vehicleClass)
    if not Config.EnableSeatbelt then
        return false
    end
    if Config.SeatbeltIgnoredClasses and Config.SeatbeltIgnoredClasses[vehicleClass] then
        return false
    end
    return true
end

--- Evaluates alert flags cleanly from telemetry values.
function StreetPulse.EvaluateAlerts(speedKmh, seatbeltSupported, seatbeltOn, zoneCode)
    local seatbeltAlert = false
    if Config.EnableSeatbelt and seatbeltSupported and not seatbeltOn then
        seatbeltAlert = speedKmh >= (Config.SeatbeltMinAlertSpeedKmh or 25)
    end

    local limitKmh = StreetPulse.GetSpeedLimitKmh(zoneCode)
    local overspeed = false
    if Config.EnableSpeedWarning and limitKmh > 0 then
        overspeed = speedKmh > limitKmh
    end

    return seatbeltAlert, overspeed, limitKmh
end

local function applySeatbeltPhysics(buckled)
    if not Config.EnableSeatbeltPhysics then
        return
    end
    if SetFlyThroughWindscreenParams then
        if buckled then
            SetFlyThroughWindscreenParams(999.0, 999.0, 17.0, 2000.0)
        else
            SetFlyThroughWindscreenParams(15.0, 20.0, 17.0, 500.0)
        end
    end
end

local function sendConfigToNui()
    SendNUIMessage({
        action = 'configure',
        accent = Config.Accent or 'amber',
        clusterPosition = Config.ClusterPosition or 'bottom-right',
        showCompassBar = Config.ShowCompassBar ~= false,
        unit = state.unit
    })
end

local function setHudVisible(visible)
    if state.hudVisible == visible then
        return
    end
    state.hudVisible = visible
    SendNUIMessage({
        action = 'visibility',
        visible = visible,
        inVehicle = state.inVehicle
    })
end

local function resetVehicleState()
    if state.seatbeltOn then
        state.seatbeltOn = false
        applySeatbeltPhysics(false)
    end
    state.inVehicle = false
    state.vehicle = 0
    state.seatbeltSupported = false
    state.lastPayloadKey = ''
end

local function updateLocation(coords)
    local streetHash, crossingHash = GetStreetNameAtCoord(coords.x, coords.y, coords.z)
    local streetName = GetStreetNameFromHashKey(streetHash) or ''
    local crossingName = ''
    if crossingHash and crossingHash ~= 0 then
        crossingName = GetStreetNameFromHashKey(crossingHash) or ''
    end
    local zoneCode = GetNameOfZone(coords.x, coords.y, coords.z) or ''

    state.lastStreet = streetName ~= '' and streetName or 'UNNAMED ROAD'
    state.lastCrossing = crossingName
    state.lastZoneCode = zoneCode
    state.lastZoneLabel = StreetPulse.ResolveZoneLabel(zoneCode)
end

local function buildAndPushTelemetry(ped)
    local coords = GetEntityCoords(ped)
    local heading, cardinal = StreetPulse.HeadingToCompass(GetEntityHeading(ped))

    local speed = 0
    local speedKmh = 0
    local rpm = 0.0
    local gear = 'N'
    local fuel = 100
    local seatbeltAlert = false
    local overspeed = false
    local limitDisplay = StreetPulse.ConvertThresholdKmh(StreetPulse.GetSpeedLimitKmh(state.lastZoneCode), state.unit)

    if state.inVehicle and state.vehicle ~= 0 and DoesEntityExist(state.vehicle) then
        local rawSpeed = GetEntitySpeed(state.vehicle)
        speedKmh = StreetPulse.ConvertSpeed(rawSpeed, 'kmh')
        speed = StreetPulse.ConvertSpeed(rawSpeed, state.unit)

        if GetVehicleCurrentRpm then
            rpm = math.max(0.0, math.min(1.0, GetVehicleCurrentRpm(state.vehicle) or 0.0))
        end

        if GetVehicleCurrentGear then
            local rawGear = GetVehicleCurrentGear(state.vehicle)
            if rawGear == 0 and speedKmh > 0 then
                gear = 'R'
            elseif rawGear == 0 then
                gear = 'N'
            else
                gear = tostring(rawGear)
            end
        end

        if GetVehicleFuelLevel then
            fuel = math.max(0, math.min(100, math.floor((GetVehicleFuelLevel(state.vehicle) or 0.0) + 0.5)))
        end

        local limitKmh
        seatbeltAlert, overspeed, limitKmh = StreetPulse.EvaluateAlerts(
            speedKmh,
            state.seatbeltSupported,
            state.seatbeltOn,
            state.lastZoneCode
        )
        limitDisplay = StreetPulse.ConvertThresholdKmh(limitKmh, state.unit)

        if seatbeltAlert and Config.SeatbeltAlertSound and PlaySoundFrontend then
            local now = GetGameTimer()
            if (now - state.lastAlertBeepAt) >= 4000 then
                state.lastAlertBeepAt = now
                PlaySoundFrontend(-1, 'Beep_Red', 'DLC_HEIST_HACKING_SNAKE_SOUNDS', false)
            end
        end
    end

    local rpmStep = math.floor((rpm * 12) + 0.5)
    local payloadKey = table.concat({
        tostring(state.inVehicle),
        tostring(heading),
        cardinal,
        state.lastStreet,
        state.lastCrossing,
        state.lastZoneLabel,
        tostring(speed),
        state.unit,
        tostring(rpmStep),
        gear,
        tostring(fuel),
        tostring(state.seatbeltSupported),
        tostring(state.seatbeltOn),
        tostring(seatbeltAlert),
        tostring(overspeed),
        tostring(limitDisplay)
    }, '|')

    if payloadKey == state.lastPayloadKey then
        return
    end
    state.lastPayloadKey = payloadKey

    SendNUIMessage({
        action = 'telemetry',
        inVehicle = state.inVehicle,
        heading = heading,
        cardinal = cardinal,
        street = state.lastStreet,
        crossing = state.lastCrossing,
        zone = state.lastZoneLabel,
        speed = speed,
        unit = state.unit,
        rpm = rpm,
        gear = gear,
        fuel = fuel,
        seatbeltSupported = state.seatbeltSupported,
        seatbeltOn = state.seatbeltOn,
        seatbeltAlert = seatbeltAlert,
        overspeed = overspeed,
        speedLimit = limitDisplay,
        speedWarningEnabled = Config.EnableSpeedWarning == true
    })
end

local activeLoopRunning = false

local function startActiveLoop()
    if activeLoopRunning then
        return
    end
    activeLoopRunning = true

    CreateThread(function()
        local lastLocationAt = -10000

        while activeLoopRunning do
            local ped = PlayerPedId()
            local veh = GetVehiclePedIsIn(ped, false)
            local nowInVehicle = veh ~= 0

            if nowInVehicle and not state.inVehicle then
                state.inVehicle = true
                state.vehicle = veh
                state.seatbeltOn = false
                state.seatbeltSupported = StreetPulse.SupportsSeatbelt(GetVehicleClass(veh))
                applySeatbeltPhysics(false)
                state.lastPayloadKey = ''
            elseif not nowInVehicle and state.inVehicle then
                resetVehicleState()
            elseif nowInVehicle and veh ~= state.vehicle then
                state.vehicle = veh
                state.seatbeltOn = false
                state.seatbeltSupported = StreetPulse.SupportsSeatbelt(GetVehicleClass(veh))
                applySeatbeltPhysics(false)
                state.lastPayloadKey = ''
            end

            local shouldRun = state.inVehicle or (not Config.OnlyInVehicle) or state.forcedVisible
            if not shouldRun then
                setHudVisible(false)
                activeLoopRunning = false
                break
            end

            local paused = Config.HideWhenPaused and IsPauseMenuActive and IsPauseMenuActive()
            if state.userHidden or paused then
                setHudVisible(false)
                Wait(250)
            else
                setHudVisible(true)
                local now = GetGameTimer()
                if (now - lastLocationAt) >= (Config.LocationIntervalMs or 450) then
                    lastLocationAt = now
                    updateLocation(GetEntityCoords(ped))
                end
                buildAndPushTelemetry(ped)
                Wait(Config.TelemetryIntervalMs or 90)
            end
        end
    end)
end

-- Separate zero-cost lock thread only alive while the seatbelt is actually buckled
local seatbeltLockRunning = false
local function startSeatbeltLockLoop()
    if seatbeltLockRunning or not Config.PreventExitWhenBuckled then
        return
    end
    seatbeltLockRunning = true
    CreateThread(function()
        while state.inVehicle and state.seatbeltOn do
            DisableControlAction(0, 75, true) -- INPUT_VEH_EXIT
            DisableControlAction(27, 75, true)
            Wait(0)
        end
        seatbeltLockRunning = false
    end)
end

function StreetPulse.SetSeatbeltState(buckled)
    if not state.inVehicle or not state.seatbeltSupported then
        return false
    end
    local nextState = buckled == true
    if state.seatbeltOn == nextState then
        return state.seatbeltOn
    end
    state.seatbeltOn = nextState
    applySeatbeltPhysics(nextState)
    if nextState then
        startSeatbeltLockLoop()
    end
    state.lastPayloadKey = ''
    return state.seatbeltOn
end

function StreetPulse.ToggleSeatbelt()
    if not state.inVehicle or not state.seatbeltSupported then
        return false
    end
    return StreetPulse.SetSeatbeltState(not state.seatbeltOn)
end

function StreetPulse.SetSpeedUnit(unit)
    local normalized = (unit == 'mph') and 'mph' or 'kmh'
    state.unit = normalized
    if SetResourceKvp then
        SetResourceKvp(KVP_UNIT_KEY, normalized)
    end
    state.lastPayloadKey = ''
    sendConfigToNui()
    return normalized
end

function StreetPulse.SetHudVisible(visible)
    if visible then
        state.userHidden = false
        state.forcedVisible = true
        startActiveLoop()
    else
        state.userHidden = true
        state.forcedVisible = false
        setHudVisible(false)
    end
end

function StreetPulse.ToggleHud()
    if state.inVehicle then
        state.userHidden = not state.userHidden
        if not state.userHidden then
            state.lastPayloadKey = ''
            startActiveLoop()
        else
            setHudVisible(false)
        end
    else
        state.forcedVisible = not state.forcedVisible
        state.userHidden = false
        if state.forcedVisible then
            state.lastPayloadKey = ''
            startActiveLoop()
        else
            setHudVisible(false)
        end
    end
    return not state.userHidden and (state.inVehicle or state.forcedVisible)
end

-- Instant event-driven wake when entering a vehicle (zero polling delay)
AddEventHandler('gameEventTriggered', function(eventName, args)
    if eventName ~= 'CEventNetworkPlayerEnteredVehicle' then
        return
    end
    local ped = PlayerPedId()
    if args and args[1] == PlayerId() or GetVehiclePedIsIn(ped, false) ~= 0 then
        startActiveLoop()
    end
end)

-- Lightweight fallback check on foot (0.00ms idle in resmon)
CreateThread(function()
    if GetResourceKvpString then
        local savedUnit = GetResourceKvpString(KVP_UNIT_KEY)
        if savedUnit == 'kmh' or savedUnit == 'mph' then
            state.unit = savedUnit
        end
    end

    Wait(200)
    sendConfigToNui()

    if not Config.OnlyInVehicle then
        startActiveLoop()
    end

    while true do
        if not activeLoopRunning then
            local ped = PlayerPedId()
            if GetVehiclePedIsIn(ped, false) ~= 0 or state.forcedVisible or not Config.OnlyInVehicle then
                startActiveLoop()
            end
        end
        Wait(Config.IdleSleepMs or 1000)
    end
end)

-- Commands & Keybinds
RegisterCommand(Config.Commands.ToggleHud or 'streetpulse', function(_, args)
    local sub = args and args[1] and string.lower(args[1]) or nil
    if sub == 'kmh' or sub == 'mph' then
        StreetPulse.SetSpeedUnit(sub)
        return
    end
    if sub == 'show' then
        StreetPulse.SetHudVisible(true)
        return
    end
    if sub == 'hide' then
        StreetPulse.SetHudVisible(false)
        return
    end
    StreetPulse.ToggleHud()
end, false)

RegisterCommand(Config.Commands.ToggleUnit or 'spunit', function()
    local nextUnit = (state.unit == 'kmh') and 'mph' or 'kmh'
    StreetPulse.SetSpeedUnit(nextUnit)
end, false)

if Config.EnableSeatbelt then
    RegisterCommand(Config.Commands.ToggleSeatbelt or 'seatbelt', function()
        StreetPulse.ToggleSeatbelt()
    end, false)

    if RegisterKeyMapping then
        RegisterKeyMapping(
            Config.Commands.ToggleSeatbelt or 'seatbelt',
            'StreetPulse: Toggle Seatbelt',
            'keyboard',
            Config.SeatbeltKey or 'B'
        )
    end
end

-- Exports for third-party scripts
exports('ToggleHud', StreetPulse.ToggleHud)
exports('SetHudVisible', StreetPulse.SetHudVisible)
exports('SetSpeedUnit', StreetPulse.SetSpeedUnit)
exports('GetSeatbeltState', function()
    return state.seatbeltOn
end)
exports('SetSeatbeltState', StreetPulse.SetSeatbeltState)
