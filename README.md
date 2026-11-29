# StreetPulse (`sc_streetpulse`)

Lightweight, 100% standalone tactical street, compass and speedometer HUD for FiveM. Built with Lua 5.4 and vanilla HTML/CSS/JS (zero build step, zero framework lock-in, zero `backdrop-filter: blur()` FPS cost).

![StreetPulse Preview](./preview-sc-streetpulse.png)

## Features

- **0.00ms idle on foot**: event-driven vehicle entry (`CEventNetworkPlayerEnteredVehicle`) with a low-frequency fallback poll. The telemetry thread shuts down completely when you exit a vehicle.
- **Tactical matte NUI**: crisp `1px` borders, chamfered corners, `Barlow Condensed` + `Share Tech Mono` with `tabular-nums` (no horizontal number jitter), and zero blur shaders.
- **Rolling compass & location bar**: smooth 360-degree compass tape, cardinal + numeric bearing, primary street, cross street and human-readable zone names (all 90+ map zones mapped in `config.lua`).
- **Vehicle telemetry**: speed (`KM/H` or `MPH`, saved per player via KVP), 12-segment RPM bar, live gear readout and fuel level bar.
- **Seatbelt & overspeed alerts**: optional built-in seatbelt toggle (`B` keybind via `RegisterKeyMapping`, ignores bikes/boats/aircraft, optional windscreen ejection protection) and configurable per-zone speed limits.
- **Open source & standalone**: works out of the box on QBox, QBCore, ESX or custom frameworks with zero dependencies.

## Resmon

| State | Client | Server |
| :--- | :--- | :--- |
| On foot (idle) | `0.00ms` | `0.00ms` |
| Inside vehicle (active) | `0.01ms - 0.02ms` | `0.00ms` |

*(No server-side script is needed.)*

## Installation

1. Download the latest release or clone this repository into your `resources/` directory as `sc_streetpulse`.
2. Add `ensure sc_streetpulse` to your `server.cfg`.
3. Adjust defaults in `config.lua` (unit, accent `'amber'` or `'mono'`, cluster anchor, seatbelt module and per-zone speed limits).

## Commands & Keybinds

| Command / Key | Action |
| :--- | :--- |
| `B` (Keybind) / `/seatbelt` | Toggle seatbelt (cars, vans, trucks and SUVs) |
| `/spunit` | Switch between `KM/H` and `MPH` (persisted via KVP) |
| `/streetpulse` | Toggle HUD manually (shows compass on foot, or hides HUD in vehicle) |
| `/streetpulse kmh` or `mph` | Set speed unit directly |

## Exports

```lua
exports['sc_streetpulse']:ToggleHud()
exports['sc_streetpulse']:SetHudVisible(true)
exports['sc_streetpulse']:SetSpeedUnit('mph') -- 'kmh' or 'mph'
local buckled = exports['sc_streetpulse']:GetSeatbeltState()
exports['sc_streetpulse']:SetSeatbeltState(true)
```

## Browser Preview

Open `html/index.html?preview=1` directly in any browser to inspect or customize the CSS without restarting FiveM. Supported modes: `?preview=1` (cruise), `?preview=alert` (unbuckled + overspeed), `?preview=mph`, `?preview=foot`.

## License

MIT License. Free to use, edit and deploy on any FiveM server.

---

Built by **Suncoast Scripts**. Looking for tactical crime and vehicle mechanics built with the same 0.00ms standard?
- Interactive Browser Demo: https://pierre38610.github.io/suncoast-scripts/showcase.html
- Full 4-in-1 Suncoast Bundle: https://suncoast-scripts.tebex.store/package/7821849
- Support & Discord: https://discord.gg/TbbSP9E4Fw
