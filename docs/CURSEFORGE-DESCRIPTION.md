# Raid Lock — your Warlock Raid Assistant

**Summary:** Raid Lock is a compact raid assistant for warlocks in WoW Forever, tracking Healthstones, Soulstones, Soul Shards and synchronized curse assignments.

Keep your raid supplied, coordinate with fellow warlocks, and spend less time checking the entire roster. Raid Lock is a lightweight, configurable HUD designed for warlocks in World of Warcraft: Forever, with a focus on actionable information rather than a full raid table.

**Target:** WoW Forever 1.60.1–1.60.2 (Interface 16001, 16002). **Version:** 0.1.2-beta. No dependencies.

## Healthstone distribution
- Show only players confirmed to need a Healthstone by default.
- Keep unknown states separate instead of confusing them with missing stones.
- Share successful Healthstone trade observations and direct inventory reports between addon users.
- Optionally show known Healthstone holders and reported cooldowns.

## Soulstone tracking
- See active Soulstone recipients and remaining durations when available.
- Optionally view warlock Soulstone cooldowns.

## Warlock coordination
- Share Soul Shard reserves (including the equipped reagent bag) and carried Healthstones and Soulstones.
- Choose an assigned utility curse by its official game icon and localized name; see fellow warlocks' assignments.
- Highlight duplicate utility curses to help avoid redundant coverage.

## Compact and configurable
- Categorized settings with hover tooltips, independently configurable solo, party and raid rules, adjustable scale and a movable/lockable HUD.
- Round minimap launcher: left-click to show/hide the HUD, right-click for settings, drag to move.
- Automatically follows the game client's language: English or Russian, with an English fallback and manual override.
- Non-warlock party members with the addon can share their own available information without displaying the HUD by default.

## Getting started
1. Extract the RaidLock folder into Interface/AddOns and enable Raid Lock.
2. Enter /rl or /raidlock, or right-click the minimap icon, to open settings.
3. Ask fellow warlocks to install Raid Lock for synchronized observations, stock levels and curse assignments.
4. Use /rl demo to preview the interface with sample data, or /rl debug for diagnostics.

## Beta and data accuracy
Raid Lock distinguishes direct reports, observed trades and unknown states. It cannot inspect another character's inventory without their addon report. A successful observed trade indicates estimated presence, not a direct inventory check. Forever's combat and chat restrictions may temporarily delay synchronization or limit aura visibility; cooldowns and Soulstone timing are best effort. No automatic casting or API restriction workarounds. The initial beta was installed by a player in Forever; the 0.1.2 hotfix has local mock tests and awaits live retesting.

Open source (MIT): [GitHub repository](https://github.com/iMagicKey/RaidLock) | [Report an issue](https://github.com/iMagicKey/RaidLock/issues).
