--[[ Favorites - radio-local favorite slots shared by applets.

Favorites owns slots 1-6 for every applet that registers as a source. A slot
holds a list of entries; an entry says which applet opens it (`source`) and
carries that applet's data. A short press of a preset key opens its slot (a
chooser when the slot holds more than one entry); holding a key stays with the
applet whose screen is in front, which saves into this store through the
published favorites services. An empty slot leaves the key to Standalone Radio
and the legacy handlers.
--]]

local oo                = require("loop.simple")
local string            = require("string")
local table             = require("table")
local Applet            = require("jive.Applet")
local Framework         = require("jive.ui.Framework")
local Window            = require("jive.ui.Window")
local SimpleMenu        = require("jive.ui.SimpleMenu")
local ContextMenuWindow = require("jive.ui.ContextMenuWindow")
local Textarea          = require("jive.ui.Textarea")
local Timer             = require("jive.ui.Timer")
local log               = require("jive.utils.log").logger("applet.Favorites")
local Accounts          = require("applets.Favorites.FavoritesAccounts")

local jiveMain = jiveMain
local appletManager = appletManager
local tostring, tonumber, pairs, ipairs, type, pcall = tostring, tonumber, pairs, ipairs, type, pcall
local math = require("math")
local require = require

module(..., Framework.constants)
oo.class(_M, Applet)

local _showSlot

local function _text(self, token)
	local value = self:string(token)
	if type(value) == "table" then return value.str or token end
	return value
end

local function _format(self, token, ...)
	local value = self:string(token, ...)
	if type(value) == "table" then return tostring(value.str or token) end
	return tostring(value)
end

local function _slotTitle(self, slot)
	return _format(self, "FAVORITES_SLOT", tostring(slot))
end

local function _message(self, token, detail)
	local title = detail and _format(self, token, tostring(detail)) or _text(self, token)
	local window = Window("text_list", title)
	window:addWidget(Textarea("text", ""))
	window._favorites = true
	self:tieAndShowWindow(window)
	return window
end

local function _entryLabel(entry)
	if entry and entry.title and entry.title ~= "" then return tostring(entry.title) end
	return "?"
end

-- The opener service an applet publishes for its own entries, e.g. Subsonic
-- registers subsonicOpenFavorite(entry, slot).
local function _openerName(source)
	local value = tostring(source or "")
	if value == "" then return nil end
	return value .. "OpenFavorite"
end

local function _openEntry(self, entry, slot, index)
	local opener = _openerName(entry and entry.source)
	if not opener then return false end
	local has = appletManager.hasService and appletManager:hasService(opener)
	if not has then
		_message(self, "FAVORITES_SOURCE_MISSING", entry.source)
		return false
	end
	local ok, opened = pcall(function()
		return appletManager:callService(opener, Accounts.copy(entry), slot, index)
	end)
	if not ok then
		log:warn("Favorites: opener ", opener, " failed: ", tostring(opened))
		_message(self, "FAVORITES_OPEN_FAILED", entry.source)
		return false
	end
	if opened == false then
		_message(self, "FAVORITES_OPEN_FAILED", entry.source)
		return false
	end
	return true
end

local function _showMenu(self, title, entries, activate, more)
	local window = Window("text_list", title)
	local menu = SimpleMenu("menu")
	menu:setComparator(SimpleMenu.itemComparatorWeightAlpha)
	for index, entry in ipairs(entries) do
		local selected, selectedIndex = entry, index
		menu:addItem({
			text = entry.label or "?",
			weight = index,
			sound = "WINDOWSHOW",
			callback = function() return activate(selected, selectedIndex) end,
		})
	end
	if more and #entries > 0 then
		window:addActionListener("add", menu, function(selectedMenu)
			local index = selectedMenu:getSelectedIndex()
			if index then return more(entries[index], index) end
			return EVENT_CONSUME
		end)
	end
	window:addWidget(menu)
	window._favorites = true
	self:tieAndShowWindow(window)
	return window
end

local function _entryContext(self, slot, row, index, parentWindow)
	local window = ContextMenuWindow(_entryLabel(row.entry))
	local menu = SimpleMenu("menu")
	menu:addItem({ text = self:string("FAVORITES_OPEN"), weight = 1, callback = function()
		window:hide()
		_openEntry(self, row.entry, slot, index)
		return EVENT_CONSUME
	end })
	menu:addItem({ text = self:string("FAVORITES_MOVE_UP"), weight = 2, callback = function()
		window:hide()
		if Accounts.move(self:getSettings(), slot, index, -1) then self:storeSettings() end
		if parentWindow then parentWindow:hide() end
		_showSlot(self, slot)
		return EVENT_CONSUME
	end })
	menu:addItem({ text = self:string("FAVORITES_MOVE_DOWN"), weight = 3, callback = function()
		window:hide()
		if Accounts.move(self:getSettings(), slot, index, 1) then self:storeSettings() end
		if parentWindow then parentWindow:hide() end
		_showSlot(self, slot)
		return EVENT_CONSUME
	end })
	menu:addItem({ text = self:string("FAVORITES_REMOVE"), weight = 4, callback = function()
		window:hide()
		if Accounts.remove(self:getSettings(), slot, index) then self:storeSettings() end
		if parentWindow then parentWindow:hide() end
		_showSlot(self, slot)
		return EVENT_CONSUME
	end })
	window:addWidget(menu)
	window:show(Window.transitionFadeIn)
	return EVENT_CONSUME
end

_showSlot = function(self, slot)
	local list = Accounts.list(self:getSettings(), slot)
	local title = _slotTitle(self, slot)
	if not list then
		local window = Window("text_list", title)
		window:addWidget(Textarea("text", _text(self, "FAVORITES_EMPTY")))
		window._favorites = true
		self:tieAndShowWindow(window)
		return window
	end
	local entries = {}
	for index, entry in ipairs(list) do
		entries[index] = { label = _entryLabel(entry), entry = entry, index = index }
	end
	local parentWindow
	parentWindow = _showMenu(self, title, entries, function(row)
		_openEntry(self, row.entry, slot, row.index)
	end, function(row, index)
		return _entryContext(self, slot, row, index, parentWindow)
	end)
	return parentWindow
end

function favoritesShow(self)
	return self:show()
end

function favoritesShowSlot(self, slot)
	return _showSlot(self, slot)
end

function show(self)
	local settings = self:getSettings()
	local entries = {}
	for slot = 1, 6 do
		local list = Accounts.list(settings, slot)
		local label
		if not list then
			label = _format(self, "FAVORITES_SLOT_EMPTY", tostring(slot))
		elseif #list == 1 then
			label = _format(self, "FAVORITES_SLOT_ONE", tostring(slot), _entryLabel(list[1]))
		else
			label = _format(self, "FAVORITES_SLOT_MANY", tostring(slot), tostring(#list))
		end
		entries[#entries + 1] = { label = label, slot = slot }
	end
	return _showMenu(self, _text(self, "FAVORITES"), entries, function(entry)
		_showSlot(self, entry.slot)
	end)
end

-- Services ------------------------------------------------------------------

function favoritesEntries(self, slot)
	return Accounts.entries(self:getSettings(), slot)
end

function favoritesAdd(self, slot, entry)
	local settings = self:getSettings()
	local added = Accounts.add(settings, slot, entry)
	if added then self:storeSettings() end
	return added
end

function favoritesReplace(self, slot, entry)
	local settings = self:getSettings()
	local replaced = Accounts.replace(settings, slot, entry)
	if replaced then self:storeSettings() end
	return replaced
end

function favoritesUpdate(self, slot, index, entry)
	local settings = self:getSettings()
	local updated = Accounts.update(settings, slot, index, entry)
	if updated then self:storeSettings() end
	return updated
end

function favoritesRemove(self, slot, index)
	local settings = self:getSettings()
	local removed = Accounts.remove(settings, slot, index)
	if removed then self:storeSettings() end
	return removed
end

function favoritesClear(self, slot)
	local settings = self:getSettings()
	local cleared = Accounts.clear(settings, slot)
	if cleared then self:storeSettings() end
	return cleared
end

function favoritesMove(self, slot, index, delta)
	local settings = self:getSettings()
	local moved = Accounts.move(settings, slot, index, delta)
	if moved then self:storeSettings() end
	return moved
end

function favoritesRemoveAccount(self, source, account)
	local settings = self:getSettings()
	local removed = Accounts.removeAccount(settings, source, account)
	if removed > 0 then self:storeSettings() end
	return removed
end

function favoritesRemoveSource(self, source)
	local settings = self:getSettings()
	local removed = Accounts.removeSource(settings, source)
	if removed > 0 then self:storeSettings() end
	return removed
end

-- Key handling --------------------------------------------------------------

local function _actionExists(name)
	local ok, index = pcall(function() return Framework:_getActionEventIndexByName(name) end)
	return ok and index ~= nil
end

local function _pressPreset(self, slot)
	local list = Accounts.list(self:getSettings(), slot)
	if not list then return EVENT_UNUSED end
	if #list == 1 then
		_openEntry(self, list[1], slot, 1)
		return EVENT_CONSUME
	end
	local entries = {}
	for index, entry in ipairs(list) do
		entries[index] = { label = _entryLabel(entry), entry = entry, index = index }
	end
	_showMenu(self, _slotTitle(self, slot), entries, function(row)
		_openEntry(self, row.entry, slot, row.index)
	end)
	return EVENT_CONSUME
end

function _installPresetKeys(self)
	if self.presetKeysInstalled then return true end
	for slot = 1, 6 do
		if not _actionExists("play_preset_" .. slot) then return false end
	end
	local handles = {}
	for slot = 1, 6 do
		local number = slot
		handles[#handles + 1] = Framework:addActionListener("play_preset_" .. number, self,
			function(applet) return _pressPreset(applet, number) end, -0.05)
	end
	self.presetKeyHandles = handles
	self.presetKeysInstalled = true
	log:warn("Favorites: preset keys 1-6 are watched")
	return true
end

function free(self)
	return false
end

function init(self)
	self.presetKeysInstalled = false
	self.presetKeyHandles = {}
	local attempts = 0
	local install
	install = function()
		if self:_installPresetKeys() then return end
		attempts = attempts + 1
		if attempts <= 20 then
			local timer
			timer = Timer(3000, install, true)
			timer:start()
		end
	end
	install()
end