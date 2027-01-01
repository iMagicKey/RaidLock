# Raid Lock — your Warlock Raid Assistant

**Summary:** A compact WoW Forever warlock assistant with Healthstones, Soulstones, Shard reserves, Smart HUD, summon queue and synchronized raid assignments.

Raid Lock helps warlocks keep the raid supplied and coordinated without filling the screen with a roster table. Focus on the players who need attention, prepare for the next pull, then let the HUD shrink into compact native icons in combat.

**Target:** WoW Forever 1.60.1–1.60.2 (Interface 16001, 16002). **Version:** 0.2.0-beta. No dependencies.

## Smart HUD and preparation
- Independent solo, party and raid display rules; temporary manual show/hide and automatic recovery on a new group context.
- Compact combat icons with hover details; expanded preparation during Ready Check and after a failed boss encounter.
- Eight categorized settings pages with hover help, movable/scalable HUD and round minimap launcher.
- Automatic English/Russian client language selection, manual override and preview mode.

## Stones, supplies and curses
- Confirmed missing Healthstones by default; unknown states separate. Share successful trade estimates and direct inventory reports.
- Active Soulstone recipients, remaining time and optional cooldowns.
- Shared Soul Shard reserves (including equipped reagent bag), carried HS/SS and utility curse assignments with duplicate warnings.
- Native in-client spell and item textures; select curses with official icons and localized names.

## Raid coordination
- Shared summon queue: add, claim, release, complete or cancel. Optionally recognize unambiguous EN/RU requests such as 123 in readable group chat.
- Assign Healthstone responsibilities to raid subgroups and choose planned Soulstone recipients separately from observed auras.
- Readiness checks flag confirmed missing stones, uncertain data, expiring SS, duplicate assignments and pending summons.
- Estimated Shard budget and per-warlock reserve; optional personal demon, Demonic Sacrifice, Firestone/Spellstone readiness and local session statistics.

## Getting started
Install into Forever's Interface/AddOns, then enable Raid Lock. Use /rl or right-click the minimap icon for settings. Left-click toggles HUD visibility; /rl auto returns to automatic rules. /rl tasks opens raid coordination; /rl ready opens a preparation summary. /rl icons opens the native texture gallery. /rl demo previews sample data; /rl debug provides diagnostics. Ask fellow warlocks to install the same version for new synchronized coordination features.

## Beta and data accuracy
Direct inventory reports take priority. Successful trade observations are estimates, not direct remote inventory access; unavailable data stays unknown. Combat restrictions may delay messages and aura/cooldown updates. Coordination tasks are player declarations, not proof of a teleport, cast or aura. No automatic casting, protected actions, restricted combat-log access or API bypasses. Local mock tests passed; visual and multiplayer verification of this beta in Forever is pending.

Open source (MIT): [GitHub](https://github.com/iMagicKey/RaidLock) · [Report an issue](https://github.com/iMagicKey/RaidLock/issues).
