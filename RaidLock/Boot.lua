local name,R=...
local f=CreateFrame("Frame")
local events={"PLAYER_ENTERING_WORLD","GROUP_ROSTER_UPDATE","PLAYER_REGEN_ENABLED","PLAYER_REGEN_DISABLED",
  "BAG_UPDATE_DELAYED","BAG_UPDATE_COOLDOWN","UNIT_AURA","UNIT_SPELLCAST_SUCCEEDED","CHAT_MSG_ADDON",
  "TRADE_SHOW","TRADE_PLAYER_ITEM_CHANGED","TRADE_TARGET_ITEM_CHANGED","TRADE_ACCEPT_UPDATE",
  "TRADE_CLOSED","TRADE_REQUEST_CANCEL","UI_INFO_MESSAGE","PLAYER_LOGOUT",
  "GROUP_JOINED","GROUP_LEFT","GROUP_FORMED","RAID_ROSTER_UPDATE",
  "READY_CHECK","READY_CHECK_FINISHED","ENCOUNTER_START","ENCOUNTER_END",
  "CHAT_MSG_PARTY","CHAT_MSG_PARTY_LEADER","CHAT_MSG_RAID","CHAT_MSG_RAID_LEADER",
  "CHAT_MSG_INSTANCE_CHAT","CHAT_MSG_INSTANCE_CHAT_LEADER","CHAT_MSG_WHISPER",
  "UNIT_PET","PLAYER_EQUIPMENT_CHANGED","SPELLS_CHANGED","CONFIRM_SUMMON"}
local function setup()
  R.initDB()
  local _,class=R.safe(UnitClass,"player");R.isLock=class=="WARLOCK"
  R.Coord.init();R.Ready.init();R.visibilityContext()
  if C_ChatInfo then
    local result=R.safe(C_ChatInfo.RegisterAddonMessagePrefix,R.prefix)
    R.registered=result==0 or result==1 or R.safe(C_ChatInfo.IsAddonMessagePrefixRegistered,R.prefix)==true
  end
  R.createHUD()
  R.createMinimap()
  for _,event in ipairs(events) do
    local ok=pcall(f.RegisterEvent,f,event)
    if not ok then R.stats.errors=R.stats.errors+1 end
  end
  R.refreshRoster();R.resync();R.render()
  C_Timer.NewTicker(1.05,function() R.flush() end)
  C_Timer.NewTicker(1,function()
    R.visibilityContext()
    if R.rosterPending and not R.inCombat() and R.refreshRoster() then R.sample(true);R.Coord.resync(true) end
    R.render()
  end)
  C_Timer.NewTicker(5,function() R.sample();R.scanAuras();R.Coord.prune(R.now());R.Coord.resync() end)
  SLASH_RAIDLOCK1="/raidlock";SLASH_RAIDLOCK2="/rl"
  SlashCmdList.RAIDLOCK=function(msg)
    local cmd,arg=(msg or ""):match("^%s*(%S*)%s*(.-)%s*$");cmd=(cmd or ""):lower()
    if cmd=="" or cmd=="settings" then R.toggleOptions()
    elseif cmd=="toggle" then R.toggleHUD()
    elseif cmd=="auto" then R.manualHUD=nil;R.render();R.refreshOptions()
    elseif cmd=="tasks" then R.openTasks()
    elseif cmd=="ready" then R.Ready.startCheck(30,true);R.openTasks("ready");R.render()
    elseif cmd=="icons" then R.openIconAudit()
    elseif cmd=="stats" then R.openTasks("ready")
    elseif cmd=="sync" then R.resync();R.render()
    elseif cmd=="demo" then
      if arg=="ready" then R.demo=true;R.demoReady=not R.demoReady else R.demo=not R.demo;R.demoReady=false end
      R.render();R.refreshOptions()
    elseif cmd=="debug" then R.debug()
    elseif cmd=="reset" then R.resetHUD()
    elseif cmd=="curse" and R.curseByID[arg] then R.selectCurse(arg)
    else R.print(R.L("cmd")) end
  end
end
f:RegisterEvent("ADDON_LOADED")
f:SetScript("OnEvent",function(self,event,...)
  if event=="ADDON_LOADED" then
    if ...~=name then return end
    self:UnregisterEvent("ADDON_LOADED");setup()
  elseif event=="GROUP_ROSTER_UPDATE" or event=="RAID_ROSTER_UPDATE" or event=="PLAYER_ENTERING_WORLD" or event=="GROUP_JOINED" or event=="GROUP_LEFT" or event=="GROUP_FORMED" then
    if event=="PLAYER_ENTERING_WORLD" then
      R.createMinimap()
      if R.coordRestoreAllowed==nil then
        local _,reloading=...
        R.coordRestoreAllowed=R.clean(reloading) and reloading==true
        if not R.coordRestoreAllowed then R.Coord.resume=nil end
      end
    end
    R.groupEvent(event,...)
    -- Group membership can settle just after the event. Do not clear the
    -- queue for an ordinary raid roster change, and do not wake a hidden HUD.
    if not R.rosterScheduled then
      R.rosterScheduled=true
      C_Timer.After(.4,function()
        R.rosterScheduled=false;R.visibilityContext();R.resync();R.scheduleSample(.5);R.render()
      end)
    end
    R.render()
  elseif event=="READY_CHECK" then
    local _,duration=...
    R.Ready.startCheck(duration);R.resync();R.render()
  elseif event=="READY_CHECK_FINISHED" then R.Ready.finishCheck();R.render()
  elseif event=="ENCOUNTER_START" then R.Ready.finishCheck(true);R.render()
  elseif event=="ENCOUNTER_END" then
    local _,_,_,_,success=...
    R.Ready.encounterEnd(success);R.scheduleSample(.5);R.render()
  elseif event=="CHAT_MSG_PARTY" or event=="CHAT_MSG_PARTY_LEADER" or event=="CHAT_MSG_RAID" or event=="CHAT_MSG_RAID_LEADER" or event=="CHAT_MSG_INSTANCE_CHAT" or event=="CHAT_MSG_INSTANCE_CHAT_LEADER" or event=="CHAT_MSG_WHISPER" then
    local msg,sender=...
    if R.Coord.chat(msg,sender) then R.render() end
  elseif event=="CONFIRM_SUMMON" then R.Coord.sampleIncoming(R.now());R.render()
  elseif event=="SPELLS_CHANGED" then R.portalCache=nil;R.Coord.resync(true);R.render()
  elseif event=="UNIT_PET" or event=="PLAYER_EQUIPMENT_CHANGED" then
    R.Ready.personalCache=nil;R.render()
  elseif event=="PLAYER_REGEN_ENABLED" then
    R.refreshRoster();R.resync();R.scheduleSample(.25);R.render()
  elseif event=="PLAYER_REGEN_DISABLED" then R.render()
  elseif event=="BAG_UPDATE_DELAYED" or event=="BAG_UPDATE_COOLDOWN" then R.scheduleSample(.2)
  elseif event=="UNIT_AURA" then R.scheduleAura()
  elseif event=="UNIT_SPELLCAST_SUCCEEDED" then local unit,castGUID,spell=...;R.castSucceeded(unit,spell,castGUID)
  elseif event=="CHAT_MSG_ADDON" then R.receive(...)
  elseif event=="TRADE_SHOW" then R.tradeOpen()
  elseif event=="TRADE_PLAYER_ITEM_CHANGED" or event=="TRADE_TARGET_ITEM_CHANGED" then R.tradeSnapshot(true)
  elseif event=="TRADE_ACCEPT_UPDATE" then R.tradeAccept(...)
  elseif event=="TRADE_CLOSED" then R.tradeClosed()
  elseif event=="TRADE_REQUEST_CANCEL" then R.trade=nil
  elseif event=="UI_INFO_MESSAGE" then local _,msg=...;R.tradeResult(msg)
  elseif event=="PLAYER_LOGOUT" then R.savePosition();R.Coord.save()
  end
end)
