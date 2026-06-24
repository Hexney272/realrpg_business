fx_version 'cerulean'
game 'gta5'

name 'realrpg-business'
description 'RealRPG - Complete Business Management System'
author 'RealRPG'
version '1.0.0'

lua54 'yes'

shared_scripts {
    '@ox_lib/init.lua',
    'shared/config.lua',
    'shared/utils.lua',
}

client_scripts {
    'bridge/client.lua',
    'client/main.lua',
    'client/nui.lua',
    'client/tablet.lua',
    'client/crafting.lua',
    'client/register.lua',
    'client/supply.lua',
    'client/placeables.lua',
    'client/zones.lua',
    'client/garages.lua',
    'client/elevators.lua',
    'client/placement.lua',
    'client/deliveries.lua',
    'client/pickups.lua',
    'client/media.lua',
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'bridge/server.lua',
    'server/main.lua',
    'server/business.lua',
    'server/employees.lua',
    'server/ranks.lua',
    'server/finances.lua',
    'server/items.lua',
    'server/crafting.lua',
    'server/sales.lua',
    'server/supply.lua',
    'server/placeables.lua',
    'server/zones.lua',
    'server/garages.lua',
    'server/elevators.lua',
    'server/orders.lua',
    'server/deliveries.lua',
    'server/hiring.lua',
    'server/media.lua',
    'server/callbacks.lua',
}

ui_page 'nui/dist/index.html'

files {
    'nui/dist/**/*',
}

dependencies {
    'ox_lib',
    'oxmysql',
    'ox_target',
    'ox_inventory',
}
