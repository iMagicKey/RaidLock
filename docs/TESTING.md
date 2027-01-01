# Test status — 0.2.0-beta

Target: World of Warcraft Forever 1.60.1–1.60.2, Interface 16001, 16002.
Local validation: 355 integration/mock checks, 87 coordination checks and 92 readiness checks (534 total), Lua syntax and ZIP integrity. Not a live client test.

## Live checklist (pending)
1. Install/reload in Forever; enable Lua errors. Open /rl, /rl demo, switch EN/RU, hover every setting. Click /rl icons, screenshot gallery, inspect all native textures for correct artwork, centered square cropping, no empty/black icons. Test HUD row, combat tile, curse selector and minimap sizes at several scales.
2. Fresh install and migration: solo/party/raid rules. Hide in raid, roster change must not wake it; join a different raid or convert party into raid, auto rule applies. /rl auto restores rules. Left/right-click minimap, position lock and drag. In combat compact icon tiles; after combat detailed HUD returns. Manual hide is respected during checks.
3. Two installed warlocks and a third character: owner HS reports, estimates after successful trade, cancel, each rank, unknown without reports, cooldown with another stone present. Confirmed missing and unknown distinct. Check shards in standard/reagent bags, not bank; gain/spend and debug count source.
4. Apply SS out of combat by installed and noninstalled warlocks, expiry/source, stale tilde under restrictions. Test plans without aura; actual aura separate. Check official curse icons for Elements, Recklessness, Weakness, Tongues and Exhaustion; assignment duplicates.
5. Two updated warlocks: request "123" in chat, both see queue; simultaneous claim, release, complete, cancel, group join/leave; no action automated. Assign HS subgroup, planned SS target, overlapping claims and duplicate SS warnings. Old version still exchanges basic RL1, does not see new tasks.
6. Ready Check and failed boss encounter: preparation view and timely collapse; test reserve settings, unknown stock, planned SS/summons, personal demon/Sacrifice/weapon stone states and local net stats. No automated readiness answer.
7. Combat/instance restrictions: no blocked action popup; test recovery after restrictions, unreadable data remains unknown; test with Nemesis and other UI addons. Report version, screenshot and anonymized /rl debug.
