# Raid Lock

**0.2.0-beta** · World of Warcraft: **Forever** 1.60.1–1.60.2 · Interface 16001, 16002 · MIT

A lightweight raid assistant for warlocks. Keep your raid supplied, coordinate tasks with other warlocks, and prepare for the next pull without a full raid ledger.

[CurseForge project](https://www.curseforge.com/wow/addons/raid-lock-raid-assistant) · Project ID 1921323.

## Features
- Missing Healthstones only by default; known owners are hidden. Unknown status is a collapsed count, not a shortage. Optional holders and owner-reported cooldowns.
- Active Soulstone recipients and remaining durations; stale observations marked with a tilde. Optional warlock SS cooldowns.
- Shared Soul Shards (including equipped reagent bag), carried HS/SS, utility curses, and duplicate assignment warnings.
- **Smart HUD:** separate solo, party and raid rules; a compact native-icon strip in combat; expanded preparation during Ready Checks and after a failed boss encounter. Manual show/hide lasts for the current context instead of permanently disabling the HUD.
- **Raid tasks:** shared summon queue (including unambiguous English/Russian chat requests such as `123`), claim/release/complete/cancel, HS distribution by raid subgroup, planned SS recipients distinct from observed auras.
- **Preparation:** confirmed and unknown HS, SS coverage/expiry, assignment conflicts, pending summons and a Shard budget with configurable reserve per warlock. Optional personal demon, Demonic Sacrifice, Firestone/Spellstone checks and local session statistics.
- Eight settings categories with hover help, a movable/scalable HUD, minimap launcher and automatic EN/RU game locale.
- Native item/spell textures (square sizing and symmetric crop); in-client texture gallery with IDs/paths for troubleshooting.
- Optional non-warlock visible HUD; non-warlock background data sharing.

## Installation
1. Download the release ZIP and extract into **Forever**'s `Interface/AddOns` folder, resulting in `RaidLock/RaidLock.toc`.
2. Enable Raid Lock. `/rl` or `/raidlock` opens settings. Left-click the minimap icon to show/hide the HUD, right-click for settings, drag to move.
3. `/rl auto` restores automatic visibility; `/rl tasks` opens raid tasks; `/rl ready` opens a manual readiness summary; `/rl icons` opens the texture gallery; `/rl stats` opens the readiness/statistics page. Enable session statistics to see counters.
4. `/rl demo` previews sample data, `/rl sync` refreshes permitted reports, `/rl debug` prints non-identifying diagnostics, `/rl reset` resets position. New installs show the HUD in parties/raids, not solo; existing explicit visibility settings are retained.

## Data accuracy
- Direct owner reports take precedence. An observed successful HS trade is an estimated issue for 15 minutes, not remote inventory access. Reports expire after 100 seconds. An unavailable inventory is unknown, not zero; bank contents are excluded.
- Optional cooldowns and directly observed auras depend on permitted game APIs. A tilde marks last known information. In combat, aura/cooldown data or communications may be restricted; updates resume when allowed. An unknown remote item or aura is never treated as confirmed missing.
- The summon queue and curse/HS/SS assignments describe player intentions, not automatic actions or proof of a cast, teleport or aura. All participants need the updated version for new coordination features; the basic RL1 reports remain compatible with older peers.
- Shard budget is planning guidance: known demand and available stock are separate from incomplete reports. Personal utility expectations are configurable; unavailable API values remain unknown. Session statistics are local, transient, net bag changes and observed events/manual marks, not a combat log.
- No automatic gameplay, public chat messages, protected actions, combat-log access or secret-value circumvention. Designed for Forever, not Retail or Classic Era.
- This beta passes local mock tests. In-game verification of the new modules and actual client textures is still pending.

## Development and documentation
[English guide](RaidLock/README_EN.txt) · [Russian guide](RaidLock/README_RU.txt) · [Testing](docs/TESTING.md) · [Research](docs/RESEARCH.md) · [CurseForge description](docs/CURSEFORGE-DESCRIPTION.md)

Original Lua implementation. Run `texlua tests/test.lua`, `texlua tests/coordination.lua` and `texlua tests/readiness.lua` (or Lua 5.4); `python3 tools/package.py` builds an install ZIP. See [release procedure](docs/RELEASE.md).

Source: https://github.com/iMagicKey/RaidLock · License: MIT.

## Interface illustrations
[HUD illustration](media/preview-hud.svg) · [Settings illustration](media/preview-settings.svg). These are sample-model layout illustrations, not in-client screenshots. Native texture rendering should be verified with `/rl icons`.
