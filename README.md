# Favorites

A shared favorite-slot applet for a Logitech Squeezebox Radio or UE Smart Radio
running the [UE Smart Radio Toolkit](https://github.com/HieronymusFox/ue-smart-radio-toolkit)
with the Standalone Radio Apps package. Applets store entries in preset slots
1-6; the Favorites screen shows every slot and every entry in one place
(Settings > Favorites), whichever applet saved it.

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

The radio needs Community Firmware 9.0.2, Standalone Radio Apps 1.0.21 or newer
and the UE Smart Radio Toolkit 1.1.80 or newer. Install it from the Toolkit's
**3rd party packages** card: copy the package zip to the Toolkit's packages
folder, select it and install.

Install it together with clients that use it (Subsonic, Audiobookshelf). For
those applets Favorites is an optional requirement: they work without it for
browsing and playback, but their favorite slots need this package and holding a
preset key without it shows a message saying it is not installed.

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

## Related applets

These applets use the same UE Smart Radio Toolkit and Standalone Radio Apps
packages. Each has its own repository:

| Applet | What it does | Repository |
|---|---|---|
| Favorites | Shared favorite slots for preset keys (this applet) | <https://github.com/ChrisS85/ue-favorites> |
| Subsonic | Subsonic / OpenSubsonic music, podcast and radio client | <https://github.com/ChrisS85/ue-subsonic> |
| Audiobookshelf | Audiobookshelf client with progress sync | <https://github.com/ChrisS85/ue-audiobooks> |
| UPnP Renderer | UPnP / DLNA MediaRenderer for the radio | <https://github.com/ChrisS85/ue-upnp-renderer> |