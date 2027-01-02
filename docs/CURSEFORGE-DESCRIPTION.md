# Raid Lock — your Warlock Raid Assistant

**Summary:** A compact WoW Forever warlock assistant with Healthstones, Soulstones, Soul Shards, curse coordination and synchronized summon requests.

Raid Lock helps warlocks keep a raid supplied and coordinated without a full roster table. Independent expandable sections show exactly the information you need; minimize the entire HUD to one strip whenever you like.

**Target:** WoW Forever 1.60.1–1.60.2 (Interface 16001, 16002). **Version:** 0.3.2-beta. No dependencies.

## Compact HUD
- Confirmed missing Healthstones / total group members, unknown count separate in the tooltip.
- Soulstone recipients and descending timers; individual warlock Soulstone cooldowns.
- Individual Soul Shard counts including equipped reagent bags; declared utility curses with native icons.
- Inline summon queue with active request count, players and claiming warlocks.
- Click any section to expand/collapse, +/- to fold the window, ... menu for settings and locking movement, resize from the lower-right corner with persistent exact width and height. Same HUD layout in combat; unavailable data is a dash.
- Auto-show rules for solo, party and raid; seven categorized settings pages (General contains all HUD section switches) with hover help; automatic English/Russian client language and native minimap launcher.

## Coordination and preparation
- Configurable party/raid request phrases (e.g. 123, 123 sum please), exact matches or optional prefix wildcard. Synchronized request, claim, invitation, release and completion; conservative local range evidence after an invite. No automated casting or travel.
- Click any queued player for relevant request actions. Planned Soulstone target/observed recipient and caster cooldown.
- Readiness summary, required-curse checklist, Shard budget and synchronized reserves, optional demon, Demonic Sacrifice, Firestone/Spellstone preparation and local session statistics.
- Group-scoped work, bounded expiry and conservative same-roster UI reload recovery.

## Getting started
Install into Forever's Interface/AddOns, then enable Raid Lock. Use /rl or right-click the minimap for settings; left-click opens a HUD hidden by automatic rules or folds/unfolds the visible HUD. /rl auto restores automatic rules, /rl tasks opens management, /rl ready opens preparation, /rl icons inspects native textures, /rl demo previews sample data and /rl debug gives diagnostics. Ask fellow warlocks to install the same beta.

## Beta and data accuracy
Owner reports take priority. Trade observations estimate issuance rather than remote inventory; missing data stays unknown. Combat may restrict updates and group communication. Claims and prompt reports are not proof of a cast or teleport. Range is local to a warlock; unchecked results remain unknown. No automated gameplay, protected actions, combat-log access or API bypass. Local tests passed; actual visuals, range API and multiplayer verification in Forever are pending.

Open source (MIT): [GitHub](https://github.com/iMagicKey/RaidLock) · [Report an issue](https://github.com/iMagicKey/RaidLock/issues).
