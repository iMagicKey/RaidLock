local name,R=...
local f=CreateFrame("Frame")
local events={"PLAYER_ENTERING_WORLD","GROUP_ROSTER_UPDATE","PLAYER_REGEN_ENABLED","PLAYER_REGEN_DISABLED",
  "BAG_UPDATE_DELAYED","BAG_UPDATE_COOLDOWN","UNIT_AURA","UNIT_SPELLCAST_SUCCEEDED","CHAT_MSG_ADDON",
  "TRADE_SHOW","TRADE_PLAYER_ITEM_CHANGED","TRADE_TARGET_ITEM_CHANGED","TRADE_ACCEPT_UPDATE",
  "TRADE_CLOSED","TRADE_REQUEST_CANCEL","UI_INFO_MESSAGE","PLAYER_LOGOUT"}
local function setup()
  R.initDB()
  local _,class=R.safe(UnitClass,"player");R.isLock=class=="WARLOCK"
  if C_ChatInfo then
    local result=R.safe(C_ChatInfo.RegisterAddonMessagePrefix,R.prefix)
    R.registered=result==0 or result==1 or R.safe(C_ChatInfo.IsAddonMessagePrefixRegistered,R.prefix)==true
  end
  R.createHUD()
  for _,event in ipairs(events) do
    local ok=pcall(f.RegisterEvent,f,event)
    if not ok then R.stats.errors=R.stats.errors+1 end
  end
  R.refreshRoster();R.resync();R.render()
  C_Timer.NewTicker(1.05,function() R.flush() end)
  C_Timer.NewTicker(1,function() if R.rosterPending and not R.inCombat() then R.refreshRoster() end;R.render() end)
  C_Timer.NewTicker(5,function() R.sample(); R.scanAuras() end)
  SLASH_RAIDLOCK1="/raidlock";SLASH_RAIDLOCK2="/rl"
  SlashCmdList.RAIDLOCK=function(msg)
    local cmd,arg=(msg or ""):match("^%s*(%S*)%s*(.-)%s*$");cmd=(cmd or ""):lower()
    if cmd=="" or cmd=="settings" then R.toggleOptions()
    elseif cmd=="toggle" then R.db.hidden=not R.db.hidden;R.demo=false;R.render()
    elseif cmd=="sync" then R.resync();R.render()
    elseif cmd=="demo" then R.demo=not R.demo;R.render();R.refreshOptions()
    elseif cmd=="debug" then R.debug()
    elseif cmd=="reset" then R.db.x=R.defaults.x;R.db.y=R.defaults.y;R.db.hidden=false;R.position();R.render()
    elseif cmd=="curse" and R.curseByID[arg] then R.selectCurse(arg)
    else R.print(R.L("cmd")) end
  end
end
f:RegisterEvent("ADDON_LOADED")
f:SetScript("OnEvent",function(self,event,...)
  if event=="ADDON_LOADED" then
    if ...~=name then return end
    self:UnregisterEvent("ADDON_LOADED");setup()
  elseif event=="GROUP_ROSTER_UPDATE" or event=="PLAYER_ENTERING_WORLD" then
    R.queue={};R.resync();R.scheduleSample(.5);R.render()
  elseif event=="PLAYER_REGEN_ENABLED" then
    R.refreshRoster();R.resync();R.scheduleSample(.25);R.render()
  elseif event=="PLAYER_REGEN_DISABLED" then R.render()
  elseif event=="BAG_UPDATE_DELAYED" or event=="BAG_UPDATE_COOLDOWN" then R.scheduleSample(.2)
  elseif event=="UNIT_AURA" then R.scheduleAura()
  elseif event=="UNIT_SPELLCAST_SUCCEEDED" then local unit,_,spell=...;R.castSucceeded(unit,spell)
  elseif event=="CHAT_MSG_ADDON" then R.receive(...)
  elseif event=="TRADE_SHOW" then R.tradeOpen()
  elseif event=="TRADE_PLAYER_ITEM_CHANGED" or event=="TRADE_TARGET_ITEM_CHANGED" then R.tradeSnapshot(true)
  elseif event=="TRADE_ACCEPT_UPDATE" then R.tradeAccept(...)
  elseif event=="TRADE_CLOSED" then R.tradeClosed()
  elseif event=="TRADE_REQUEST_CANCEL" then R.trade=nil
  elseif event=="UI_INFO_MESSAGE" then local _,msg=...;R.tradeResult(msg)
  elseif event=="PLAYER_LOGOUT" then R.savePosition()
  end
end)
