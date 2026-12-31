# Favorites

A shared favorite-slot applet for the UE Smart Radio Toolkit / Standalone
Radio stack. Applets store entries in preset slots 1-6; the Favorites screen
shows every slot and every entry in one place (Settings > Favorites), whichever
applet saved it.

An entry names the applet that can open it (`source`) and carries that applet's
own data, so this applet does not need to know what a Subsonic playlist or an
Audiobookshelf book is. A slot holds a list of entries:

- A short press of a preset key opens its slot (directly for one entry, with a
  chooser for several).
- An empty slot leaves the key to the applet's old handler and to Standalone
  Radio's station presets.
- Holding a preset key stays with the applet whose screen is in front; that
  applet saves into this store through the services below.

## Install

Requires the UE Smart Radio Toolkit 1.1.80 or newer and the Standalone Radio
Apps package 1.0.21 or newer on the radio. Copy the zip into the Toolkit's
packages folder and install it on the card **3rd party packages**.

Install it together with clients that use it (Subsonic, Audiobookshelf). Those
applets require this package for favorite slots and show a message saying it is
not installed when it is missing.

## Services

Services are called through `appletManager:callService(name, ...)` and return
nil when the applet is not loaded. Slots are 1 to 6.

| Service | Arguments | Result |
|---|---|---|
| `favoritesEntries` | slot | array of entries (copies) |
| `favoritesAdd` | slot, entry | true when added, false on duplicate |
| `favoritesReplace` | slot, entry | clears the slot, stores one entry |
| `favoritesUpdate` | slot, index, entry | replaces the entry at index |
| `favoritesRemove` | slot, index | removes one entry |
| `favoritesClear` | slot | empties the slot |
| `favoritesMove` | slot, index, delta | moves an entry up (-1) or down (+1) |
| `favoritesRemoveAccount` | source, account | drops one applet account's entries |
| `favoritesRemoveSource` | source | drops all entries of one applet |
| `favoritesShow` | | opens the slot overview |
| `favoritesShowSlot` | slot | opens one slot |

An entry is a plain table:

```lua
{
    source = "subsonic",       -- required: the applet that opens the entry
    title = "Rock, Metal",     -- shown in the menus
    kind = "playlist",         -- optional, for the source applet
    id = "shared:...",         -- optional
    account = "s1",            -- optional: server/login id
    data = { ... },            -- optional: the source applet's own payload
}
```

An applet opens its entries by publishing a service named
`<source>OpenFavorite(entry, slot, index)`. It returns `false` (or raises) when it
cannot open the entry; Favorites then shows an error instead of failing
silently. `appletManager:hasService` is checked first, so a saved entry whose
applet was removed reports "not installed" instead of disappearing.

## Files

```
favorites-1.0.1
    package.ini
    README.md
    LICENSE
    Favorites
        FavoritesMeta.lua       Settings row, services, defaults
        FavoritesApplet.lua     menu, preset keys, service implementations
        FavoritesAccounts.lua   slot store rules
        strings.txt             UI strings
```