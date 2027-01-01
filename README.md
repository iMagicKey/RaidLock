# Raid Lock

**0.1.2-beta** · World of Warcraft: **Forever** 1.60.1–1.60.2 · Interface 16001, 16002 · MIT

A lightweight, configurable raid assistant for warlocks. Keep the raid supplied, coordinate curses and track Soulstones without a full raid ledger.

[CurseForge project](https://www.curseforge.com/wow/addons/raid-lock-raid-assistant) · Project ID 1921323.

The dual TOC targets both Forever client versions. The initial beta was installed in the live client; this hotfix has local checks and awaits live retesting.

## Features
- Missing Healthstones only by default; known owners are hidden. Unknown status is a collapsed count, not a shortage.
- Active Soulstone recipients and remaining duration. A tilde marks the last known observation when aura data becomes restricted or stale.
- Share successful HS trade observations, owner reports, Soul Shards/HS/SS stock and chosen curses between installed group members. No external service.
- Optional per-player HS and warlock SS cooldowns, detail stock rows, and compact curse assignments with duplicate utility-curse warnings.
- Categorized settings with hover help; separate solo, party and raid visibility rules, a persistent manual hide control, movable/scalable HUD and a minimap launcher.
- Official in-client spell icons and correct Forever curse identifiers. Direct selection with spell names; automatic English/Russian game-language selection and preview mode.
- Soul Shard counting includes the equipped reagent bag and uses the independent owner-item-count API when available.
- Non-warlock background mode (optional visible HUD and sharing).

## Installation
1. Download the install ZIP from the release (or build it with `python3 tools/package.py`).
2. Extract into **Forever**'s `Interface/AddOns` folder, resulting in `RaidLock/RaidLock.toc`.
3. Enable Raid Lock in the addon panel. Use `/raidlock` or `/rl` to configure. Left-click the minimap icon to show/hide the HUD; right-click to open settings. Drag the icon to move it.
4. `/rl demo` previews sample rows; `/rl sync` refreshes permitted data; `/rl debug` prints non-identifying diagnostics. `/rl toggle` and `/rl reset` control the HUD.

## What this beta can and cannot know
- Owner reports are preferred to history. An observed successful trade provides an **estimated** HS presence for 15 minutes; the recipient's newer owner report wins. No addon on giver or recipient means unknown, not missing.
- Remote item cooldowns are never read directly. Optional timers are derived from allowed owner item cooldown/cast data; some items may disappear before the client can report cooldown. Unknown is explicit. Fresh peer reports expire after 100 seconds.
- SS auras are read only when readable/visible out of combat. An observed expiry is retained when restricted, but actual early loss/resurrection may only become known after combat. No restricted combat-log registrations or secret value workarounds.
- An unreadable inventory is explicitly unknown; bank contents are excluded.
- Messages are queued during chat lockdown and refreshed when allowed. In-combat updates are not guaranteed. Curse selection is a declaration, not a cast or proof of application.
- Forever has modern restrictions despite its classic setting. This beta is **not** for Classic Era, TBC, or Retail. Local tests are not live-game verification. No Blizzard endorsement.

## Documentation

[English guide](RaidLock/README_EN.txt) · [Localized Russian in-game guide](RaidLock/README_RU.txt) · [Testing](docs/TESTING.md) · [CurseForge description](docs/CURSEFORGE-DESCRIPTION.md) · [Research](docs/RESEARCH.md)

## Development
Original Lua implementation. No bundled libraries or copied addon code. Run `lua5.4 tests/test.lua` (or `texlua tests/test.lua`), then `python3 tools/package.py`. See [release procedure](docs/RELEASE.md).

Source: https://github.com/iMagicKey/RaidLock · License: MIT.

## Interface previews

The following 0.1.2 illustrations are generated from the preview model and settings layout; icons are illustrative, not captured from a game client. Updated live-game screenshots will follow retesting.

[New HUD illustration](media/preview-hud.svg) · [New categorized settings illustration](media/preview-settings.svg)

[Previous beta HUD image](media/preview-hud.png) · [Previous beta settings image](media/preview-settings.png)
