# Test status — 0.3.3-beta

Target: World of Warcraft Forever 1.60.1–1.60.2, Interface 16001, 16002.

## Local validation (0.3.3-beta)
- 555 integration/model/UI, 130 coordination, 16 session statistics and 234 multi-client checks: **935 total**. Lua syntax checked. Release ZIP contents verified against TOC; previous archive remains unchanged.
- Hover-only, mouse-enabled diagonal resize handle using native Lines with a texture fallback, including drag, collapse and hide transitions.
- Flattened independent dialog render layers and explicit foreground raise on open; periodic refresh does not steal focus. Live overlap with Nemesis and other addons remains to be verified.
- Six borderless settings categories with native checkboxes, no icon-audit menu button, no non-warlock HUD or preparation settings/events/runtime. Session statistics remain separately accessible via settings and `/rl stats`. `/rl icons` remains a diagnostic command.
- Literal whole-word/phrase summon matching anywhere in party/raid messages, case-insensitive EN/RU and punctuation handling, `123`/spaced digits, retired port/courtesy patterns, safe old-profile migration, no partial numeric/word false positives. A separate conversation mentioning a standalone keyword can still be interpreted as a request; readable local proximity filtering remains.
- Approved header variant B: no horizontal divider or button backdrops; three graphic dots and geometric plus/minus, stable under hover. Removed the redundant settings show/fold button; HUD, minimap and slash folding remain available.
- Native UI rendering and multiplayer tests are pending in the Forever client.

## Previous beta baseline (0.3.1-beta)
- 446 integration/model/UI mock checks; 111 coordination checks; 92 readiness checks; 241 multi-client/40-player checks: **890 total**.
- Six independent sections, confirmed-missing count and exact roster denominator, descending SS timer overflow, shard-only display, queue count/list, claim ownership through invitation, RU/EN keys, native icon ID/path and symmetric crop, click callbacks, dialog exclusivity, resize, pin, schema migration and solo/party/raid rules. In-combat transition preserves presentation and restricted SS detail/header shows a dash.
- Current group scope, duplicate requests/claims, custom phrases and safe suffix wildcard, excluded whisper, range unknown/near/far, two separated arrival samples, cancellation/retry, reload, stale/secret data, privacy, compatibility and inventory evidence.
- Syntax-loaded by Lua, packaged archive validated against the declared TOC and version. Local mocks and sample illustrations do not substitute for the live client test.

## Local validation (0.3.2-beta)
- 469 integration/model/UI, 111 coordination, 92 readiness and 242 multi-client checks: **914 total**.
- Actual HUD width/height persistence, manual resize vs. auto-fit, old row-limit migration, fold/unfold, combat and reload; safe resize stop on hide. 
- Nemesis-style native context menu and fallback; header lock/unlock, no separate pin or summon buttons, per-request context actions. Portal/utility UI and stale local plan retired while legacy wire compatibility retained.
- Seven settings categories; all six HUD section toggles in General, unknown name display retired; unknown count remains distinct.
- Install ZIP validated; live verification remains pending.

## Live Forever checklist (pending)
1. Install/reload in Forever; enable Lua errors (`/console scriptErrors 1`). Confirm 0.3.3-beta in `/rl` settings and native artwork in `/rl icons`. Test RU/EN, long labels, square centered icons, hover help and `/rl demo` at several UI scales/widths.
2. Fresh profile: hidden solo, visible in party/raid, independent settings and existing-rule migration. Left/right-click minimap, -/+ fold/unfold, ... menu lock/unlock and lower-right resize; verify exact height persists through fold, section updates and /reload; `/rl auto` and `/rl reset`. Move HUD and reload. Switch settings/queue/icon gallery and inspect layering. Check HUD stays the same during combat, including expanded sections.
3. Two installed warlocks and third character: owner HS reports, estimates after successful trade, cancel, each rank, unknown without reports. Confirm missing count / all group members, unknown count only in tooltip; no holders/HS cooldown rows in main HUD. Check Soul Shards including reagent bag and excluded bank.
4. Observe SS cast by installed and noninstalled warlocks out of combat, recipient, expiry, descending header timers and per-warlock cooldown. In restricted combat data becomes dash rather than stale marker or new HUD. Check official curse icons/names and synchronization.
5. Two updated warlocks in a party/raid: `123`, `123 sum please`, Cyrillic keywords, custom literal patterns within messages, false-positive boundaries and ignored whispers, one shared queue count, one winning claim after simultaneous requests. Expand/collapse, select a queue row, use its action menu to claim, mark invite, release, retry, finish/cancel.
6. Test genuinely nearby, distant, different instance/phase and inaccessible range. A remote request near only one nonclaiming warlock must not be deleted for everyone. After a declared invitation, two positive local samples may close the claiming worker's request. Test canceled prompt without arrival; manual completion remains available. No detected physical cast or inference of non-addon lock activity.
7. Check group transitions, late join, out-of-order/duplicate messages, /reload while grouped, privacy toggle, true group identity and origin departure. No requests from old groups resurrected. Previous peers retain wire compatibility.
8. Check separate session statistics and SS planning/backup. Ensure no readiness or after-wipe checks, raid budget, required-curse checklist, demon/weapon preparation, other-class HUD, or redundant fold/icon-check settings buttons remain.
9. Confirm no blocked-action popup alongside Nemesis and other Forever UI addons. Record version, screenshot and anonymized `/rl debug` on failure.

Live verification remains pending; no claim that Forever runtime behavior or real textures have been visually verified.
