# Test status — 0.1.2-beta

Target: World of Warcraft: Forever **1.60.1–1.60.2**, Interface 16001, 16002, same client family as Nemesis.
Local Lua syntax and deterministic mocked tests are available. They are not a live client test. User installed 0.1.1-beta and reported shards missing, unsupported glyphs, persistent hidden HUD and unclear settings; 0.1.2-beta addresses these reports and awaits retesting.

## Live checklist for 0.1.2-beta (pending retest)
1. Install in Forever; enable Lua errors (`/console scriptErrors 1`), reload. Open /rl, /rl demo, change language, drag then lock, hide, re-open. Verify rows, scale, text and no overlap. Test the minimap icon left/right click and drag; manually hide, recover, close settings without hiding HUD, and test solo/party/raid restrictions independently.
2. Party with two installed warlocks and a third character. Give HS with warlock A; B sees estimated issue. Cancel trade or trade a different item: no issued update. Repeat each rank, recipient already has other ranks.
3. Add recipient addon: confirm bag counts and consumption; display only missing even if a known player holding another HS has active cooldown. Remove recipient addon: unknown/estimated not falsely confirmed. Add non-addon warlock: only directly observed aura or recipient reports can show changes.
4. Apply SS out of combat by installed and noninstalled warlocks to visible party members: verify name, duration/source where accessible; use, remove or expire. Verify last-known tilde under restrictions and refresh after combat.
5. Check own Soul Shards in the normal and reagent bag (not bank), gain/spend a shard, verify /rl debug count source, HS/SS stocks; choose curses by official icons and names, duplicate utility curse warning; per-character selected curse survives /reload; English and Russian, both clients receive assignments.
6. In combat/instance verify no forbidden-action popup; messages can pause and recover. Run /rl debug at start and end. Leave group, join a new one, relog and check stale information.
7. Test with Nemesis and other UI addons enabled. Report exact build, settings, first Lua error and anonymized /rl debug (no credentials).
