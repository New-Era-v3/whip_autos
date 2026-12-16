fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'whip_autos'
description 'Whiplash — a vehicle customisation shop, and bolt-on power: a turbo that spools, a nitrous bottle, every car\'s top speed and how long its gears take. The worked example of a whip satellite.'
author 'Whippy'
version '1.0.4'
whip_updates 'WHIPFX/whip_autos'   -- whip_core checks this repository's releases for a newer version

-- power (turbo, nitrous, top speed, shift time): client/power/, server/power/, and the Power section
-- at the end of config.lua

shared_script '@whip_core/lib/satellite.lua'
shared_script 'config.lua'
shared_script 'shared/shop.lua'
shared_script 'shared/tuning.lua'
shared_script 'shared/power.lua'      -- the turbo, nitrous and vehicle-class settings
shared_script 'shared/settings.lua'   -- config.lua as a page in /whip → Settings; after config.lua and power.lua
shared_script 'shared/goals.lua'      -- the Director's Customise Vehicle goal
shared_script 'shared/director.lua'   -- the Director's Force Open Whiplash task

server_scripts {
    'server/main.lua',
    'server/director.lua',  -- the Director's cards (Customise Vehicle, Force Open Whiplash)
    'server/engines.lua',   -- the engine swap list (engines.json)
    'server/tuning.lua',    -- tuning prices, saved on the car
    'server/order.lua',     -- work orders: the basket goes to a mechanic instead of being paid and fitted
    'server/look.lua',      -- a Director car's Whiplash look; after tuning.lua
    'server/dev.lua',       -- developer tools, not part of the shop
    -- power: the turbo and the nitrous bottle
    'server/power/turbo.lua',
    'server/power/nitrous.lua',
}

client_scripts {
    '@whip_core/lib/cost.lua',   -- timing for whip_core's /whipcost
    'client/boxfit.lua',    -- framing any car for the camera
    'client/camera.lua',
    'client/catalogue.lua',
    'client/tuning.lua',    -- before session.lua
    'client/session.lua',
    'client/director.lua',  -- the Director opening Whiplash, and a goal's checklist
    'client/look.lua',      -- the world builder's Whiplash button
    'client/ui.lua',
    'client/main.lua',
    'client/dev.lua',       -- /whiplash* developer commands, not part of the shop
    -- power
    'client/power/handling.lua',    -- the turbo's and nitrous's torque on the car
    'client/power/turbo.lua',
    'client/power/nitrous.lua',
    'client/power/top_speed.lua',   -- every car's top speed raised (Config.TopSpeedBonusMph)
    'client/power/shift_time.lua',  -- every gear change slower, per vehicle class (Config.ShiftTimeByClass)
    'client/power/gearbox.lua',     -- when it changes gear, from how hard the car is driven (Config.Gearbox)
}

-- The Nitrous Bottle item's prop, whip_nitro_bottle: the bottle in the item's picture, one of the Arena War Issi's
-- boost bottles, which the game only has as a car part. stream/ holds it for Legacy, stream_enhanced/ for Enhanced.
-- A streamed .ytyp loads by its name, so no stream/ file goes in files below: on Enhanced, which streams
-- stream_enhanced/, a listed stream/ file would be packed into the resource's own files and it would not start.
data_file 'DLC_ITYP_REQUEST' 'stream_enhanced/whip_nitro_bottle.ytyp'

ui_page 'html/index.html'

-- only this resource's page may call its NUI callbacks
nui_callback_strict_mode 'true'

-- the shop's page; one line per folder, no * in a folder name
files {
    'html/index.html',
    'html/js/*.js',
    'html/img/wheels/*.webp',
    'html/img/mods/*.webp',
    'html/img/art/*.webp',
    'html/img/art/*.svg',
    'html/img/pad/*.svg',   -- controller button pictures
    'html/fonts/*.woff2',
    'html/img/items/*.webp',   -- the nitrous bottle's inventory picture
}

-- the WHIPLASH shop building in Burton is the separate resource whip_autos_shop

-- Chameleon paints (161-222) need the separate resource chameleon_paint, or they turn a car black

dependencies { 'whip_core' }
whip_requires '1.0'   -- the whip_core it is built for: the setup report flags an older one
