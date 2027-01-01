local _, R = ...
R.version = "0.1.2-beta"
R.protocol = "RL1"
R.prefix = "RaidLock1"
R.peerTTL, R.tradeTTL, R.auraFresh = 100, 900, 20
R.HS = {5512,19004,19005,5511,19006,19007,5509,19008,19009,5510,19010,19011,9421,19012,19013}
R.SS = {5232,16892,16893,16895,16896}
R.SSAuras = {20707,20762,20763,20764,20765}
R.shard = 6265
R.icons = {hs="Interface\\Icons\\INV_Stone_04", ss="Interface\\Icons\\Spell_Shadow_SoulGem", shard=134075, curse="Interface\\Icons\\Spell_Shadow_CurseOfMannoroth", minimap="Interface\\Icons\\Spell_Shadow_SoulGem"}
local function set(list)
  local t = {}; for _,v in ipairs(list) do t[v] = true end; return t
end
R.HSSet, R.SSSet, R.SSAuraSet = set(R.HS), set(R.SS), set(R.SSAuras)
-- Forever: Elements covers the magic schools; Curse of Shadow no longer exists.
-- Banes are personal damage effects, not mutually exclusive raid utility assignments.
R.curses = {
  {id="none", en="Unassigned", ru="Не назначено", shortEn="-", shortRu="-", icon="Interface\\Icons\\INV_Misc_QuestionMark"},
  {id="elements", spell=440892, ranks={440892,1311676,1311677,1311680}, icon=615099, en="Curse of the Elements", ru="Проклятие стихий", shortEn="Elements", shortRu="Стихии", exclusive=true},
  {id="recklessness", spell=704, ranks={704,7658,7659,11717}, icon=136225, en="Curse of Recklessness", ru="Проклятие безрассудства", shortEn="Reckless", shortRu="Безрассуд.", exclusive=true},
  {id="weakness", spell=702, ranks={702,1108,6205,7646,11707,11708}, icon=136138, en="Curse of Weakness", ru="Проклятие слабости", shortEn="Weakness", shortRu="Слабость", exclusive=true},
  {id="tongues", spell=1714, ranks={1714,11719}, icon=136140, en="Curse of Tongues", ru="Проклятие косноязычия", shortEn="Tongues", shortRu="Коснояз.", exclusive=true},
  {id="exhaustion", spell=18223, ranks={18223}, icon=136162, en="Curse of Exhaustion", ru="Проклятие изнеможения", shortEn="Exhaust.", shortRu="Изнемож.", exclusive=true},
  -- Keep the legacy IDs on the wire, so older peers' assignments remain readable.
  {id="agony", spell=980, icon=136139, en="Bane of Agony", ru="Бич агонии", shortEn="Agony", shortRu="Агония"},
  {id="doom", spell=603, icon=136122, en="Bane of Doom", ru="Бич судьбы", shortEn="Doom", shortRu="Судьба"},
}
R.curseByID = {}; for _,c in ipairs(R.curses) do R.curseByID[c.id] = c end
R.defaults = {
  language="auto", scale=1, locked=false, hidden=false, showParty=true, showSolo=true, showRaid=true, minimapAngle=225,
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
  showNonWarlock="Show HUD on non-warlocks", showSolo="Show when solo", showParty="Show in party", showRaid="Show in raid",
  share="Share my available data with the group", language="Language", auto="Game language",
  scale="HUD scale", reset="Reset HUD position", assign="My curse assignment", sync="Resync", demo="Preview",
  missing="Missing HS", unknown="Unknown", held="Has HS", given="Issued (unconfirmed)",
  allSet="No confirmed shortages", ready="Ready", noSS="No verified active SS",
  noSSRestricted="SS status unavailable", stocks="Supplies", curses="Curses", unassigned="Unassigned",
  conflict="Duplicate utility curse", stale="Last known; update pending", noAddon="No fresh addon report",
  ownBags="Owner's bag report", issued="Recorded trade; possession not confirmed", source="Source",
  hs="HS", ss="SS", shards="Shards", peer="Warlocks online with sync", paused="Sync paused by game or settings",
  cmd="Commands: /raidlock or /rl: settings; /rl toggle; /rl sync; /rl demo; /rl debug; /rl reset.",
  background="Running in background. /raidlock opens settings.", preview="PREVIEW", beta="Beta: please report issues.",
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
  showNonWarlock="Панель для других классов", showSolo="Показывать вне группы", showParty="Показывать в группе", showRaid="Показывать в рейде",
  share="Передавать мои доступные данные группе", language="Язык", auto="Язык игры",
  scale="Масштаб панели", reset="Сброс позиции", assign="Моё проклятие", sync="Синхронизировать", demo="Превью",
  missing="Без HS", unknown="Нет данных", held="Есть HS", given="Выдан (не подтверждён)",
  allSet="Нет подтверждённых нехваток", ready="Готов", noSS="Нет подтверждённых SS",
  noSSRestricted="Статус SS недоступен", stocks="Запасы", curses="Проклятия", unassigned="Не назначено",
  conflict="Повтор проклятия", stale="Последние данные; ожидаем обновления", noAddon="Нет свежего отчёта аддона",
  ownBags="Отчёт владельца сумок", issued="Трейд зафиксирован; наличие не подтверждено", source="Источник",
  hs="HS", ss="SS", shards="Осколки", peer="Варлоки со свежей синхронизацией", paused="Синхронизация ограничена игрой или настройками",
  cmd="Команды: /raidlock или /rl: настройки; /rl toggle; /rl sync; /rl demo; /rl debug; /rl reset.",
  background="Фоновая работа. /raidlock открывает настройки.", preview="ПРЕВЬЮ", beta="Бета: сообщайте об ошибках.",
  noGroup="Нет группы", demand="В сумках нет камня", active="Активен", countHint="Отчёты владельцев + предполагаемые выданные камни",
  visible="Прямое чтение ауры", observed="Наблюдение аддона в группе", auraUnknown="Ауры ограничены / недоступны",
  syncOff="Обмен отключён", syncOn="Обмен доступен", pending="Ожидание", settingsHint="По умолчанию: только отсутствующие HS и счётчик неизвестных.",
  notLock="Только варлок", stockHint="Сумма только по свежим отчётам. Нажмите для деталей.",
  curseHint="Распределение без автокаста. Нажмите для деталей. Выбор своего проклятия — в настройках.",
  noneReported="Нет свежих отчётов", own="Вы", stockShort="Запасы", warlocks="Варлоки", cd="КД", missingUnknown="Не проверено",
}
local extraEN={
  sectionHS="Healthstones", sectionSS="Soulstones", sectionStock="Warlock supplies", sectionCurses="Curses",
  sectionDisplay="Visibility & HUD", sectionSync="Synchronization", showHUD="Show HUD",
  hudVisible="HUD visible", hudHidden="HUD manually hidden", hudRuleHidden="HUD hidden by visibility rules",
  hudNonWarlock="HUD disabled for this class", minimapHint="Left-click: show/hide HUD. Right-click: settings. Drag: move the icon.",
  minimapReset="Reset minimap icon", hintTitle="Choose a category. Hover over a setting for details.",
  tip_showMissing="Display only players confirmed to have no Healthstone by their own recent inventory report.",
  tip_showUnknown="Show a count of players whose inventories are not confirmed. Unknown is not the same as missing.",
  tip_unknownExpanded="Expand the unknown count into individual player names.",
  tip_showReady="List players with confirmed or estimated Healthstones. Off by default to keep the HUD compact.",
  tip_showHSCD="Show reported Healthstone cooldowns as separate timers, if known. Does not change the missing-stone list.",
  tip_showSS="Show recipients of visible active Soulstones and their remaining time. A ~ marks a last-known observation.",
  tip_showSSCD="Show available Soulstone cooldown reports from warlocks using Raid Lock.",
  tip_showStock="Show combined fresh reports of warlock supplies. Click the stock row to expand.",
  tip_stockExpanded="List supply counts by individual warlock. Unknown counts are shown as ?.",
  tip_stockShards="Include Soul Shards carried in equipped bags, including the reagent bag. Bank storage is excluded.",
  tip_stockHS="Include Healthstones carried by warlocks in the group.",
  tip_stockSS="Include Soulstones carried by warlocks in the group.",
  tip_showCurses="Show planned utility curse assignments and highlight duplicates. Does not cast spells.",
  tip_curseExpanded="Include an individual row with each warlock's assigned curse.",
  tip_showNonWarlock="Allow the HUD on other classes; synchronization can work in the background without it.",
  tip_showSolo="Allow the HUD when you are not grouped.",
  tip_showParty="Allow the HUD in a party, including an instance party that is not a raid.",
  tip_showRaid="Allow the HUD when you are in a raid.",
  tip_share="Send available inventory, stone observations and assignments only through group addon messages. Off stops sharing and remote updates.",
  tip_locked="Prevent dragging the HUD by its title. The minimap launcher can still be moved.",
  tip_language="Game language selects Russian for a Russian client, otherwise English. Click to switch manually or return to automatic.",
  tip_scale="Change the size of the compact HUD without changing the settings window.",
  tip_reset="Return the HUD to its default position and clear manual hiding. Visibility rules still apply.",
  tip_demo="Show or hide a fictional sample raid for checking the interface. Does not send sample data to your group.",
  tip_sync="Refresh permitted local inventory and aura data, and request fresh reports from installed group members.",
  tip_toggleHUD="Manually hide or show the HUD. Solo, party, raid and class filters still apply. The minimap icon remains available.",
  tip_minimapReset="Return the round minimap icon to its default position.",
  tip_curseSelect="Select your planned raid curse. The actual spell icon and name come from the game client when available. No automatic casting.",
  tip_close="Close only this settings window. The HUD keeps its visibility state.",
  tip_settings="Open Raid Lock settings.",
  tip_hudHeader="Drag to move the HUD when unlocked. Right-click to open settings.",
}
local extraRU={
  sectionHS="Камни здоровья (HS)", sectionSS="Камни души (SS)", sectionStock="Запасы варлоков", sectionCurses="Проклятия",
  sectionDisplay="Панель и видимость", sectionSync="Синхронизация", showHUD="Показать панель",
  hudVisible="Панель отображается", hudHidden="Панель скрыта вручную", hudRuleHidden="Панель скрыта по правилам видимости",
  hudNonWarlock="Панель отключена для этого класса", minimapHint="ЛКМ: показать/скрыть панель. ПКМ: настройки. Перетаскивание: переместить значок.",
  minimapReset="Сброс позиции значка", hintTitle="Выберите раздел. Наведите курсор на настройку для подсказки.",
  tip_showMissing="Показывает игроков, у которых по свежему отчёту их аддона нет камня здоровья в сумках.",
  tip_showUnknown="Показывает количество игроков, чьи сумки не подтверждены. Нет данных не означает, что камня нет.",
  tip_unknownExpanded="Разворачивает счётчик неизвестных состояний в список имён игроков.",
  tip_showReady="Показывает игроков с подтверждённым или предположительно выданным камнем. Выключено по умолчанию для компактности.",
  tip_showHSCD="Показывает известные таймеры КД камней здоровья отдельными строками. Не меняет список игроков без камней.",
  tip_showSS="Показывает игроков с видимым активным камнем души и оставшееся время. ~ означает последние известные данные.",
  tip_showSSCD="Показывает доступные отчёты о КД камней души у варлоков с Raid Lock.",
  tip_showStock="Показывает суммарные запасы по свежим отчётам варлоков. Нажмите на строку запасов для деталей.",
  tip_stockExpanded="Разворачивает запасы по отдельным варлокам. Неизвестные значения отображаются знаком ?.",
  tip_stockShards="Учитывает осколки души в надетых сумках, включая сумку реагентов. Банк не учитывается.",
  tip_stockHS="Учитывает камни здоровья в сумках варлоков группы.",
  tip_stockSS="Учитывает камни души в сумках варлоков группы.",
  tip_showCurses="Показывает распределение служебных проклятий и предупреждает о повторах. Не применяет заклинания.",
  tip_curseExpanded="Показывает отдельную строку с назначенным проклятием каждого варлока.",
  tip_showNonWarlock="Разрешает панель другим классам. Обмен данными может работать в фоне и без панели.",
  tip_showSolo="Разрешает отображение панели, когда вы вне группы.",
  tip_showParty="Разрешает отображение панели в группе, в том числе в подземелье, если это не рейд.",
  tip_showRaid="Разрешает отображение панели в рейде.",
  tip_share="Передаёт доступные данные о сумках, камнях и назначениях только через сообщения аддонов внутри группы. Выключение останавливает обмен.",
  tip_locked="Запрещает перемещение HUD за заголовок. Значок миникарты остаётся подвижным.",
  tip_language="Язык игры автоматически выбирает русский для русского клиента, иначе английский. Нажмите для ручного выбора или возврата к авто.",
  tip_scale="Изменяет размер компактной панели, не меняя окно настроек.",
  tip_reset="Возвращает панель на исходную позицию и снимает ручное скрытие. Правила видимости продолжают действовать.",
  tip_demo="Включает или выключает вымышленные данные рейда для проверки интерфейса. Эти данные не передаются в группу.",
  tip_sync="Обновляет доступные данные сумок и аур, запрашивает свежие отчёты у игроков с аддоном.",
  tip_toggleHUD="Вручную показывает или скрывает панель. Правила для одиночной игры, группы, рейда и класса действуют отдельно. Значок миникарты остаётся.",
  tip_minimapReset="Возвращает круглый значок миникарты на исходное место.",
  tip_curseSelect="Выбирает ваше назначенное проклятие. Название и иконка берутся из клиента игры, когда доступны. Без автоматического применения.",
  tip_close="Закрывает только окно настроек. Состояние видимости HUD не меняется.",
  tip_settings="Открывает настройки Raid Lock.",
  tip_hudHeader="Перетаскивайте за заголовок, если панель не закреплена. ПКМ открывает настройки.",
}
for k,v in pairs(extraEN) do en[k]=v end
for k,v in pairs(extraRU) do ru[k]=v end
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
    local loc=type(GetLocale)=="function" and GetLocale() or "enUS"
    if R.lang()=="ru" and loc=="ruRU" or R.lang()=="en" and (loc=="enUS" or loc=="enGB") then
      for _,spell in ipairs(c.ranks or {c.spell}) do
        local n=R.safe(C_Spell.GetSpellName,spell)
        if type(n)=="string" and n~="" then return n end
      end
    end
  end
  return c[R.lang()]
end
function R.curseIcon(id)
  local c=R.curseByID[id] or R.curseByID.none
  if c.spell and R.safe and C_Spell then
    for _,spell in ipairs(c.ranks or {c.spell}) do
      local icon=R.safe(C_Spell.GetSpellTexture,spell)
      if (type(icon)=="number" and icon>0) or (type(icon)=="string" and icon~="") then return icon end
    end
  end
  return c.icon
end
function R.curseShort(id)
  local c=R.curseByID[id] or R.curseByID.none
  return R.lang()=="ru" and c.shortRu or c.shortEn
end
