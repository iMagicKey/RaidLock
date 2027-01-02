# Raid Lock

**0.3.2-beta** · World of Warcraft: **Forever** 1.60.1–1.60.2 · Interface 16001, 16002 · MIT

A lightweight raid assistant for warlocks. Keep your raid supplied, coordinate tasks with other warlocks, and prepare for the next pull without a full raid ledger.

[CurseForge project](https://www.curseforge.com/wow/addons/raid-lock-raid-assistant) · Project ID 1921323.

## Features
- A single compact HUD with six independently collapsible sections: **No Healthstone** (confirmed missing / whole roster), **Soulstone** (remaining timers), **Soulstone cooldown**, **Soul Shards** (per-warlock count), **Curses**, and **Summon queue** (active count). Only the unknown HS count stays in the tooltip; unknowns are never treated as missing.
- Minimize to one strip via -/+, open the ... menu to lock/unlock movement or settings, resize from the lower-right handle (exact width and height are retained; reset restores auto-fit). Separate solo, party and raid auto-show rules. The same layout remains in combat; unavailable information is shown as a dash.
- Shared queue for group-chat requests such as `123` and `123 sum please`; configurable EN/RU exact phrases or trailing wildcard. Claims, invitations, release, completion and cancellation are synchronized. The queue opens inline in the HUD, and a player row opens request actions in a context menu.
- Soulstone coordination (planned recipient, readable actual caster/expiry, assigned cooldown, suggested backup), required-curse checklist. Portal and utility duty declarations are retired from the interface; wire fields remain compatible. Readiness, shard budgets, personal demon/weapon checks and optional statistics remain in the separate task panel.
- Seven localized settings categories, with all main HUD section switches in General, hover help, minimap launcher, automatic EN/RU game locale and manual override. Native square item/spell textures and `/rl icons` gallery.
- Optional visible HUD on other classes; permitted background owner-data sharing.

## Installation
1. Extract the release ZIP into **Forever**'s `Interface/AddOns` folder, resulting in `RaidLock/RaidLock.toc`.
2. Enable Raid Lock. `/rl` or `/raidlock` opens settings. Left-click the minimap icon to open a HUD hidden by a visibility rule, otherwise fold/unfold; right-click for settings, drag to move the icon. Fresh installs show in a party/raid, not solo; existing explicit rules are retained.
3. `/rl auto` restores automatic visibility; `/rl tasks` opens management; `/rl ready` opens a preparation summary; `/rl icons` opens the texture gallery; `/rl stats` opens readiness/statistics.
4. `/rl demo` previews sample data (`/rl demo ready` toggles a sample preparation check), `/rl sync` refreshes permitted reports, `/rl debug` prints non-identifying diagnostics, `/rl reset` resets position and size.

## Data accuracy and limitations
- Owner reports take precedence. An observed successful HS trade is an estimate for 15 minutes, not remote inventory access. Reports expire after 100 seconds. An unavailable inventory is unknown, not zero; bank contents are excluded, equipped reagent bags are included.
- Directly observed auras and owner-reported cooldowns depend on permitted game APIs. Unavailable observations are shown as dashes. Combat restrictions may delay updates or group messages.
- Summon claims describe coordination, not proven spell casts. Range is local to each warlock: only readable positive evidence means nearby; an unchecked result is unknown. Two separated positive observations after the claiming warlock's declared invitation close that worker's request. Manual completion remains available. A recipient prompt ending is not itself proof of arrival.
- Group-scoped tasks expire after 15 minutes. A current warlock may relay observed requests/closures if the origin leaves; claims are never relayed. Same-roster UI reload recovery uses a short (120 s) per-character snapshot and rejects changed group identities when known. Basic and extended RL1 messages remain compatible; use 0.3.2-beta on participating warlocks for consistent HUD and request handling.
- Shard budget in preparation is planning guidance; assignment and readiness declarations do not prove an active enemy debuff or cast. HS assignment controls are paused in the new HUD; legacy protocol data is retained for compatibility. No automated gameplay, public chat messages, protected actions, combat-log access or secret-value circumvention.
- The beta passes local mock tests. In-game verification of native textures, APIs and multiplayer remains pending. Designed for Forever, not Retail or Classic Era.

## Development and documentation
[English guide](RaidLock/README_EN.txt) · [Russian guide](RaidLock/README_RU.txt) · [Testing](docs/TESTING.md) · [Research](docs/RESEARCH.md) · [CurseForge description](docs/CURSEFORGE-DESCRIPTION.md)

Original Lua implementation. Run `texlua tests/test.lua`, `texlua tests/coordination.lua`, `texlua tests/readiness.lua` and `texlua tests/beta03.lua` (or Lua 5.4); `python3 tools/package.py` builds an install ZIP. See [release procedure](docs/RELEASE.md).

Source: https://github.com/iMagicKey/RaidLock · License: MIT.

## Interface illustrations
[HUD illustration](media/preview-hud.svg) · [Settings illustration](media/preview-settings.svg). These are sample-model layout illustrations, not in-client screenshots. Native texture rendering should be verified with `/rl icons`.
