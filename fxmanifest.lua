fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'nexdev_rentals'
author 'nex.dev'
description 'Vehicle rental with server-enforced cooldown'
version '1.0.0'

ui_page 'web/dist/index.html'

shared_scripts {
    'config.lua',
}

client_scripts {
    'client/bridge.lua',
    'client/callback.lua',
    'client/main.lua',
}

server_scripts {
    'server/util.lua',
    'server/bridge.lua',
    'server/callback.lua',
    'server/main.lua',
}

files {
    'web/dist/index.html',
    'web/dist/assets/*',
}
