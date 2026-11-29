Config = {}

-- Default speed unit: 'kmh' or 'mph'
-- Players can switch live with /spunit (saved via KVP)
Config.DefaultUnit = 'kmh'

-- Accent preset from Tactical Diegetic palette: 'amber' (#E5A00D) or 'mono' (#FFFFFF)
Config.Accent = 'amber'

-- Speedometer cluster anchor: 'bottom-right' or 'bottom-left'
Config.ClusterPosition = 'bottom-right'

-- Show top-center compass & street/zone telemetry strip
Config.ShowCompassBar = true

-- Only render HUD while inside a vehicle (keeps client thread at 0.00ms idle on foot)
-- Players can temporarily toggle on-foot compass via /streetpulse
Config.OnlyInVehicle = true

-- Automatically hide HUD while the pause menu is open
Config.HideWhenPaused = true

-- Performance intervals (ms)
Config.IdleSleepMs = 1000       -- Fallback poll when on foot (event-driven wake handles instant entry)
Config.TelemetryIntervalMs = 90 -- Speed, RPM, gear, fuel and compass heading refresh inside a vehicle
Config.LocationIntervalMs = 450 -- Street, crossing and zone lookup interval

-- Seatbelt module (disable if your server already runs a dedicated seatbelt script)
Config.EnableSeatbelt = true
Config.SeatbeltKey = 'B'
Config.EnableSeatbeltPhysics = true
Config.PreventExitWhenBuckled = true
Config.SeatbeltMinAlertSpeedKmh = 25
Config.SeatbeltAlertSound = false -- Optional subtle frontend click every 4s when unbuckled at speed

-- Overspeed warning threshold (km/h, auto-converted if player uses mph)
Config.EnableSpeedWarning = true
Config.DefaultSpeedLimitKmh = 120

-- Optional per-zone speed limits in km/h (zone hash short name -> km/h)
Config.ZoneSpeedLimits = {
    AIRP = 90,
    DTVINE = 80,
    DOWNT = 80,
    DELPE = 80,
    LEGION = 70,
    MIRR = 80,
    PBOX = 70,
    RANCHO = 80,
    ROCKF = 80,
    SANDY = 100,
    PALETO = 90,
    ALTA = 80,
    BURTON = 80,
    DAVIS = 80,
    HAWICK = 80,
    MORN = 80,
    STAD = 90,
    STRAW = 80,
    VESP = 80
}

-- Chat / keybind commands
Config.Commands = {
    ToggleHud = 'streetpulse',
    ToggleUnit = 'spunit',
    ToggleSeatbelt = 'seatbelt'
}

-- Vehicle classes that do NOT support a seatbelt
-- 8: Motorcycles, 13: Cycles, 14: Boats, 15: Helicopters, 16: Planes, 21: Trains
Config.SeatbeltIgnoredClasses = {
    [8] = true,
    [13] = true,
    [14] = true,
    [15] = true,
    [16] = true,
    [21] = true
}

-- Human-readable zone names for GetNameOfZone()
Config.ZoneLabels = {
    AIRP = 'Los Santos Intl Airport',
    ALAMO = 'Alamo Sea',
    ALTA = 'Alta',
    ARMYB = 'Fort Zancudo',
    BANHAMC = 'Banham Canyon Dr',
    BANNING = 'Banning',
    BEACH = 'Vespucci Beach',
    BHAMCA = 'Banham Canyon',
    BRADP = 'Braddock Pass',
    BRADT = 'Braddock Tunnel',
    BURTON = 'Burton',
    CALAFB = 'Calafia Bridge',
    CANNY = 'Raton Canyon',
    CCREAK = 'Cassidy Creek',
    CHAMH = 'Chamberlain Hills',
    CHIL = 'Vinewood Hills',
    CHU = 'Chumash',
    CMSW = 'Chiliad Mountain Wilderness',
    CYPRE = 'Cypress Flats',
    DAVIS = 'Davis',
    DELBE = 'Del Perro Beach',
    DELPE = 'Del Perro',
    DELSOL = 'La Puerta',
    DESRT = 'Grand Senora Desert',
    DOWNT = 'Downtown',
    DTVINE = 'Downtown Vinewood',
    EAST_V = 'East Vinewood',
    EBURO = 'El Burro Heights',
    ELGORL = 'El Gordo Lighthouse',
    ELYSIAN = 'Elysian Island',
    GALFISH = 'Galilee',
    GOLF = 'GWC and Golfing Society',
    GRAPES = 'Grapeseed',
    GREATC = 'Great Chaparral',
    HARMO = 'Harmony',
    HAWICK = 'Hawick',
    HORS = 'Vinewood Racetrack',
    HUMLAB = 'Humane Labs and Research',
    JAIL = 'Bolingbroke Penitentiary',
    KOREAT = 'Little Seoul',
    LACT = 'Land Act Reservoir',
    LAGO = 'Lago Zancudo',
    LDAM = 'Land Act Dam',
    LEGSQU = 'Legion Square',
    LMESA = 'La Mesa',
    LOSPUER = 'La Puerta',
    MIRR = 'Mirror Park',
    MORN = 'Morningwood',
    MOVIE = 'Richards Majestic',
    MTCHIL = 'Mount Chiliad',
    MTGORDO = 'Mount Gordo',
    MTJOSE = 'Mount Josiah',
    MURRI = 'Murrieta Heights',
    NCHU = 'North Chumash',
    NOOSE = 'N.O.O.S.E',
    OCEANA = 'Pacific Ocean',
    PALCOV = 'Paleto Cove',
    PALETO = 'Paleto Bay',
    PALFOR = 'Paleto Forest',
    PALHIGH = 'Palomino Highlands',
    PALMPOW = 'Palmer-Taylor Power Station',
    PBLUFF = 'Pacific Bluffs',
    PBOX = 'Pillbox Hill',
    PROCOB = 'Procopio Beach',
    RANCHO = 'Rancho',
    RGLEN = 'Richman Glen',
    RICHM = 'Richman',
    ROCKF = 'Rockford Hills',
    RTRAK = 'Redwood Lights Track',
    SANAND = 'San Andreas',
    SANCHIA = 'San Chianski Mountain Range',
    SANDY = 'Sandy Shores',
    SKID = 'Mission Row',
    SLAB = 'Stab City',
    STAD = 'Maze Bank Arena',
    STRAW = 'Strawberry',
    TATAMO = 'Tataviam Mountains',
    TERMINA = 'Terminal',
    TEXTI = 'Textile City',
    TONGVAH = 'Tongva Hills',
    TONGVAV = 'Tongva Valley',
    VCANA = 'Vespucci Canals',
    VESP = 'Vespucci',
    VINE = 'Vinewood',
    WINDF = 'Ron Alternates Wind Farm',
    WVINE = 'West Vinewood',
    ZANCUDO = 'Zancudo River',
    ZP_ORT = 'Port of South Los Santos',
    ZQ_UAR = 'Davis Quartz'
}
