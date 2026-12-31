-- Radio-local favorite slots shared by applets.
--
-- The store is a list of entries per preset slot (1-6). Every entry names the
-- applet that can open it in `source`; the rest is that applet's payload
-- (`data`), so this module never needs to know what a playlist or a book is.
-- Each saved item is copied in and out so one applet cannot mutate another's
-- table through a shared reference.
local string = require("string")
local table = require("table")
local math = require("math")
local ipairs, pairs, type, tostring, tonumber = ipairs, pairs, type, tostring, tonumber

local M = {}

local function copyValue(value, seen)
	if type(value) ~= "table" then return value end
	seen = seen or {}
	if seen[value] then return seen[value] end
	local copy = {}
	seen[value] = copy
	for key, item in pairs(value) do
		if type(key) ~= "table" then
			copy[key] = copyValue(item, seen)
		end
	end
	return copy
end

function M.copy(value)
	return copyValue(value)
end

local function slotKey(slot)
	slot = tonumber(slot)
	if not slot or slot < 1 or slot > 6 or slot ~= math.floor(slot) then return nil end
	return tostring(slot)
end

function M.normalizeEntry(entry)
	if type(entry) ~= "table" then return nil end
	local source = tostring(entry.source or "")
	if source == "" then return nil end
	local copy = copyValue(entry)
	copy.source = source
	copy.title = tostring(entry.title or entry.name or entry.label or "?")
	return copy
end

local function sameEntry(a, b)
	if tostring(a.source or "") ~= tostring(b.source or "") then return false end
	if tostring(a.kind or "") ~= tostring(b.kind or "") then return false end
	if tostring(a.account or "") ~= tostring(b.account or "") then return false end
	if a.id ~= nil or b.id ~= nil then
		return tostring(a.id or "") == tostring(b.id or "")
	end
	return tostring(a.title or "") == tostring(b.title or "")
end

-- The stored list itself (for the applet's own editing); callers outside the
-- applet use entries() and get copies.
function M.list(settings, slot)
	local key = slotKey(slot)
	if not key or type(settings) ~= "table" or type(settings.lists) ~= "table" then return nil end
	local list = settings.lists[key]
	if type(list) ~= "table" or #list == 0 then return nil end
	return list
end

function M.entries(settings, slot)
	local list = M.list(settings, slot)
	if not list then return {} end
	return copyValue(list)
end

function M.add(settings, slot, entry)
	local key = slotKey(slot)
	entry = M.normalizeEntry(entry)
	if not key or not entry or type(settings) ~= "table" then return false end
	settings.lists = settings.lists or {}
	local list = settings.lists[key] or {}
	settings.lists[key] = list
	for _, existing in ipairs(list) do
		if sameEntry(existing, entry) then return false end
	end
	list[#list + 1] = entry
	return true
end

function M.replace(settings, slot, entry)
	local key = slotKey(slot)
	entry = M.normalizeEntry(entry)
	if not key or not entry or type(settings) ~= "table" then return false end
	settings.lists = settings.lists or {}
	settings.lists[key] = { entry }
	return true
end

function M.update(settings, slot, index, entry)
	local key = slotKey(slot)
	entry = M.normalizeEntry(entry)
	local list = M.list(settings, slot)
	if not key or not entry or not list or not list[index] then return false end
	settings.lists[key] = list
	list[index] = entry
	return true
end

function M.remove(settings, slot, index)
	local key = slotKey(slot)
	local list = M.list(settings, slot)
	if not key or not list or not list[index] then return false end
	table.remove(list, index)
	if #list == 0 then settings.lists[key] = nil end
	return true
end

function M.clear(settings, slot)
	local key = slotKey(slot)
	if not key or type(settings) ~= "table" then return false end
	if type(settings.lists) == "table" then
		settings.lists[key] = nil
	end
	return true
end

function M.move(settings, slot, index, delta)
	local key = slotKey(slot)
	local list = M.list(settings, slot)
	if not key or not list or not list[index] then return false end
	local target = index + (tonumber(delta) or 0)
	if target < 1 or target > #list then return false end
	list[index], list[target] = list[target], list[index]
	settings.lists[key] = list
	return true
end

-- Drop every entry of one applet account (a deleted server says goodbye).
function M.removeAccount(settings, source, account)
	local removed = 0
	if type(settings) ~= "table" or type(settings.lists) ~= "table" then return 0 end
	for slot, list in pairs(settings.lists) do
		if type(list) == "table" then
			local kept = {}
			for _, entry in ipairs(list) do
				if entry.source == source and entry.account == account then
					removed = removed + 1
				else
					kept[#kept + 1] = entry
				end
			end
			if #kept == 0 then
				settings.lists[slot] = nil
			elseif #kept ~= #list then
				settings.lists[slot] = kept
			end
		end
	end
	return removed
end

function M.removeSource(settings, source)
	local removed = 0
	if type(settings) ~= "table" or type(settings.lists) ~= "table" then return 0 end
	for slot, list in pairs(settings.lists) do
		if type(list) == "table" then
			local kept = {}
			for _, entry in ipairs(list) do
				if entry.source == source then
					removed = removed + 1
				else
					kept[#kept + 1] = entry
				end
			end
			if #kept == 0 then
				settings.lists[slot] = nil
			elseif #kept ~= #list then
				settings.lists[slot] = kept
			end
		end
	end
	return removed
end

return M