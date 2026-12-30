local _, R = ...
R.version = "0.1.0-beta"
R.protocol = "RL1"
R.prefix = "RaidLock1"
R.peerTTL, R.tradeTTL, R.auraFresh = 100, 900, 20
R.HS = {5512,19004,19005,5511,19006,19007,5509,19008,19009,5510,19010,19011,9421,19012,19013}
R.SS = {5232,16892,16893,16895,16896}
R.SSAuras = {20707,20762,20763,20764,20765}
R.shard = 6265
R.icons = {hs="Interface\\Icons\\INV_Stone_04", ss="Interface\\Icons\\Spell_Shadow_SoulGem", shard="Interface\\Icons\\INV_Misc_Gem_Amethyst_02", curse="Interface\\Icons\\Spell_Shadow_CurseOfMannoroth"}
local function set(list)
  local t = {}; for _,v in ipairs(list) do t[v] = true end; return t
end
R.HSSet, R.SSSet, R.SSAuraSet = set(R.HS), set(R.SS), set(R.SSAuras)
-- Forever: Elements covers the magic schools; Curse of Shadow no longer exists.
-- Banes are personal damage effects, not mutually exclusive raid utility assignments.
R.curses = {
  {id="none", en="Unassigned", ru="Не назначено"},
  {id="elements", spell=1490, en="Curse of the Elements", ru="Проклятие стихий", exclusive=true},
  {id="recklessness", spell=704, en="Curse of Recklessness", ru="Проклятие безрассудства", exclusive=true},
  {id="weakness", spell=702, en="Curse of Weakness", ru="Проклятие слабости", exclusive=true},
  {id="tongues", spell=1714, en="Curse of Tongues", ru="Проклятие косноязычия", exclusive=true},
  {id="exhaustion", spell=18223, en="Curse of Exhaustion", ru="Проклятие изнеможения", exclusive=true},
  {id="agony", spell=980, en="Bane of Agony", ru="Бич агонии"},
  {id="doom", spell=603, en="Bane of Doom", ru="Бич судьбы"},
}
R.curseByID = {}; for _,c in ipairs(R.curses) do R.curseByID[c.id] = c end
R.defaults = {
  language="auto", scale=1, locked=false, hidden=false, showParty=true, showSolo=true,
  showMissing=true, showUnknown=true, unknownExpanded=false, showReady=false,
  showHSCD=false, showSS=true, showSSCD=false, showStock=true, stockExpanded=false,
  stockShards=true, stockHS=true, stockSS=true, showCurses=true, curseExpanded=true,
  showNonWarlock=false, share=true, curse="none", point="TOPLEFT", x=30, y=-180,
}
local en = {
  title="Raid Lock", settings="Settings", close="Close", locked="Lock HUD position", hide="Hide HUD",
  showMissing="Players without HS", showUnknown="Unknown HS status", unknownExpanded="Expand unknown players",
  showReady="Players carrying HS", showHSCD="Healthstone cooldowns", showSS="Active Soulstones",
  showSSCD="Warlock Soulstone cooldowns", showStock="Warlock supplies", stockExpanded="Show individual supplies",
  stockShards="Soul Shards", stockHS="Healthstones in bags", stockSS="Soulstones in bags",
  showCurses="Curse assignments", curseExpanded="Show individual curse assignments",
  showNonWarlock="Show HUD on non-warlocks", showSolo="Show when solo", showParty="Show in party / raid",
  share="Share my available data with the group", language="Language", auto="Game language",
  scale="HUD scale", reset="Reset HUD position", assign="My curse / bane", sync="Resync", demo="Preview",
  missing="Missing HS", unknown="Unknown", held="Has HS", given="Issued (unconfirmed)",
  allSet="No confirmed shortages", ready="Ready", noSS="No verified active SS",
  noSSRestricted="SS status unavailable", stocks="Supplies", curses="Curses", unassigned="Unassigned",
  conflict="Duplicate utility curse", stale="Last known; update pending", noAddon="No fresh addon report",
  ownBags="Owner's bag report", issued="Recorded trade; possession not confirmed", source="Source",
  hs="HS", ss="SS", shards="Shards", peer="Warlocks online with sync", paused="Sync paused by game or settings",
  cmd="Commands: /raidlock or /rl — settings; /rl toggle; /rl sync; /rl demo; /rl debug; /rl reset.",
  background="Running in background. /raidlock opens settings.", preview="PREVIEW", beta="Beta: live-client testing pending.",
  noGroup="No group", demand="No stone in bags", active="Active", countHint="Confirmed owner reports + estimated issued stones",
  visible="Direct aura observation", observed="Group addon aura observation", auraUnknown="Aura data restricted/unavailable",
  syncOff="Sync disabled", syncOn="Sync available", pending="Pending", settingsHint="Only missing HS and unknown count are shown by default.",
  notLock="Warlock only", stockHint="Totals include only fresh reported stocks. Click to expand.",
  curseHint="Planning only. Click to expand or open settings to select your assignment. No automatic casting.",
  noneReported="No fresh reports", own="You", stockShort="Stocks", warlocks="Warlocks", cd="CD", missingUnknown="Not verified",
}
local ru = {
  title="Raid Lock", settings="Настройки", close="Закрыть", locked="Закрепить панель", hide="Скрыть панель",
  showMissing="Игроки без HS", showUnknown="Неизвестный статус HS", unknownExpanded="Развернуть неизвестных игроков",
  showReady="Игроки с HS", showHSCD="Кулдауны камней здоровья", showSS="Активные камни души",
  showSSCD="Кулдауны SS у варлоков", showStock="Запасы варлоков", stockExpanded="Показывать запасы по игрокам",
  stockShards="Осколки души", stockHS="Камни здоровья в сумках", stockSS="Камни души в сумках",
  showCurses="Назначения проклятий", curseExpanded="Показывать проклятия по игрокам",
  showNonWarlock="Панель для других классов", showSolo="Показывать вне группы", showParty="Показывать в пати / рейде",
  share="Передавать мои доступные данные группе", language="Язык", auto="Язык игры",
  scale="Масштаб панели", reset="Сброс позиции", assign="Моё проклятие / бич", sync="Синхронизировать", demo="Превью",
  missing="Без HS", unknown="Нет данных", held="Есть HS", given="Выдан (не подтверждён)",
  allSet="Нет подтверждённых нехваток", ready="Готов", noSS="Нет подтверждённых SS",
  noSSRestricted="Статус SS недоступен", stocks="Запасы", curses="Проклятия", unassigned="Не назначено",
  conflict="Повтор проклятия", stale="Последние данные; ожидаем обновления", noAddon="Нет свежего отчёта аддона",
  ownBags="Отчёт владельца сумок", issued="Трейд зафиксирован; наличие не подтверждено", source="Источник",
  hs="HS", ss="SS", shards="Осколки", peer="Варлоки со свежей синхронизацией", paused="Синхронизация ограничена игрой или настройками",
  cmd="Команды: /raidlock или /rl — настройки; /rl toggle; /rl sync; /rl demo; /rl debug; /rl reset.",
  background="Фоновая работа. /raidlock открывает настройки.", preview="ПРЕВЬЮ", beta="Бета: проверка в клиенте предстоит.",
  noGroup="Нет группы", demand="В сумках нет камня", active="Активен", countHint="Отчёты владельцев + предполагаемые выданные камни",
  visible="Прямое чтение ауры", observed="Наблюдение аддона в группе", auraUnknown="Ауры ограничены / недоступны",
  syncOff="Обмен отключён", syncOn="Обмен доступен", pending="Ожидание", settingsHint="По умолчанию: только отсутствующие HS и счётчик неизвестных.",
  notLock="Только варлок", stockHint="Сумма только по свежим отчётам. Нажмите для деталей.",
  curseHint="Распределение без автокаста. Нажмите для деталей. Выбор своего проклятия — в настройках.",
  noneReported="Нет свежих отчётов", own="Вы", stockShort="Запасы", warlocks="Варлоки", cd="КД", missingUnknown="Не проверено",
}
R.locales = {en=en, ru=ru}
function R.lang()
  local v = R.db and R.db.language
  if v=="en" or v=="ru" then return v end
  return type(GetLocale)=="function" and GetLocale()=="ruRU" and "ru" or "en"
end
function R.L(key) return R.locales[R.lang()][key] or en[key] or key end
function R.curseName(id)
  local c=R.curseByID[id] or R.curseByID.none
  if c.spell and R.safe and C_Spell then
    local n=R.safe(C_Spell.GetSpellName,c.spell)
    local loc=type(GetLocale)=="function" and GetLocale() or "enUS"
    if R.lang()=="ru" and loc=="ruRU" or R.lang()=="en" and loc=="enUS" then
      if type(n)=="string" and n~="" then return n end
    end
  end
  return c[R.lang()]
end
