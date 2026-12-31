-- FavoritesMeta.lua - Home entry and the published favorites services.
local oo         = require("loop.simple")
local AppletMeta = require("jive.AppletMeta")
local jiveMain   = jiveMain
local appletManager = appletManager
local pcall, require = pcall, require

module(...)
oo.class(_M, AppletMeta)

function jiveVersion(meta)
	return 1, 1
end

function defaultSettings(meta)
	return {
		lists = {},
	}
end

function registerApplet(meta)
	meta:registerService("favoritesEntries")
	meta:registerService("favoritesAdd")
	meta:registerService("favoritesReplace")
	meta:registerService("favoritesUpdate")
	meta:registerService("favoritesRemove")
	meta:registerService("favoritesClear")
	meta:registerService("favoritesMove")
	meta:registerService("favoritesRemoveAccount")
	meta:registerService("favoritesRemoveSource")
	meta:registerService("favoritesShow")
	meta:registerService("favoritesShowSlot")
end

function configureApplet(meta)
	jiveMain:addItem(meta:menuItem("FavoritesMenu", "home", "FAVORITES",
		function(applet) applet:show() end, 51, nil, "hm_myApps"))
	-- Stay loaded so the preset key listener and the services exist before the
	-- screen is opened for the first time.
	appletManager:loadApplet("Favorites")
end