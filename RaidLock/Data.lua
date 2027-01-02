local _, R = ...
R.version = "0.3.1-beta"
R.protocol = "RL1"
R.prefix = "RaidLock1"
R.peerTTL, R.tradeTTL, R.auraFresh = 100, 900, 20
R.HS = {5512,19004,19005,5511,19006,19007,5509,19008,19009,5510,19010,19011,9421,19012,19013}
R.SS = {5232,16892,16893,16895,16896}
R.SSAuras = {20707,20762,20763,20764,20765}
R.shard = 6265
-- All artwork stays in the installed game. Resolve official item/spell textures
-- by ID first, with verified native texture paths as fallbacks. No external images.
R.iconDefs={
  hs={item=9421,path="INV_Stone_04"}, ss={spell=20707,path="Spell_Shadow_SoulGem"},
  shard={item=6265,path="INV_Misc_Gem_Amethyst_02"},
  curse={spell=440892,fallback=615099,path="Spell_Shadow_CurseOfMannoroth"},
  minimap={spell=20707,path="Spell_Shadow_SoulGem"},
  summon={spell=1326140,alt=698,path="Spell_Shadow_Twilight"},
  ready={path="INV_Misc_Note_01"}, pet={spell=688,path="Spell_Shadow_SummonImp"},
  sacrifice={spell=18788,path="Spell_Shadow_PsychicScream"},
  firestone={spell=6366,path="INV_Misc_Gem_Bloodstone_02"},
  spellstone={spell=17728,path="INV_Misc_Gem_Sapphire_01"},
  stats={path="INV_Misc_Book_09"},
  portal={spell=437169,alt=437311,path="Spell_Shadow_Twilight"},
  banish={spell=710,path="Spell_Shadow_Cripple"},spelllock={spell=19647,path="Spell_Shadow_MindRot"},
  devour={spell=19505,path="Spell_Nature_Purge"},fear={spell=5782,path="Spell_Shadow_Possession"},

}
R.icons={}
for key,entry in pairs(R.iconDefs) do R.icons[key]="Interface\\Icons\\"..entry.path end
local function validIcon(v)
  return type(v)=="number" and v>0 and v<2147483648 and v==math.floor(v) and v~=134400
    or type(v)=="string" and v:match("^Interface[/\\]Icons[/\\][%w_]+%.?[%w]*$")~=nil
end
R.validIcon=validIcon
local iconCache={}
function R.icon(key)
  local def=R.iconDefs[key]
  if not def then return "Interface\\Icons\\INV_Misc_QuestionMark" end
  if key=="curse" and R.curseIcon then return R.curseIcon("elements") end
  if iconCache[key] then return iconCache[key] end
  local icon
  if R.safe then
    if def.item and C_Item then icon=R.safe(C_Item.GetItemIconByID,def.item) end
    if not validIcon(icon) and def.spell and C_Spell then
      icon=R.safe(C_Spell.GetSpellTexture,def.spell)
      if not validIcon(icon) and def.alt then icon=R.safe(C_Spell.GetSpellTexture,def.alt) end
    end
    if validIcon(icon) then iconCache[key]=icon;return icon end
    local file=R.safe(GetFileIDFromPath,"Interface/Icons/"..def.path..".blp")
    if validIcon(file) then iconCache[key]=file;return file end
  end
  -- Path fallback remains valid even when game texture APIs temporarily lack data.
  return def.fallback or R.icons[key]
end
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
  language="auto", scale=1, locked=false, hudWidth=270, hudRows=12, hudCollapsed=false, missingExpanded=false, ssExpanded=false, ssCDExpanded=false, summonExpanded=false, summonKeywords="123; summ; sum; summon; port; summon me; summon please; summon pls; summ pls; sum pls; sum please; 123 pls; 123 *; port pls; port please; сум; суммон; саммон; сумон; самон; призыв; призови; суммон плиз; саммон плиз; суммон пожалуйста; суммон меня; саммон меня; порт; порт плиз; сумон плиз; сум плиз", showParty=true, showSolo=false, showRaid=true, minimapAngle=225,
  compactCombat=false, showReadiness=true, readyExpand=false, afterWipe=true,
  showBudget=true, shardReserve=3, showSummons=true, showHSAssignments=false, showSSPlans=true,
  parseSummonChat=true, parseHSChat=false, prioritizeRoles=true, showMyTasks=false, myOnlyHS=false,
  showPortal=true, showUtility=false, noCurseDuty=false,
  requireElements=true, requireRecklessness=false, requireWeakness=false, requireTongues=false, requireExhaustion=false,
  showPet=false, expectPet="any", expectSacrifice=false, expectImbue="none", showSessionStats=false,
  showMissing=true, showUnknown=true, unknownExpanded=false, showReady=false,
  showHSCD=false, showSS=true, showSSCD=true, showStock=true, stockExpanded=false,
  stockShards=true, stockHS=false, stockSS=false, showCurses=true, curseExpanded=false,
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
  cmd="Commands: /rl settings, toggle, tasks, ready, icons, sync, demo, debug, reset.",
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
  cmd="Команды: /rl settings, toggle, tasks, ready, icons, sync, demo, debug, reset.",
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
  tip_showSS="Show recipients of visible active Soulstones and their remaining time. Unavailable observations use a dash.",
  tip_showSSCD="Show available Soulstone cooldown reports from warlocks using Raid Lock.",
  tip_showStock="Show combined fresh reports of warlock supplies. Click the stock row to expand.",
  tip_stockExpanded="List supply counts by individual warlock. Unknown counts are shown as ?.",
  tip_stockShards="Include Soul Shards carried in equipped bags, including the reagent bag. Bank storage is excluded.",
  tip_stockHS="Include Healthstones carried by warlocks in the group.",
  tip_stockSS="Include Soulstones carried by warlocks in the group.",
  tip_showCurses="Show planned utility curse assignments and highlight duplicates. Does not cast spells.",
  tip_curseExpanded="Include individual curse rows in the detailed HUD (disable My Tasks to use it). All assignments remain in Raid Tasks.",
  tip_showNonWarlock="Allow the HUD on other classes; synchronization can work in the background without it.",
  tip_showSolo="Automatically show the HUD when ungrouped. The minimap can still open it manually.",
  tip_showParty="Automatically show the HUD upon entering a party. Manual visibility lasts until the group context changes.",
  tip_showRaid="Automatically show the HUD when entering a raid. Manual visibility lasts until the group context changes.",
  tip_share="Send available inventory, stone observations and assignments only through group addon messages. Off stops sharing and remote updates.",
  tip_locked="Prevent dragging the HUD by its title. The minimap launcher can still be moved.",
  tip_language="Game language selects Russian for a Russian client, otherwise English. Click to switch manually or return to automatic.",
  tip_scale="Change the size of the compact HUD without changing the settings window.",
  tip_reset="Return the HUD to its default position. Visibility settings are not changed.",
  tip_demo="Show or hide a fictional sample raid for checking the interface. Does not send sample data to your group.",
  tip_sync="Refresh permitted local inventory and aura data, and request fresh reports from installed group members.",
  tip_toggleHUD="Manually hide or show the HUD for this group context, even when automatic display is off. The minimap icon remains available.",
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
  tip_showSS="Показывает игроков с видимым активным камнем души и оставшееся время. Недоступные сведения обозначаются прочерком.",
  tip_showSSCD="Показывает доступные отчёты о КД камней души у варлоков с Raid Lock.",
  tip_showStock="Показывает суммарные запасы по свежим отчётам варлоков. Нажмите на строку запасов для деталей.",
  tip_stockExpanded="Разворачивает запасы по отдельным варлокам. Неизвестные значения отображаются знаком ?.",
  tip_stockShards="Учитывает осколки души в надетых сумках, включая сумку реагентов. Банк не учитывается.",
  tip_stockHS="Учитывает камни здоровья в сумках варлоков группы.",
  tip_stockSS="Учитывает камни души в сумках варлоков группы.",
  tip_showCurses="Показывает распределение служебных проклятий и предупреждает о повторах. Не применяет заклинания.",
  tip_curseExpanded="Показывает отдельную строку с назначенным проклятием каждого варлока.",
  tip_showNonWarlock="Разрешает панель другим классам. Обмен данными может работать в фоне и без панели.",
  tip_showSolo="Автоматически показывает панель вне группы. Через миникарту её всегда можно вызвать вручную.",
  tip_showParty="Автоматически показывает панель при вступлении в группу. Ручной выбор действует до смены контекста группы.",
  tip_showRaid="Автоматически показывает панель при вступлении в рейд. Ручной выбор действует до смены контекста группы.",
  tip_share="Передаёт доступные данные о сумках, камнях и назначениях только через сообщения аддонов внутри группы. Выключение останавливает обмен.",
  tip_locked="Запрещает перемещение HUD за заголовок. Значок миникарты остаётся подвижным.",
  tip_language="Язык игры автоматически выбирает русский для русского клиента, иначе английский. Нажмите для ручного выбора или возврата к авто.",
  tip_scale="Изменяет размер компактной панели, не меняя окно настроек.",
  tip_reset="Возвращает панель на исходную позицию. Правила видимости не меняются.",
  tip_demo="Включает или выключает вымышленные данные рейда для проверки интерфейса. Эти данные не передаются в группу.",
  tip_sync="Обновляет доступные данные сумок и аур, запрашивает свежие отчёты у игроков с аддоном.",
  tip_toggleHUD="Вручную показывает или скрывает панель в текущем контексте группы, даже если автопоказ отключён. Значок миникарты остаётся.",
  tip_minimapReset="Возвращает круглый значок миникарты на исходное место.",
  tip_curseSelect="Выбирает ваше назначенное проклятие. Название и иконка берутся из клиента игры, когда доступны. Без автоматического применения.",
  tip_close="Закрывает только окно настроек. Состояние видимости HUD не меняется.",
  tip_settings="Открывает настройки Raid Lock.",
  tip_hudHeader="Перетаскивайте за заголовок, если панель не закреплена. ПКМ открывает настройки.",
}
for k,v in pairs(extraEN) do en[k]=v end
for k,v in pairs(extraRU) do ru[k]=v end
-- Coordination and preparation locales. All interactive controls have matching hover help.
local featureLocales={
  sectionReady={"Raid readiness","Готовность к рейду"},
  sectionCoord={"Coordination","Координация"},
  showReadiness={"Ready check reminders","Проверка готовности"},
  readyExpand={"Expand at Ready Check","Разворачивать при проверке готовности"},
  afterWipe={"Recheck after wipe","Проверять после вайпа"},
  showBudget={"Soul Shard budget","Расчёт осколков"},
  showPet={"Personal utility reminders","Личные напоминания"},
  expectSacrifice={"Require Demonic Sacrifice","Требовать Жертвоприношение"},
  showSessionStats={"Session statistics","Статистика сессии"},
  compactCombat={"Compact in combat","Компактно в бою"},
  showSummons={"Summon queue","Очередь саммонов"},
  showHSAssignments={"HS subgroup assignments","Распределение групп HS"},
  showSSPlans={"Planned Soulstones","Назначения SS"},
  parseSummonChat={"Detect summon requests in chat","Распознавать запросы саммона в чате"},
  shardReserve={"Personal shard reserve","Личный резерв осколков"},
  expectPet={"Expected demon","Ожидаемый демон"},
  expectImbue={"Expected weapon imbue","Ожидаемые чары оружия"},
  tip_showReadiness={"Show actionable shortages, unknown data, and assignment warnings during preparation. Does not answer the game's Ready Check.","Показывает нехватки, неизвестные данные и предупреждения при подготовке. Не отвечает за вас на проверку готовности."},
  tip_readyExpand={"Temporarily use the expanded preparation HUD during a Ready Check, unless manually hidden or disabled in this group context.","Временно разворачивает подготовку при проверке готовности, если панель не скрыта вручную и разрешена в текущем контексте."},
  tip_afterWipe={"After a failed boss encounter, recheck accessible inventory and protection data and show the preparation summary.","После неудачной попытки босса обновляет доступные запасы и защиты и показывает сводку подготовки."},
  tip_showBudget={"Estimate minimum additional shards for confirmed shortages and queued work plus personal reserves. Unknown reports are separate.","Оценивает минимум осколков для подтверждённых нехваток и задач с учётом личного резерва. Неизвестные данные отдельно."},
  tip_showPet={"Check your own accessible demon, sacrifice and weapon imbue data. Missing, available and unreadable are distinct.","Проверяет доступные данные своего демона, жертвоприношения и чар. Отличает отсутствие от неизвестного статуса."},
  tip_expectSacrifice={"Remind you if the configured Demonic Sacrifice buff is verifiably absent. Enable only for a suitable build.","Напоминает, если подтверждено отсутствие эффекта Жертвоприношения. Включайте только для подходящей специализации."},
  tip_showSessionStats={"Show local-session net observed shard changes, completed HS trades, successful SS cast reports and manually declared summon completions.","Показывает за сессию наблюдаемые изменения запаса осколков, завершённые трейды HS, успешные применения SS и вручную отмеченные саммоны."},
  tip_compactCombat={"Collapse the HUD to icons and essential counts during combat. Previously observed data may be stale.","Сворачивает HUD до иконок и важных счётчиков в бою. Последние известные данные могут устареть."},
  tip_showSummons={"Show the synchronized summon queue in the main HUD. A request can be claimed manually; arrival is checked only when reliable range data is available.","Показывает общую очередь саммонов в HUD. Запрос можно взять вручную; прибытие проверяется только при достоверных данных о дистанции."},
  tip_showHSAssignments={"Show self-selected subgroup responsibilities and overlaps; this never trades or creates items automatically.","Показывает самостоятельно выбранные группы ответственности и пересечения. Не создаёт и не передаёт предметы автоматически."},
  tip_showSSPlans={"Show self-selected target plans separately from observed active Soulstones.","Показывает выбранные планы SS отдельно от фактически наблюдаемых активных камней."},
  tip_parseSummonChat={"Add unambiguous English or Russian summon requests from current roster members while readable. No automatic chat messages or casting.","Добавляет однозначные запросы саммона на русском или английском от участников группы, если чат доступен. Без автосообщений и автокаста."},
  tip_shardReserve={"Shards to keep available for personal utility in addition to estimated planned group work.","Сколько осколков оставить для личной пользы сверх предполагаемой групповой работы."},
  tip_expectPet={"Choose the demon required for your build, any demon, or no requirement. An inaccessible pet identity is not treated as missing.","Выберите требуемого демона для своей специализации, любого демона или отсутствие требования. Недоступные данные не считаются отсутствием."},
  tip_expectImbue={"Check the installed weapon enchant API for Firestone or Spellstone; choose no requirement if your build does not use either.","Проверяет через API чары Firestone или Spellstone. Если они не нужны вашей специализации, оставьте без требования."},
  pet_any={"Any demon","Любой демон"},
  pet_none={"No requirement","Без требования"},
  pet_imp={"Imp","Бес"},
  pet_voidwalker={"Voidwalker","Демон Бездны"},
  pet_sayaad={"Sayaad","Сайаад"},
  pet_felhunter={"Felhunter","Охотник Скверны"},
  pet_felguard={"Felguard","Страж Скверны"},
  imbue_none={"No requirement","Без требования"},
  imbue_firestone={"Firestone","Камень огня"},
  imbue_spellstone={"Spellstone","Камень чар"},
  tasks={"Raid tasks","Задачи рейда"},
  tip_tasks={"Open summon queue, assignments, readiness and session statistics.","Открывает очередь саммонов, назначения, готовность и статистику."},
  taskTarget={"Target","Персонаж"},
  tip_taskTarget={"Choose a current roster member without changing your in-game target.","Выберите участника группы без смены игровой цели."},
  taskRequest={"Request","Запросить"},
  taskClaim={"Claim","Взять"},
  taskRelease={"Release","Освободить"},
  taskDone={"Done","Готово"},
  tip_taskRequest={"Add a request for the selected player. Does not send a public message or cast a spell.","Добавляет запрос для выбранного игрока. Не отправляет сообщения в чат и не применяет заклинание."},
  tip_taskClaim={"Declare that you will handle this queued summon.","Отмечает, что вы займётесь этим саммоном."},
  tip_taskRelease={"Release your claimed summon for another warlock.","Освобождает взятый вами саммон для другого варлока."},
  tip_taskDone={"Manually mark your handled summon request completed. This is not a verified cast or arrival.","Вручную отмечает обработанный вами запрос завершённым. Это не подтверждённый каст или прибытие."},
  taskHSGroup={"My HS group","Моя группа HS"},
  tip_taskHSGroup={"Choose which raid subgroup you intend to supply, or leave unrestricted. Other warlocks can see your choice.","Выберите рейдовую подгруппу, которую будете снабжать, либо без ограничения. Другие варлоки увидят назначение."},
  taskSSPlan={"Plan SS","Назначить SS"},
  tip_taskSSPlan={"Choose the selected player as your planned Soulstone target; this does not cast the spell.","Выберите персонажа как цель планируемого SS, без применения заклинания."},
  taskClearSS={"Clear SS plan","Снять назначение SS"},
  tip_taskClearSS={"Remove your planned target; existing in-game auras are unaffected.","Удаляет план. Активные игровые эффекты не меняются."},
  taskNoTarget={"No roster target","Нет персонажа"},
  taskPreview={"Preview only; tasks are not sent","Превью: задачи не отправляются"},
  taskUnassigned={"Unassigned","Не назначено"},
  taskAllGroups={"All / unrestricted","Все / без ограничения"},
  taskGroup={"Group","Группа"},
  taskOpen={"Open","Свободен"},
  taskMine={"Mine","Мой"},
  taskPending={"Planned","Запланировано"},
  taskObserved={"Observed","Наблюдался"},
  taskConflict={"Overlap","Пересечение"},
  taskUnavailable={"Unavailable","Недоступно"},
  taskNoQueue={"No pending requests","Нет запросов"},
  summonQueue={"Summons","Саммоны"},
  hsAssignments={"HS assignments","Назначения HS"},
  ssPlans={"SS plans","Планы SS"},
  readyCheck={"Ready check","Готовность"},
  afterWipeStatus={"After wipe","После вайпа"},
  readyCheckStatus={"Ready Check","Проверка готовности"},
  manualReadyStatus={"Manual readiness check","Ручная проверка"},
  shardBudget={"Shard budget","Резерв осколков"},
  sessionStats={"Session statistics","Статистика сессии"},
  statsGained={"Shards gained (net)","Осколков получено (нетто)"},
  statsSpent={"Shards spent (net)","Осколков потрачено (нетто)"},
  statsHS={"HS trades","Трейды HS"},
  statsSummons={"Summons marked done","Саммоны отмечены"},
  statsSS={"SS casts","Касты SS"},
  readyClear={"No confirmed issues","Нет подтверждённых проблем"},
  readyIssues={"Preparation issues","Задачи подготовки"},
  tip_compactHUD={"Compact counts only. Hover for details; open raid tasks to manage assignments.","Только компактные счётчики. Подробности при наведении, назначения в окне задач."},
  hudManualVisible={"HUD manually visible","Панель показана вручную"},
  hudManualHidden={"HUD manually hidden","Панель скрыта вручную"},
  iconAudit={"Icon check","Проверка иконок"},
  tip_iconAudit={"Inspect square native game textures and their file IDs or paths. Share a screenshot if any icon is missing or distorted.","Проверяет квадратные игровые текстуры и их ID или пути. Пришлите скриншот, если иконка отсутствует или искажена."},
  iconFile={"Texture","Текстура"},
  tip_taskTabs={"Switch between coordination and readiness without changing the game target.","Переключает координацию и готовность без смены игровой цели."},
  taskCoordIntro={"Choose responsibilities; no automatic actions.","Выберите обязанности. Автоматических действий нет."},
  taskReadyIntro={"Available observed data, not a guarantee of readiness.","Доступные наблюдения, а не гарантия готовности."},
  taskSelectTarget={"Select roster member","Выбрать игрока"},
  noIssues={"No known issues","Нет известных проблем"},
  taskSyncRequired={"Group sync is disabled or unavailable","Обмен группы отключён или недоступен"},
}
for key,t in pairs(featureLocales) do en[key],ru[key]=t[1],t[2] end
local taskMore={
  taskScanReady={"Check now","Проверить сейчас"},tip_taskScanReady={"Open a manual 30-second readiness summary. Does not answer or initiate the game's Ready Check.","Открывает ручную 30-секундную сводку готовности. Не отвечает за вас и не запускает игровую проверку готовности."},
  taskCancel={"Cancel","Отменить"},tip_taskCancel={"Cancel your own request or claimed task without counting it as handled.","Отменяет собственный запрос или взятую задачу без записи о выполнении."},
  minimapIcon={"Minimap launcher","Значок миникарты"},
  autoHUD={"Auto visibility","Автоматическая видимость"},
  useAutoVisibility={"Return to automatic","Вернуть автопоказ"},
  tip_useAutoVisibility={"Clear manual visibility for the current group and apply the configured rules.","Сбрасывает ручную видимость для текущей группы и применяет заданные правила."},
  budgetHS={"Shard cost: HS","Осколки: HS"},
  budgetSummons={"Shard cost: summons","Осколки: саммоны"},
  budgetSS={"Shard cost: planned SS","Осколки: планы SS"},
  budgetGroupReserve={"Group reserve","Общий резерв"},
}
for key,t in pairs(taskMore) do en[key],ru[key]=t[1],t[2] end
local readinessLocales={
  readyMissingHS={"Confirmed missing HS","Подтверждённо без HS"},
  readyUnknownHS={"HS status unknown","Статус HS неизвестен"},
  readyEstimatedHS={"HS issued (unconfirmed)","HS выдан (не подтверждено)"},
  readyNoSS={"No active SS","Нет активного SS"},
  readyUnknownSS={"SS coverage unknown","Статус покрытия SS неизвестен"},
  readyExpiringSS={"SS expiring soon","SS скоро истечёт"},
  readyPlannedSS={"Planned SS absent","Назначенный SS отсутствует"},
  readyPlanUnknownSS={"Planned SS not verified","Назначенный SS не проверен"},
  readyDuplicatePlans={"Competing SS plans","Повтор назначения SS"},
  readyMissingCurse={"Curse not assigned","Проклятие не назначено"},
  readyCurseUnknown={"Curse report unknown","Назначение проклятия неизвестно"},
  readyDuplicateCurse={"Duplicate curse","Повтор проклятия"},
  readyDuplicateHSGroup={"Conflicting HS groups","Пересечение групп HS"},
  readySummons={"Pending summons","Незавершённые саммоны"},
  readyBudgetShort={"Shard shortfall","Нехватка осколков"},
  readyBudgetUnknown={"Shard plan incomplete","Расчёт осколков неполный"},
  readyOwnReserve={"Personal reserve short","Не хватает личного резерва"},
  readyPet={"Demon","Демон"},
  readySacrifice={"Demonic Sacrifice","Жертвоприношение демона"},
  readyFirestone={"Firestone","Камень огня"},
  readySpellstone={"Spellstone","Камень чар"},
  readyStatusReady={"Ready","Готово"},
  readyStatusMissing={"Missing","Отсутствует"},
  readyStatusUnknown={"Unknown","Неизвестно"},
  readyPetDead={"Pet dead","Демон мёртв"},
  readyPetMismatch={"Wrong demon","Другой демон"},
}
for key,t in pairs(readinessLocales) do en[key],ru[key]=t[1],t[2] end
local newLocales={
  showMyTasks={"My Tasks HUD","HUD: мои задачи"},
  tip_showMyTasks={"Show a short personal task list instead of the full raid ledger. Click any row for details. Turn off to restore the classic detailed HUD.","Показывает короткий личный список задач вместо общего списка рейда. Нажмите строку для деталей. Выключите для подробной панели."},
  myOnlyHS={"Only my HS responsibilities","Только мои задачи HS"},
  tip_myOnlyHS={"Filter confirmed shortages and requests to your assigned work. The group total remains visible in the detailed window.","Фильтрует подтверждённые нехватки и запросы по вашей ответственности. Общий итог остаётся в окне задач."},
  parseHSChat={"Detect HS requests in chat","Распознавать запросы HS"},
  tip_parseHSChat={"Read exact group requests such as hs, hs pls, хс and нужен хс. A request is not proof of empty bags. No chat messages are sent.","Читает точные запросы группы, например hs, хс, нужен хс. Запрос не доказывает пустые сумки. Сообщения не отправляются."},
  prioritizeRoles={"Tanks and healers first","Сначала танки и лекари"},
  tip_prioritizeRoles={"Sort by the game-reported assigned role, when readable. Unknown roles are not inferred from class.","Сортирует по роли, назначенной в игре, когда она доступна. Не определяет роль по классу."},
  showPortal={"Portal of Summoning","Портал призыва"},
  tip_showPortal={"Show declared portal providers, readable spell cooldown and estimated reagent cost. No portal activation or travel is automated.","Показывает назначенных создателей портала, доступный КД и оценку реагентов. Без автоматического портала и перемещения."},
  showUtility={"Demon & control assignments","Демоны и контроль"},
  tip_showUtility={"Display optional declared Imp, Banish, Spell Lock, Devour Magic and Fear duties. No automatic casting or targeting.","Показывает опциональные назначения беса, изгнания, запрета школы, рассеивания и страха. Без автокаста и выбора цели."},
  noCurseDuty={"No curse duty","Без задачи проклятия"},
  tip_noCurseDuty={"Explicitly declare that no utility curse is assigned to you. Does not satisfy required raid coverage.","Явно отметьте, что вам не назначено утилитарное проклятие. Не заменяет необходимое рейду покрытие."},
  requiredCurses={"Required curse plan (local)","Необходимые проклятия (локально)"},
  tip_requiredCurses={"Select only effects needed by your raid composition or encounter. This checks planned coverage, not active enemy debuffs.","Выберите только нужные составу или боссу эффекты. Проверяются назначения, а не активные дебаффы."},
  HSTasks={"HS tasks","Задачи HS"}, myTasks={"My tasks","Мои задачи"},
  hsRequested={"HS requested","Запрошен HS"}, hsRequests={"HS requests","Запросы HS"},
  hsRequestCount={"Requests (not inventory)","Запросы (не наличие)"},
  allRaid={"Raid overview","Весь рейд"}, taskInvite={"Invite sent","Приглашение"},
  tip_taskInvite={"Mark that you sent a summon invitation. This is a manual declaration, not verified acceptance or arrival.","Отметьте отправленное приглашение. Это ручная отметка, не подтверждение принятия или прибытия."},
  taskArrived={"Mark done","Завершить"},
  taskRetry={"Retry / release","Повтор / освободить"},
  taskInvited={"Invite pending","Ожидает принятия"},
  taskInviteObserved={"Recipient confirms prompt","Получен запрос призыва"},taskInviteEnded={"Prompt ended; verify arrival","Проверить прибытие"},
  taskHSRequest={"Request HS","Запрос HS"},
  tip_taskHSRequest={"Record an HS request for this member without claiming to know their inventory.","Запишите запрос HS для игрока, не утверждая, что знаете его сумки."},
  taskHSClaim={"Claim HS","Взять HS"}, tip_taskHSClaim={"Reserve this explicit HS request for yourself.","Возьмите этот явный запрос HS на себя."},
  taskHSRelease={"Release HS","Освободить HS"},tip_taskHSRelease={"Release your claimed HS request.","Освободите взятый вами запрос HS."},
  taskHSDone={"HS done","HS готов"},tip_taskHSDone={"Manually close an HS request without marking the player's inventory as confirmed.","Закройте запрос HS вручную, не подтверждая наличие камня в сумках."},
  taskHSCancel={"Cancel HS","Отменить HS"},tip_taskHSCancel={"Cancel an open or owned HS request.","Отмените свободный или взятый вами запрос HS."},
  taskGroups={"My HS groups","Мои группы HS"},taskAllShort={"All","Все"},
  tip_taskGroups={"Click each raid subgroup to toggle responsibility. All means unreserved support; explicit group assignments and claims take priority.","Нажмите каждую группу для переключения ответственности. Все — помощь без резерва; назначения и явные запросы имеют приоритет."},
  taskSSOther={"Active by other","Активен: другой"},taskSSUnknownSource={"Active, caster ?","Активен, варлок ?"},
  taskSSOwn={"Active by assigned","Активен: назначенный"}, taskSSCooldown={"Caster on CD","Варлок на КД"},taskSSBackup={"Backup","Резерв"},
  taskPortalProvider={"I'll provide portal","Я создам портал"},tip_taskPortalProvider={"Declare portal responsibility; this does not cast it. The budget adds its estimated cost without assuming every summon uses the portal.","Объявите ответственность за портал, без применения. В расчёт добавляется оценка стоимости, не предполагается замена всех саммонов."},
  portalUnknown={"Unknown","Неизвестно"},portalUnlearned={"Not learned","Не изучен"},
  portalProviders={"Portal providers","Порталы"}, taskUtilityTab={"Utility","Утилита"},taskUtility={"My utility","Моя утилита"},tip_taskUtility={"Cycle an optional raid duty. Imp uses a subgroup; control duties use a raid target mark. Assignment only.","Выберите опциональную задачу. Бес — подгруппа; контроль — метка цели. Только назначение."},
  taskMark={"Group / mark","Группа / метка"},tip_taskMark={"Cycle 1–8 or unset. This is a declared group or raid mark, not a game target change.","Переключите 1–8 или без выбора. Это назначенная группа или метка, а не смена игровой цели."},
  utility_none={"No duty","Без задачи"},utility_imp={"Imp / Blood Pact","Бес / Кровавый союз"},utility_banish={"Banish","Изгнание"},
  utility_spelllock={"Spell Lock","Запрет чар"},utility_devour={"Devour Magic","Пожирание магии"},utility_fear={"Fear","Страх"},
  readySSOnCD={"Assigned SS caster on CD","Назначенный SS на КД"},readySSCDUnknown={"SS caster CD unknown","КД варлока SS неизвестен"},
  readySSOther={"SS covered by another caster","SS наложен другим варлоком"},
  readyRequiredCurse={"Required curse unassigned","Не назначено нужное проклятие"},
  readyPortalConflict={"Multiple portal providers","Несколько создателей портала"},readyPortalUnavailable={"Planned portal unavailable","Назначенный портал недоступен"},
  readyUtilityConflict={"Overlapping utility duties","Совпадение задач контроля"},
  readyWarlockShort={"Warlocks short on shards","Варлокам не хватает осколков"},readyHSRequests={"Explicit HS requests","Запросы HS"},readyUnallocatedHS={"HS without assigned worker","HS без исполнителя"},
  budgetPortal={"Portal reagent estimate","Реагенты портала"},budgetOwn={"My shard plan","Мои осколки"},budgetPerLock={"Per-warlock plan","Расчёт по варлокам"},
  roleTank={"Tank","Танк"},roleHealer={"Healer","Лекарь"},roleDamage={"Damage","Боец"}, roleUnknown={"Role unknown","Роль неизвестна"},
  taskAssigned={"Assigned","Назначен"},taskNoWork={"No confirmed tasks","Нет подтверждённых задач"},
  taskGroupFilter={"My tasks only","Только мои задачи"},taskRosterAll={"Select player","Выбрать игрока"},
  tip_taskRosterAll={"Choose a player from the scrollable list. Selecting a row never changes the game target.","Выберите игрока из прокручиваемого списка. Выбор строки не меняет игровую цель."},
  taskRosterClose={"Back to tasks","Назад к задачам"},
}
for k,v in pairs(newLocales) do en[k],ru[k]=v[1],v[2] end
R.requiredCurseKeys={elements="requireElements",recklessness="requireRecklessness",weakness="requireWeakness",tongues="requireTongues",exhaustion="requireExhaustion"}
local accordionLocales={
  hudMissing={"No Healthstone","Без камня здоровья"},hudSS={"Soulstone","Камень души"},hudSSCD={"Soulstone cooldown","Камень души: кулдаун"},
  hudShards={"Soul Shards","Осколки души"},hudCurses={"Curses","Проклятия"},hudUnknownCD={"Unknown","Неизвестен"},
  hudUnavailable={"No verified information","Нет подтверждённых данных"},hudSectionToggle={"Click to expand or collapse this section.","Нажмите, чтобы развернуть или свернуть раздел."},
  hudMissingTip={"Confirmed missing Healthstones / total group members. Unknown and trade estimates are not counted as missing.","Подтверждённое отсутствие камня здоровья / весь состав группы. Неизвестные данные и выданные камни не считаются отсутствующими."},
  hudCollapse={"Collapse HUD","Свернуть панель"},hudExpand={"Expand HUD","Развернуть панель"},hudPin={"Pin position","Закрепить положение"},hudUnpin={"Unpin position","Открепить положение"},
  hudResize={"Drag to resize the HUD width and maximum visible rows.","Потяните, чтобы изменить ширину и максимальную высоту панели."},
  sectionVisibility={"Automatic visibility","Автопоказ панели"},
  sectionDisplay={"Appearance","Внешний вид"},sectionStock={"Soul Shards","Осколки души"},
  showMissing={"Show no Healthstone","Показывать раздел без камня здоровья"},showUnknown={"Unknown names in tooltip","Имена неизвестных в подсказке"},
  showSS={"Show Soulstone","Показывать раздел камня души"},showSSCD={"Show Soulstone cooldown","Показывать кулдаун камня души"},showStock={"Show Soul Shards","Показывать осколки души"},
  tip_showSS={"Show confirmed recipients and timers; unavailable data is shown as a dash.","Показывает подтверждённых получателей и таймеры; недоступные данные обозначаются прочерком."},
  tip_showStock={"Show each warlock's reported Soul Shards. Click the header to expand.","Показывает число осколков у каждого варлока. Нажмите заголовок для раскрытия."},
  tip_showUnknown={"List unknown players only in the Healthstone tooltip, never as missing.","Имена неизвестных только в подсказке камней здоровья, не в списке отсутствующих."},
  tip_toggleHUD={"Show the HUD if hidden by visibility rules, otherwise fold or unfold it.","Показывает HUD, если он скрыт правилом автопоказа; иначе сворачивает или разворачивает."},
  minimapHint={"Left-click: show / fold / unfold HUD. Right-click: settings. Drag: move icon.","ЛКМ: показать / свернуть / развернуть HUD. ПКМ: настройки. Перетаскивание: переместить значок."},
  tip_reset={"Reset HUD position and size; visibility rules are unchanged.","Сбрасывает позицию и размер панели; правила автопоказа не меняются."},
  tip_summonQueue={"Open summon queue management.","Открывает управление очередью саммонов."},
  hudInvited={"Invited","Приглашён"},hudVerifyArrival={"Verify arrival","Проверить"},
  hudSummons={"Summon queue","Очередь саммонов"},tip_hudSummons={"Active requests. Click to expand; click a player to manage their request. A warlock name means that warlock has claimed it.","Активные запросы. Нажмите для раскрытия; нажмите имя для управления запросом. Имя варлока означает, что он взял запрос."},
  summonKeywords={"Summon request phrases","Фразы запроса саммона"},tip_summonKeywords={"Separate exact phrases with semicolons or new lines. Use a final space and * for a prefix, e.g. 123 *. Case and extra whitespace are ignored.","Разделяйте точные фразы точкой с запятой или новой строкой. Пробел и * в конце обозначают начало фразы, например 123 *. Регистр и лишние пробелы не учитываются."},
  summonApply={"Apply phrases","Применить фразы"},summonDefaults={"Reset phrases","Фразы по умолчанию"},summonNear={"Nearby","Рядом"},summonFar={"Out of range","Вне радиуса"},summonUnknown={"Range unknown","Дистанция неизвестна"},summonWaiting={"Waiting","Ожидает"},summonInProgress={"Summoning","Самонит"},
}
for k,v in pairs(accordionLocales) do en[k],ru[k]=v[1],v[2] end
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
      if R.validIcon(icon) then return icon end
    end
  end
  return c.icon
end
function R.curseShort(id)
  local c=R.curseByID[id] or R.curseByID.none
  return R.lang()=="ru" and c.shortRu or c.shortEn
end
