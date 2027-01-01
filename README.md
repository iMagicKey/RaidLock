# Raid Lock

**0.3.0-beta** · World of Warcraft: **Forever** 1.60.1–1.60.2 · Interface 16001, 16002 · MIT

A lightweight raid assistant for warlocks. Keep your raid supplied, coordinate tasks with other warlocks, and prepare for the next pull without a full raid ledger.

[CurseForge project](https://www.curseforge.com/wow/addons/raid-lock-raid-assistant) · Project ID 1921323.

## Features
- Missing Healthstones only by default; known owners are hidden. Unknown status is a collapsed count, not a shortage. Optional holders and owner-reported cooldowns.
- Active Soulstone recipients and remaining durations; stale observations marked with a tilde. Optional warlock SS cooldowns.
- Shared Soul Shards (including equipped reagent bag), carried HS/SS, utility curses, and duplicate assignment warnings.
- **My Tasks HUD:** personal HS work (up to three priority names), unknown count, active SS, assigned curse, own Shard estimate and pending summons. Click for full details; turn My Tasks off for the original detailed HUD.
- **Smart HUD:** separate solo, party and raid rules; a compact native-icon strip in combat; expanded preparation during Ready Checks and after a failed boss encounter. Manual show/hide lasts for the current context instead of permanently disabling the HUD.
- **Raid tasks:** shared HS and summon queues (exact EN/RU requests such as `hs`, `хс`, `123`), explicit claims, multi-subgroup responsibility, assigned-role priority and clickable roster picker. Summon invitations and recipient prompt reports are separate from manually confirmed completion.
- **SS coordination:** planned recipient, actual readable caster and expiry, assigned caster cooldown and suggested backup when a ready stone is reported.
- **Utility:** synchronized declared Portal of Summoning provider and guarded learned spell/CD checks; optional Imp/Blood Pact, Banish, Spell Lock, Devour Magic and Fear duties with group or target mark.
- **Preparation:** confirmed and unknown HS, SS coverage/expiry, assignment conflicts, pending summons and a Shard budget and individual task costs with synchronized personal reserves, configurable required-curse checklist and explicit no-curse-duty declaration. Optional personal demon, Demonic Sacrifice, Firestone/Spellstone checks and local session statistics.
- Eight settings categories with hover help, a movable/scalable HUD, minimap launcher and automatic EN/RU game locale.
- Native item/spell textures (square sizing and symmetric crop); in-client texture gallery with IDs/paths for troubleshooting.
- Optional non-warlock visible HUD; non-warlock background data sharing.

## Installation
1. Download the release ZIP and extract into **Forever**'s `Interface/AddOns` folder, resulting in `RaidLock/RaidLock.toc`.
2. Enable Raid Lock. `/rl` or `/raidlock` opens settings. Left-click the minimap icon to show/hide the HUD, right-click for settings, drag to move.
3. `/rl auto` restores automatic visibility; `/rl tasks` opens raid tasks; `/rl ready` opens a manual readiness summary; `/rl icons` opens the texture gallery; `/rl stats` opens the readiness/statistics page. Enable session statistics to see counters.
4. `/rl demo` previews sample data (`/rl demo ready` also toggles a sample preparation check), `/rl sync` refreshes permitted reports, `/rl debug` prints non-identifying diagnostics, `/rl reset` resets position. New installs show the HUD in parties/raids, not solo; existing explicit visibility settings are retained.

## Data accuracy
- Direct owner reports take precedence. An observed successful HS trade is an estimated issue for 15 minutes, not remote inventory access. Reports expire after 100 seconds. An unavailable inventory is unknown, not zero; bank contents are excluded.
- Optional cooldowns and directly observed auras depend on permitted game APIs. A tilde marks last known information. In combat, aura/cooldown data or communications may be restricted; updates resume when allowed. An unknown remote item or aura is never treated as confirmed missing.
- The summon queue and curse/HS/SS assignments describe player intentions, not automatic actions or proof of a cast, teleport or aura. All participating warlocks should update to 0.3.0-beta for multi-group plans, HS claims, prompt reports and other new tasks. The basic RL1 reports remain compatible with older peers; legacy X mirrors at most a single group. Assignment coverage is a plan, not evidence of an active enemy debuff. Required curses are a local configurable checklist.
- Group-scoped tasks expire after 15 minutes. A current warlock may relay observed requests/closures if the origin leaves; claims are never relayed. Same-roster UI reload recovery uses a short (120 s) per-character snapshot and rejects changed group identities when known. A roster change may prevent restore rather than guessing.
- Shard budget is planning guidance: known demand and available stock are separate from incomplete reports. Explicit HS requests remain separate from confirmed shortages. Portal costs are estimates from known spell variants and are reserved in addition to ordinary summon work; unknown reserve/stock is not treated as confirmed. Personal utility expectations are configurable; unavailable API values remain unknown. Session statistics are local, transient, net bag changes and observed events/manual marks, not a combat log.
- No automatic gameplay, public chat messages, protected actions, combat-log access or secret-value circumvention. Designed for Forever, not Retail or Classic Era.
- This beta passes local mock tests. In-game verification of the new modules and actual client textures is still pending.

## Development and documentation
[English guide](RaidLock/README_EN.txt) · [Russian guide](RaidLock/README_RU.txt) · [Testing](docs/TESTING.md) · [Research](docs/RESEARCH.md) · [CurseForge description](docs/CURSEFORGE-DESCRIPTION.md)

Original Lua implementation. Run `texlua tests/test.lua`, `texlua tests/coordination.lua`, `texlua tests/readiness.lua` and `texlua tests/beta03.lua` (or Lua 5.4); `python3 tools/package.py` builds an install ZIP. See [release procedure](docs/RELEASE.md).

Source: https://github.com/iMagicKey/RaidLock · License: MIT.

## Interface illustrations
[HUD illustration](media/preview-hud.svg) · [Settings illustration](media/preview-settings.svg). These are sample-model layout illustrations, not in-client screenshots. Native texture rendering should be verified with `/rl icons`.
