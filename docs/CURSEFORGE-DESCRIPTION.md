# Raid Lock — Warlock Raid Assistant

**Summary:** Compact warlock raid coordination for WoW Forever: healthstones, soulstones, soul shards and synchronized curse assignments.

**Supported client:** World of Warcraft: Forever 1.60.1 (Interface 16001). Beta 0.1.0-beta. No dependencies.

## English

Raid Lock is a small raid and party coordination HUD for warlocks. It focuses on players who need Healthstones instead of displaying a full raid table.

- Missing HS by default; collapse unknown players into a counter.
- Track active Soulstone recipients and remaining duration.
- Share Healthstone trade observations and available bag reports, total Soul Shards, Healthstones and Soulstones.
- Select your curse or bane and see other warlocks' assignments. Duplicate utility curses are highlighted.
- Optional HS and SS cooldowns, additional status rows, detailed stock counts, and non-warlock HUD.
- Fully configurable visibility, scale, locking, English/Russian localization, and a sample-data preview.

Open settings with **/raidlock** or **/rl**. Non-warlocks can share their own reachable information in the background; no UI is required by default.

**Beta limitations:** Uses Blizzard's permitted in-game APIs. An observed trade is estimated presence, not a direct check of another player's bags. Without owner reports or trade observations, the status is unknown. Forever's combat and chat restrictions can delay updates and hide auras; SS timers can show last-known information. Cooldowns are best effort. No automatic casts, protected combat-log reading, or restriction workarounds. The beta has local mock tests; live-client validation is pending.

## Русский

Raid Lock — компактная панель чернокнижника для пати и рейда в **WoW Forever**.

- По умолчанию видны только подтверждённые нехватки HS и счётчик неизвестных состояний.
- Активные SS на персонажах и оставшееся время.
- Общие отчёты о выдаче HS, наличии камней и запасе осколков душ.
- Выбор и синхронизация проклятий и бичей с другими варлоками, подсветка повторов служебных проклятий.
- Настраиваемые секции, опциональные КД, масштаб и расположение, русский и английский языки.

Настройки: **/raidlock** или **/rl**. Превью: **/rl demo**. Диагностика: **/rl debug**.

Бета учитывает ограничения API Forever. Состояние неизвестно, если нет отчёта владельца или подтверждённой передачи; выдача не равнозначна проверке сумок. В бою ауры и синхронизация могут временно ограничиваться. Нет автоматического применения заклинаний и обходов ограничений. Локальные тесты пройдены, проверка непосредственно в клиенте предстоит.

Open source (MIT): https://github.com/iMagicKey/RaidLock
