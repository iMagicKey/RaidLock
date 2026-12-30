RAID LOCK — beta 0.1.1-beta
World of Warcraft: Forever 1.60.1–1.60.2 / Interface 16001, 16002 ONLY.
Install: unzip into Forever's Interface/AddOns so RaidLock/RaidLock.toc exists.
Enable Raid Lock in AddOns. Run /raidlock (or /rl) to configure.
Default: only confirmed missing HS, collapsed unknown count, active SS,
warlock supply totals (Soul Shards, HS, SS) and curse assignments.
Optional: HS and SS cooldowns, carried stones, detailed supplies, language,
scale, panel visibility and position lock. Right-click the HUD header or
click ... to open settings. Scroll if the HUD grows. Click stock/unknown/
curse headers to expand/collapse. Select a curse with < and > arrows.
Non-warlocks send their available own state in the background by default;
they can turn it off or show the HUD in settings. No dependencies.
Commands: /rl demo, /rl sync, /rl toggle, /rl reset, /rl debug.
Limitations: a successful trade is an estimate, not a remote bag query.
Without an owner report or recorded trade, HS is unknown. Estimated
issuance expires after 15 min. Fresh peer reports expire after 100 s.
Forever may hide auras or stop messages in combat. SS timers may show ~
(last known); aura loss may only be detected later. HS/SS CDs are best
effort, optional and may be unknown. No combat log or protected actions.
This beta has passed local mock checks, not live-client validation.
Source: https://github.com/iMagicKey/RaidLock
