# Raid Lock

**0.1.1-beta** · World of Warcraft: **Forever** 1.60.1–1.60.2 · Interface 16001, 16002 · MIT

A lightweight, configurable raid assistant for warlocks. Keep the raid supplied, coordinate curses and track Soulstones without a full raid ledger.

[CurseForge project preview](https://www.curseforge.com/wow/addons/raid-lock-raid-assistant/preview) · Project ID 1921323.

The dual TOC targets the current Forever client versions; actual client behavior remains unverified.

## Features
- Missing Healthstones only by default; known owners are hidden. Unknown status is a collapsed count, not a shortage.
- Active Soulstone recipients and remaining duration. A tilde marks the last known observation when aura data becomes restricted or stale.
- Share successful HS trade observations, owner reports, Soul Shards/HS/SS stock and chosen curses between installed group members. No external service.
- Optional per-player HS and warlock SS cooldowns, detail stock rows, and compact curse assignments with duplicate utility-curse warnings.
- English and Russian; automatic game language or manual selection; movable, scalable HUD; preview mode.
- Non-warlock background mode (optional visible HUD and sharing).

## Installation
1. Download the install ZIP from the release (or build it with `python3 tools/package.py`).
2. Extract into **Forever**'s `Interface/AddOns` folder, resulting in `RaidLock/RaidLock.toc`.
3. Enable Raid Lock in the addon panel. Use `/raidlock` or `/rl` to configure.
4. `/rl demo` previews sample rows; `/rl sync` refreshes permitted data; `/rl debug` prints non-identifying diagnostics. `/rl toggle` and `/rl reset` control the HUD.

## What this beta can and cannot know
- Owner reports are preferred to history. An observed successful trade provides an **estimated** HS presence for 15 minutes; the recipient's newer owner report wins. No addon on giver or recipient means unknown, not missing.
- Remote item cooldowns are never read directly. Optional timers are derived from allowed owner item cooldown/cast data; some items may disappear before the client can report cooldown. Unknown is explicit. Fresh peer reports expire after 100 seconds.
- SS auras are read only when readable/visible out of combat. An observed expiry is retained when restricted, but actual early loss/resurrection may only become known after combat. No restricted combat-log registrations or secret value workarounds.
- Messages are queued during chat lockdown and refreshed when allowed. In-combat updates are not guaranteed. Curse selection is a declaration, not a cast or proof of application.
- Forever has modern restrictions despite its classic setting. This beta is **not** for Classic Era, TBC, or Retail. Local tests are not live-game verification. No Blizzard endorsement.

## Documentation

[English guide](RaidLock/README_EN.txt) · [Localized Russian in-game guide](RaidLock/README_RU.txt) · [Testing](docs/TESTING.md) · [CurseForge description](docs/CURSEFORGE-DESCRIPTION.md) · [Research](docs/RESEARCH.md)

## Development
Original Lua implementation. No bundled libraries or copied addon code. Run `lua5.4 tests/test.lua` (or `texlua tests/test.lua`), then `python3 tools/package.py`. See [release procedure](docs/RELEASE.md).

Source: https://github.com/iMagicKey/RaidLock · License: MIT.

## Interface previews

Illustrative renders from the addon's demo model and settings layout, not live-game screenshots. Actual game textures and fonts differ.

![Compact HUD preview](media/preview-hud.png)

![Settings preview](media/preview-settings.png)
