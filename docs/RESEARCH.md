# Implementation research — WoW Forever

Reviewed public descriptions, API documentation, and public development notes. The implementation is original, not copied from the sources.

- [Warlock Healthstone Tracker](https://www.curseforge.com/wow/addons/warlock-healthstone-tracker): Classic's transfer/consumption/peer-sync pattern. Its combat-log approach cannot be used in Forever.
- [Forever Healthstone](https://www.curseforge.com/wow/addons/forever-healthstone): current client evidence for bags and trade-window item handling; Raid Lock only observes trade, does not move/accept items.
- [Warlockin' 1.5.15](https://www.curseforge.com/wow/addons/warlockin/files/10129679): removed blocked combat-log use and retains last known SS timer in combat.
- [Forever API notes](https://github.com/matejkadlec/forever-addons/blob/master/docs/forever-api-notes.md): rank groups, modern item cooldown and secret-value caveats.
- [Modern API patterns](https://github.com/ericosg/wow-forever-addons/blob/main/kb/research/modern-api-patterns.md): addon communication and lockdown result codes.
- [Forever API patch notes](https://warcraft.wiki.gg/wiki/Patch_1.60.1/API_changes/notes): modern UI and secret restrictions apply.
- [GetUnitAuraBySpellID](https://warcraft.wiki.gg/wiki/API:C_UnitAuras.GetUnitAuraBySpellID), [ShouldAurasBeSecret](https://warcraft.wiki.gg/wiki/API:C_Secrets.ShouldAurasBeSecret): conservative per-unit aura observations.
- [Trade item link](https://warcraft.wiki.gg/wiki/API:GetTradePlayerItemLink), [UI_INFO_MESSAGE](https://warcraft.wiki.gg/wiki/UI_INFO_MESSAGE): use a local trade snapshot and localized successful completion, not merely closed/accepted.
- [C_Item.GetItemCooldown](https://warcraft.wiki.gg/wiki/API:C_Item.GetItemCooldown), [C_Item.GetItemSpell](https://warcraft.wiki.gg/wiki/API:C_Item.GetItemSpell): owner-only best-effort cooldown reporting.
- [Forever warlock guide](https://www.warcrafttavern.com/forever/guides/warlock/): Elements includes former Shadow coverage; Curse of Shadow removed; Agony/Doom are Banes. Utility duplicate warnings only.
- [Nemesis](https://github.com/iMagicKey/nemesis): same owner's Forever 1.60.1 / Interface 16001 version and release conventions; reviewed its native `MenuUtil.CreateContextMenu` header menu and precise width/height persistence for the 0.3.2 HUD fixes. Separate codebase.

## Protocol
Prefix `RaidLock1`, protocol `RL1`; RAID/PARTY/INSTANCE_CHAT only, validated server sender mapped to current roster GUID. H: greeting. S: owner snapshot, G: successful local warlock transfer estimate, A: observed aura. Timestamps are server seconds, bounded and validated. Receive and send only readable data; no trade replay from a departed sender. Receipts expire at 15 min; reports expire at 100 s. Independent settings are per character. No external networking, logs, combat log or automated gameplay.

Group names/IDs are retained transiently for coordination; own observed trade receipts and settings/cooldown expiry are saved per character. Disable Share in the settings to stop group messages. No personal data is sent outside the game group by Raid Lock.

## Forever 1.60.2 metadata
[Adventurer Talents Forever](https://www.curseforge.com/wow/addons/adventurer-talent-forever/files/10453250) and [VoxCodex](https://www.curseforge.com/wow/addons/voxcodex/files/10559451) report dual interface declarations 16001, 16002. Raid Lock 0.1.1-beta uses both declarations and retains conservative API guards. No live validation or claim of verified 1.60.2 functionality.

## 0.1.2 inventory and curses
- [Forever shard bag findings](https://github.com/thevariableK/Quantum-Seer/blob/main/notes/addons/warlock-tools-forever.md): item ID 6265 is treated as a reagent in Forever and can be stored in equipped bag 5.
- [C_Item.GetItemCount](https://warcraft.wiki.gg/wiki/API:C_Item.GetItemCount): direct item count with bank, uses, reagent bank and account bank excluded.
- [Forever spellbook](https://questing.wiki/wow-forever/spells/warlock/): current utility curse spell IDs and ranks, including Elements 440892. Native icons are retrieved via C_Spell.GetSpellTexture; fallback file IDs refer to the installed game assets, not copied images.


## 0.2.0 readiness, coordination and textures
- [READY_CHECK](https://warcraft.wiki.gg/wiki/Event:READY_CHECK) and [ENCOUNTER_END](https://warcraft.wiki.gg/wiki/Event:ENCOUNTER_END): event-based preparation, not automated answers.
- [Native item texture](https://warcraft.wiki.gg/wiki/API:C_Item.GetItemIconByID) and [native spell texture](https://warcraft.wiki.gg/wiki/API:C_Spell.GetSpellTexture): resolve from client APIs, validate FileIDs and use native paths as fallback; square display and symmetric insets. The icon audit helps verify real client rendering.
- [UnitCreatureFamily](https://warcraft.wiki.gg/wiki/API:UnitCreatureFamily), [main-hand temporary enchant API](https://warcraft.wiki.gg/wiki/API:C_Item.GetWeaponEnchantInfo): optional personal preparation checks, guarded against unavailable/restricted values.
- Extended RL1 protocol: Q (summon operations) and X (assignment snapshots) are separate from existing H/S/G/A. Only readable, validated group-roster data; scoped to the current group, bounded TTL and deterministic claim conflict resolution. Descriptive tasks, never protected actions.

## 0.3.0 personal tasks and coordination
- [Portal of Summoning 437169](https://www.wowhead.com/forever/spell=437169/portal-of-summoning) and [437311](https://www.wowhead.com/forever/spell=437311/portal-of-summoning) show distinct shard costs (5 and 1). Read the learned variant via [C_SpellBook.IsSpellKnown](https://warcraft.wiki.gg/wiki/API:C_SpellBook.IsSpellKnown), then guarded owner cooldown via C_Spell.GetSpellCooldown; actual client availability and reagent consumption are unverified. Portal preparation is additive conservative demand, not assumed free summons.
- [C_SummonInfo.GetSummonConfirmTimeLeft](https://warcraft.wiki.gg/wiki/API:C_SummonInfo.GetSummonConfirmTimeLeft) and [GetSummonConfirmSummoner](https://warcraft.wiki.gg/wiki/API:C_SummonInfo.GetSummonConfirmSummoner) report a recipient's own confirmation prompt. End of a prompt is not proof of acceptance or arrival. No acceptance, casting, travel or protected actions.
- UnitGroupRolesAssigned is read through the existing guarded API; unknown roles are not inferred from class. Curse coverage checks declarations only, with local configurable requirements to account for other raid effects.
- RL1 extension: P (mask, target, reserve, portal status/cost/provider, utility/mark, curse-duty flag), J (HS operations), Y (explicit warlock witness relay of Q/J request/closure only), N (owner confirmation prompt report). Q adds I (manual invite declaration). X remains a lossy single-group compatibility mirror; P wins the same timestamp/sequence. No relayed claims. All task data stays in group messages; bounded TTLs, current sender validation, no outside service.
- Per-character UI reload snapshots check recent time, exact GUID roster and category, plus group token when both known. Restore only on an explicit UI reload, not a normal login. Requests survive origin departure while target remains; unavailable workers lose claims.

## 0.3.1 compact HUD and summon range
- [UnitInRange](https://warcraft.wiki.gg/wiki/API:UnitInRange) documents party/raid scope, a checked-range flag and restricted returns; only explicitly readable, checked positives count as nearby. [CheckInteractDistance](https://warcraft.wiki.gg/wiki/API:CheckInteractDistance) is only a positive local fallback. No API bypass; negative or missing fallback is unknown.
- [Frame:SetResizeBounds](https://warcraft.wiki.gg/wiki/API:Frame_SetResizeBounds) and [Frame:StartSizing](https://warcraft.wiki.gg/wiki/API:Frame_StartSizing) document ordinary frame resizing. Raid Lock resizes only its own unprotected frame, guards bounds, and persists the resulting dimensions.
- No new wire operation: reuse RL1 Q request/claim/invite/release/closure, Y witness and N recipient confirmation. Exact configurable phrases never execute Lua patterns. Scope remains group-only. Two separated positive local range samples after a declared invitation close a claimed request without claiming travel was proven.
