fx_version 'cerulean'
game 'gta5'
lua54 'yes'

author 'Suncoast Scripts'
name 'sc_streetpulse'
description 'StreetPulse - 0.00ms Tactical Diegetic Street, Compass & Speedometer HUD (Standalone)'
version '1.0.0'

ui_page 'html/index.html'

files {
    'html/index.html',
    'html/style.css',
    'html/app.js'
}

shared_scripts {
    'config.lua'
}

client_scripts {
    'client/main.lua'
}
