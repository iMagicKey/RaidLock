-- Local deterministic tests. Do not confuse these with running in WoW Forever.
local R={}; local n=0
local function check(v,label) n=n+1; if not v then error("FAIL "..label,2) end end
local function eq(a,b,label) check(a==b,label.." expected "..tostring(b).." got "..tostring(a)) end
for _,file in ipairs({"Data.lua","Model.lua","Core.lua","Coordination.lua","Session.lua","UI.lua"}) do assert(loadfile("RaidLock/"..file))("RaidLock",R) end
local M=R.Model
local a,b,c="Player-1-00000001","Player-1-00000002","Player-1-00000003"
local now=100000
local function members() return {
  [a]={name="Lock A",class="WARLOCK",unit="player",connected=true},
  [b]={name="Lock B",class="WARLOCK",unit="party1",connected=true},
  [c]={name="Healer",class="PRIEST",unit="party2",connected=true}}
end
local function state(t,hs,curse,scd)
  return {t=t,hs=hs,ss=1,shards=10,hcd=0,scd=scd or 0,curse=curse or "none"}
end
local m=M.new();M.setRoster(m,members())
eq(M.hs(m,c,now),"unknown","no data is not missing")
check(M.trade(m,a,c,now,now),"record trade")
eq(M.hs(m,c,now),"given","trade estimate, not true owner data")
check(not M.trade(m,a,c,now,now),"duplicate trade")
check(M.state(m,c,state(now+1,0),now+1),"recipient report")
eq(M.hs(m,c,now+1),"missing","owner overrides a trade")
eq(M.hs(m,c,now+102),"unknown","stale owner no longer confirmed; old trade cannot resurrect")
check(M.trade(m,b,c,now+105,now+105),"new trade")
eq(M.hs(m,c,now+105),"given","new trade after missing")
check(M.state(m,c,state(now+106,1),now+106),"owner confirms")
eq(M.hs(m,c,now+106),"held","confirmed HS")
check(M.state(m,c,state(now+107,-1),now+107),"unknown bag");
eq(M.hs(m,c,now+107),"unknown","unknown report does not resurrect old transfer")
check(not M.trade(m,c,b,now+108,now+108),"nonwarlock report rejected")
check(not M.trade(m,a,c,now-901,now),"old trade rejected")
check(not M.trade(m,a,c,now+99,now),"future trade rejected")
check(not M.state(m,a,state(now,1001),now),"bad count rejected")
check(not M.state(m,a,state(now,1,"shadow"),now),"obsolete Curse of Shadow not available")
check(M.state(m,a,state(now,1,"elements"),now),"warlock A")
check(M.state(m,b,state(now,2,"elements"),now),"warlock B")
eq(M.view(m,now).conflicts.elements,2,"duplicate raid curse")
eq(M.view(m,now).totals.shards,20,"shard totals exclude nonlock")
eq(M.view(m,now).totals.hs,3,"HS stocks")
check(M.aura(m,c,now+1400,a,now,now,true),"active aura")
eq(#M.view(m,now).ss,1,"active SS")
check(not M.aura(m,c,0,nil,now,now,false),"remote same-time negative cannot override direct")
eq(#M.view(m,now+1401).ss,0,"SS expires")
check(M.aura(m,c,0,nil,now+1,now+1,true),"direct removal")
eq(#M.view(m,now+1).ss,0,"SS gone")
local s=state(now,2,"agony",now+1800)
local typ,decoded=M.decode(M.encodeState(s));eq(typ,"S","state wire");eq(decoded.shards,10,"shards wire");eq(decoded.curse,"agony","curse wire")
local typ2,d2=M.decode(M.encodeTrade(c,now));eq(typ2,"G","trade wire");eq(d2.target,c,"target wire")
local typ3,d3=M.decode(M.encodeAura(c,{t=now,expires=now+300,source=a}));eq(typ3,"A","aura wire");eq(d3.source,a,"source wire")
eq(M.decode("RL9|H"),nil,"unknown version")
eq(M.decode("RL1|S|bad|0|0|0|0|0|none"),nil,"malformed timestamp")
eq(M.decode("RL1|G|100000|bad"),nil,"malformed GUID")
eq(M.decode(string.rep("x",256)),nil,"oversized")
eq(M.decode("RL1|H|"),nil,"unexpected field")
M.setRoster(m,{[a]=members()[a]})
eq(m.trades[c],nil,"departed trades removed");eq(m.peers[b],nil,"departed peers removed");eq(m.auras[c],nil,"departed aura removed")
-- Actual core handlers with mocked Forever API.
local restrict,chatlock=false,false
local secrets={}
issecretvalue=function(v) return secrets[v]==true end
canaccessvalue=function(v) return not secrets[v] end
GetServerTime=function() return now end; GetTime=function() return now-500 end;GetLocale=function() return "ruRU" end
InCombatLockdown=function() return restrict end
C_Secrets={ShouldAurasBeSecret=function() return restrict end,ShouldSpellAuraBeSecret=function() return false end}
IsInRaid=function() return false end; IsInGroup=function() return true end; GetNumSubgroupMembers=function() return 2 end
GetNormalizedRealmName=function()return "Test" end
local ids={player=a,party1=b,party2=c,npc=c}
local ns={player="Lock A",party1="Lock B",party2="Healer",npc="Healer"}
UnitExists=function(u)return ids[u]~=nil end
UnitGUID=function(u)return ids[u] end
UnitFullName=function(u)return ns[u],"Test" end
UnitClass=function(u)return "Class",(u=="player" or u=="party1") and "WARLOCK" or "PRIEST" end
UnitIsConnected=function()return true end;UnitIsVisible=function()return true end
local sent={}
C_ChatInfo={InChatMessagingLockdown=function()return chatlock end,SendAddonMessage=function(pre,msg,chan) sent[#sent+1]={pre,msg,chan};return 0 end}
NUM_BAG_SLOTS=4
local bags={{itemID=9421,stackCount=1},{itemID=6265,stackCount=4},{itemID=16896,stackCount=1},{itemID=19013,stackCount=1}}
local reagentBag={{itemID=6265,stackCount=7}}
local scanned={}
C_Container={GetContainerNumSlots=function(i) scanned[i]=true;return i==0 and 5 or (i==5 and #reagentBag or 0) end,
  GetContainerItemInfo=function(i,j)return i==0 and bags[j] or (i==5 and reagentBag[j] or nil) end}
C_Item={GetItemSpell=function(id)return "item",id+100 end,GetItemCooldown=function()return 0,0,true end}
C_Timer={After=function(_,fn)fn()end}
C_UnitAuras={GetUnitAuraBySpellID=function(u,id) if u=="party2" and id==20765 then return {expirationTime=GetTime()+1400,sourceUnit="player"} end end}
ERR_TRADE_COMPLETE="complete";ERR_TRADE_CANCELLED="cancel";ERR_TRADE_BAG_FULL="full";ERR_TRADE_TARGET_BAG_FULL="target full";ERR_TRADE_MAX_COUNT_EXCEEDED="limit";ERR_TRADE_TARGET_MAX_COUNT_EXCEEDED="target limit"
local offered=true
GetTradePlayerItemLink=function(i) if i==1 and offered then return "|Hitem:9421|h[Major Healthstone]|h" end end
RaidLockDB={hidden=true,showParty=false,showSolo=true,curse="elements"}
R.initDB()
eq(R.db.hidden,nil,"old persistent hidden state removed");eq(R.db.showRaid,false,"legacy group rule migrated to raids")
eq(R.db.showParty,false,"legacy party rule preserved");eq(R.db.curse,"elements","old assignment preserved");eq(R.db.schema,4,"new settings schema")
local oldDB=RaidLockDB;RaidLockDB={schema=4,hudRows=9,showUnknown=true,showPortal=true,showUtility=true,coordResume={portal=true,utility="imp",mark=1}};R.initDB();eq(R.db.hudHeight,227,"legacy custom row limit migrated into fixed height");eq(R.db.showUnknown,nil,"old unknown-name preference removed");check(not R.db.showPortal and not R.db.showUtility,"retired feature flags off");check(not R.db.coordResume.portal and R.db.coordResume.utility=="none","old portal and utility declaration removed on load");RaidLockDB={};R.initDB();eq(R.db.showSolo,false,"fresh profile solo hidden");eq(R.db.showParty,true,"fresh party shown");eq(R.db.showRaid,true,"fresh raid shown");eq(R.db.hudCollapsed,false,"fresh HUD unfolded");eq(R.db.showSummons,true,"queue shown by default");eq(R.db.hudHeight,0,"fresh profile auto-fit height");R.db.summonExpanded=true;R.initDB();eq(R.db.summonExpanded,true,"schema 4 preferences survive reload");RaidLockDB=oldDB;R.initDB()
R.db.hidden=true;R.initDB();eq(R.db.hidden,nil,"hidden state never persists across reload");R.db.showParty=true;R.db.showRaid=true;R.Coord.init();R.Session.init()
check(R.refreshRoster(),"roster refresh");eq(R.me,a,"player id");eq(R.senderID("Lock B-Test"),b,"full sender mapping")
eq(R.groupMode(),"party","party visibility mode")
IsInRaid=function()return true end;eq(R.groupMode(),"raid","raid visibility mode")
IsInRaid=function()return false end;IsInGroup=function()return false end;eq(R.groupMode(),"solo","solo visibility mode")
IsInRaid=function()return nil end;IsInGroup=function()return nil end;eq(R.groupMode(),"solo","last known group mode if restricted")
IsInRaid=function()return false end;IsInGroup=function()return true end
eq(R.db.showHSCD,false,"HS cooldown default off"); eq(R.db.showMissing,true,"missing on");eq(R.db.showReady,false,"ready hidden")
eq(R.scanBags().hs,2,"all-rank bag scan");eq(R.scanBags().shards,11,"shard stack count includes reagent bag")
check(scanned[5] and not scanned[6] and not scanned[-1],"only equipped bags scanned");eq(R.lastBagIndex(),5,"Forever reagent bag included without total constant")
NUM_TOTAL_EQUIPPED_BAG_SLOTS=5;eq(R.lastBagIndex(),5,"total equipped bag slots respected")
eq(R.scanBags().ss,1,"SS count")
R.sample(true);eq(R.model.peers[a].hs,2,"self data");eq(R.model.peers[a].shards,11,"self shards including reagents")
local _,ownState=M.decode(R.queue.state.msg);eq(ownState.shards,11,"reagent bag count is synchronized")
R.castSucceeded("player",9521);eq(R.db.cooldowns.hs,now+120,"own HS cast cache")
R.scanAuras();eq(R.model.auras[c].expires,now+1400,"SS scanner");eq(R.model.auras[c].source,a,"SS source")
restrict=true;eq(R.readSS("party2"),nil,"no reading in combat");check(not R.refreshRoster(),"preserve roster in combat")
eq(R.model.auras[c].expires,now+1400,"last SS retained")
restrict=false
R.tradeOpen();R.tradeClosed();R.tradeResult(ERR_TRADE_CANCELLED);eq(R.model.trades[c],nil,"cancel is not a trade")
R.tradeOpen();R.tradeAccept(1,1);R.tradeClosed();R.tradeResult(ERR_TRADE_COMPLETE);eq(R.model.trades[c].from,a,"completed trade")
check(R.db.receipts[c]==now,"receipt saved")
R.receive(R.prefix,M.encodeState(state(now,0)),"PARTY","Healer-Test");eq(M.hs(R.model,c,now),"missing","same second owner report overrides")
R.receive(R.prefix,M.encodeState(state(now,1,"elements")),"PARTY","Lock B-Test");eq(R.model.peers[b].curse,"elements","sync curse")
R.receive(R.prefix,M.encodeState(state(now,1,"doom")),"PARTY","Unknown-Test");eq(R.model.peers[b].curse,"elements","outsider ignored")
R.receive(R.prefix,table.concat({"RL1","X",now,1,2,c},"|"),"PARTY","Lock B-Test")
eq(R.Coord.view(R.model,now).ssPlans[1].target,c,"coordination extension integrated with verified sender")
local extBefore=R.stats.received
R.receive(R.prefix,table.concat({"RL1","X",now,2,2,c},"|"),"RAID","Lock B-Test")
eq(R.stats.received,extBefore,"extension rejects wrong channel")
check(R.Coord.chat("123","Healer-Test"),"local chat request via current group")
eq(#R.Coord.view(R.model,now).summons,1,"summon request added")
check(R.Coord.claim(c),"claim local task");check(R.Coord.complete(c),"complete local task")
eq(R.Session.stats.summons,1,"completion stat tool integration")
eq(R.Session.stats.hs,1,"verified trade stat integration")
R.registered=true;R.queueMessage("hello",M.hello());chatlock=true;R.flush();eq(#sent,0,"no forbidden message")
chatlock=false;R.flush();eq(#sent,1,"queued message transmitted after unlock")
local old=R.db.language;R.db.language="ru";eq(R.L("unknown"),"Нет данных","ru localization");R.db.language="en";eq(R.L("unknown"),"Unknown","en localization");R.db.language=old
R.demo=true;local rows,v=R.makeRows(R.previewModel(),now);check(#rows>0,"preview model")
local function header(rows,key) for _,r in ipairs(rows) do if r.header and r.section==key then return r end end end
local function details(rows,key) local out={};for _,r in ipairs(rows) do if not r.header and r.section==key then out[#out+1]=r end end;return out end
eq(#rows,6,"six collapsed headers")
eq(header(rows,"missingExpanded").right,"2 / 6","confirmed missing over roster")
check(not header(rows,"missingExpanded").tip:find("Frostmage",1,true),"unknown player names are always omitted")
check(header(rows,"missingExpanded").tip:find(R.L("unknown")..": 1",1,true),"unknown player count remains distinct")
eq(header(rows,"summonExpanded").right,"2","active request count")
eq(#details(rows,"summonExpanded"),0,"collapsed queue no names")
R.db.summonExpanded=true;rows=R.makeRows(R.previewModel(),now)
local requests=details(rows,"summonExpanded");eq(#requests,2,"expanded queue shows both players")
eq(requests[1].left,"Frostmage","oldest summon first");eq(requests[1].right,"Shadowweaver","claiming warlock visible")
eq(requests[2].left,"Swiftblade","waiting player visible");eq(requests[2].right,R.L("summonWaiting"),"unclaimed status")
R.db.summonExpanded=false;R.db.missingExpanded=true;R.db.ssExpanded=true;R.db.ssCDExpanded=true;R.db.stockExpanded=true;R.db.curseExpanded=true
rows=R.makeRows(R.previewModel(),now);eq(#details(rows,"missingExpanded"),2,"only known missing players")
eq(details(rows,"ssExpanded")[1].left,"Lightpriest","SS recipient")
eq(details(rows,"ssExpanded")[1].right,"24:40","SS timer")
local multiple=R.previewModel();local guid1="Player-1-00000001";local guid2="Player-1-00000002";local guid3="Player-1-00000003"
M.aura(multiple,guid1,now+1700,guid2,now,now,true);M.aura(multiple,guid2,now+800,guid1,now,now,true);M.aura(multiple,guid3,now+400,guid2,now,now,true)
local multiRows=R.makeRows(multiple,now);local multi=details(multiRows,"ssExpanded")
eq(multi[1].right,"28:20","descending SS timer first");eq(multi[4].right,"06:40","descending SS last");check(header(multiRows,"ssExpanded").right:find("+2",1,true),"narrow width overflow")
R.db.hudWidth=480;multiRows=R.makeRows(multiple,now);check(header(multiRows,"ssExpanded").right:find("+1",1,true),"wider width fits more timers");R.db.hudWidth=R.defaults.hudWidth
local sampleQueue={summons={{id=guid1,name="Felcaster",claimedBy=guid2,claimName="Shadowweaver",invited=true,evidence="pending",inviteExpires=now+60}}};R.db.summonExpanded=true
local inviteRows=R.makeRows(multiple,now,sampleQueue);local invite=details(inviteRows,"summonExpanded")[1];eq(invite.right,"Shadowweaver","claiming lock remains visible during invitation");check(invite.tip:find("01:00",1,true),"invite countdown in tooltip");R.db.summonExpanded=false

eq(header(rows,"stockExpanded").right,"","no folded stock total")
eq(details(rows,"stockExpanded")[1].right,"12","shard count only")
for _,key in ipairs({"missingExpanded","ssExpanded","ssCDExpanded","stockExpanded","curseExpanded"}) do R.db[key]=false end
-- Secret value in a populated bag must not be interpreted as zero.
local token={};secrets[token]=true;bags[5]=token
eq(R.scanBags(),nil,"secret item makes snapshot unknown")
local APIcalls,bankFlags=0,true
C_Item.GetItemCount=function(id,bank,uses,reagentBank,accountBank)
  bankFlags=bankFlags and bank==false and uses==false and reagentBank==false and accountBank==false
  APIcalls=APIcalls+1
  if id==6265 then return 13 end
  return nil
end
local supplied=R.readSupplies(true);eq(supplied.shards,13,"direct shard count independent of secret item")
eq(supplied.hs,-1,"unreadable Healthstones remain unknown");eq(supplied.sources.shards,"itemCount","debug count source")
R.sample(true);eq(R.model.peers[a].shards,13,"independent direct count reaches own model")
check(APIcalls>0,"direct item API called");check(bankFlags,"count excludes banks and charges")
C_Item.GetItemCount=function(id) if id==6265 then return 0 end end
eq(R.readSupplies(true).shards,0,"known zero distinct from unknown")
C_Item.GetItemCount=function(id) if id==6265 then return token end end
eq(R.readSupplies(true).shards,-1,"secret direct value plus unreadable bags remains unknown")
bags[5]=nil
C_Item.GetItemCount=function(id) if id==6265 then return 0 end end
eq(R.readSupplies(true).shards,11,"positive equipped-bag evidence survives briefly stale direct zero")
C_Item.GetItemCount=nil
-- Exact Forever curse IDs and native textures; stable wire IDs stay compatible.
eq(R.curseByID.elements.spell,440892,"new Forever Elements rank one")
eq(R.curseByID.tongues.spell,1714,"Tongues correct spell")
C_Spell={GetSpellName=function(id) if id==440892 then return "Проклятие стихий" end end,
  GetSpellTexture=function(id) if id==440892 then return 615099 end end}
eq(R.curseName("elements"),"Проклятие стихий","native client curse name")
eq(R.curseIcon("elements"),615099,"native Elements icon")
eq(R.curseIcon("weakness"),136138,"fallback native texture")
eq(R.curseIcon("recklessness"),136225,"recklessness native fallback")
eq(R.curseIcon("tongues"),136140,"tongues native fallback")
R.db.language="en";eq(R.curseName("elements"),"Curse of the Elements","manual language uses correct English label")
R.db.language=old
-- API-native icons first, verified game paths or numeric ID fallback if unavailable.
C_Item.GetItemIconByID=function(id) if id==6265 then return 98765 elseif id==9421 then return 123456 end end
C_Spell.GetSpellTexture=function(id) if id==440892 then return 615099 elseif id==1326140 then return 137555 elseif id==20707 then return 136210 end end
eq(R.icon("shard"),98765,"native shard item texture wins")
eq(R.icon("hs"),123456,"native healthstone item texture wins")
eq(R.icon("summon"),137555,"current Forever summon spell texture")
eq(R.icon("ss"),136210,"native SS spell texture")
for key in pairs(R.iconDefs) do check(R.validIcon(R.icon(key)),"native or path fallback "..key) end
check(not R.validIcon(134400) and not R.validIcon(0) and not R.validIcon("broken") and not R.validIcon(math.huge),"invalid icons rejected")
R.demo=false
-- Validate defaults are translated in both languages.
for _,loc in pairs(R.locales) do for _,k in ipairs({"showMissing","showReady","showHSCD","showSS","showSSCD","showStock","stockShards","stockHS","stockSS","showCurses","share","locked","hide","settings","preview"}) do
  check(type(loc[k])=="string" and loc[k]~="","localized "..k)
end end
print("Raid Lock: "..n.." mock checks passed")
local frames={}
local lastFrame
local Methods={}
local function widget()
  local w={scripts={},events={},w=270,h=30,visible=true,scroll=0}
  setmetatable(w,{__index=function(_,k)return Methods[k] or function() end end})
  return w
end
function Methods:SetFrameStrata(v) self.strata=v end
function Methods:SetFlattensRenderLayers(v) self.flatten=v end
function Methods:SetToplevel(v) self.toplevel=v end
function Methods:Raise() self.raised=(rawget(self,"raised") or 0)+1 end
function Methods:EnableMouse(v) self.mouseEnabled=v end
function Methods:SetChecked(v) self.checked=not not v end
function Methods:GetChecked() return self.checked end
function Methods:SetHitRectInsets(...) self.insets={...} end
function Methods:CreateLine()return widget()end
function Methods:SetStartPoint(_,_,x,y) self.start={x,y} end
function Methods:SetEndPoint(_,_,x,y) self.finish={x,y} end
function Methods:SetThickness(v) self.thickness=v end
function Methods:SetSize(w,h) self.w,self.h=w,h end
function Methods:SetHeight(h) self.h=h end
function Methods:SetWidth(w) self.w=w end
function Methods:GetText() return self.value end
function Methods:GetHeight() return self.h end
function Methods:GetWidth() return self.w end
function Methods:GetCenter() return 100,100 end
function Methods:SetTexture(t) self.texture=t end
function Methods:SetColorTexture(...) self.colorTexture={...} end
function Methods:SetBackdrop(v) self.backdrop=v end
function Methods:SetPoint(...) self.anchor={...} end
function Methods:SetTexCoord(a,b,c,d) self.tex={a,b,c,d} end
function Methods:SetEnabled(v) self.enabled=v end
function Methods:IsEnabled() return self.enabled~=false end
function Methods:GetEffectiveScale()return 1 end
function Methods:GetLeft()return 30 end
function Methods:GetTop()return 800 end
function Methods:Show()self.visible=true end
function Methods:Hide()self.visible=false end
function Methods:IsShown()return self.visible end
function Methods:SetText(t)self.value=t end
function Methods:SetScript(k,v)self.scripts[k]=v end
function Methods:CreateFontString()return widget()end
function Methods:CreateTexture()return widget()end
function Methods:GetVerticalScroll()return self.scroll end
function Methods:SetVerticalScroll(x)self.scroll=x end
function Methods:RegisterEvent(event)self.events=self.events or {};self.events[event]=true end
function Methods:UnregisterEvent(event)self.events[event]=nil end
CreateFrame=function(kind,name,parent,template) local f=widget();f.kind=kind;f.parent=parent;f.template=template;lastFrame=f; if name then frames[name]=f end;return f end
UIParent=widget(); Minimap=widget(); Minimap:SetSize(140,140); GetCursorPosition=function()return 170,100 end; UISpecialFrames={}; STANDARD_TEXT_FONT="font"
RAID_CLASS_COLORS={WARLOCK={r=.7,g=.5,b=1}}
C_Timer.NewTicker=function()end
C_ChatInfo.RegisterAddonMessagePrefix=function()return 0 end
SlashCmdList={};tinsert=table.insert
R.createHUD();R.render()
check(R.hud:IsShown(),"lock HUD visible");eq(R.hud.flatten,true,"HUD renders as one layer");eq(R.hud.strata,"MEDIUM","HUD stays below dialogs")
check(not rawget(R.hud,"line"),"HUD has no header divider")
for _,b in ipairs({R.hud.gear,R.hud.collapseBtn}) do
  check(not rawget(b,"template") and not rawget(b,"backdrop") and not rawget(b,"label"),"header control uses only graphic art")
  check(b.mouseEnabled and b.w>=20 and b.h>=20,"graphic control retains its click target")
end
eq(#R.hud.gear.dots,3,"three graphic menu dots")
for i,mark in ipairs(R.hud.gear.dots) do
  eq(mark.w,2,"dot width");eq(mark.h,2,"dot height");eq(mark.anchor[4],(i-2)*5,"even horizontal spacing")
  local color=mark.colorTexture;R.hud.gear.scripts.OnEnter(R.hud.gear);R.hud.gear.scripts.OnLeave(R.hud.gear)
  eq(mark.colorTexture,color,"hover does not restyle graphic menu")
end
check(R.hud.collapseBtn.horizontal:IsShown() and not R.hud.collapseBtn.vertical:IsShown(),"expanded graphic is minus")
R.toggleOptions();check(R.options:IsShown(),"options visible");eq(R.options.flatten,true,"settings composited");eq(R.options.toplevel,true,"settings native focus");eq(R.options.raised,1,"explicit settings open raises")
check(not rawget(R.options,"toggle"),"no show/fold control in settings")
eq(R.options.preview.anchor[2],14,"preview fills former settings button space")
local before=R.db.showMissing;eq(R.options.checks.showMissing.kind,"CheckButton","native checkbox");eq(R.options.checks.showMissing.template,"UICheckButtonTemplate","game checkbox template");eq(R.options.checks.showMissing:GetChecked(),before,"checked state reflects database");R.options.checks.showMissing.scripts.OnClick()
eq(R.db.showMissing,not before,"real toggle callback");eq(R.options.checks.showMissing:GetChecked(),not before,"checkbox reflects changed setting");R.options.checks.showMissing.scripts.OnClick()
R.selectCurse("recklessness");eq(R.db.curse,"recklessness","real selection callback")
R.options.preview.scripts.OnClick();check(R.demo,"preview callback enabled")
R.options.preview.scripts.OnClick();check(not R.demo,"preview callback disabled")
R.options.close.scripts.OnClick();check(not R.options:IsShown(),"options close callback")
R.openOptions("curses");eq(R.options.selected,"curses","direct category selection")
eq(#R.optionSections,6,"six categorized settings sections");check(not rawget(R.options.pages,"ready"),"preparation settings removed");check(not rawget(R.options,"audit"),"no icon audit button");check(not rawget(R.options.checks,"showNonWarlock"),"no other class HUD setting");check(rawget(R.options.tabs.main,"fill"),"quiet category uses borderless texture")
eq(R.optionSections[1].id,"main","general settings first")
local displayKeys={showMissing=true,showSS=true,showSSCD=true,showStock=true,showCurses=true,showSummons=true}
for _,k in ipairs(R.optionSections[1].checks) do check(displayKeys[k],"general contains HUD visibility control "..k);displayKeys[k]=nil end
check(next(displayKeys)==nil,"all six HUD toggles in General")
check(not rawget(R.options.checks,"showUnknown"),"no unknown names setting")
check(not rawget(R.options.checks,"locked"),"position lock only in context menu")
check(not rawget(R.options,"tasksBtn"),"no redundant queue management button")
for _,section in ipairs(R.optionSections) do
  eq(R.options.pages[section.id]:IsShown(),section.id=="curses","only selected section visible")
  for _,k in ipairs(section.checks) do
    check(R.options.checks[k].tipKey=="tip_"..k and R.locales.en["tip_"..k] and R.locales.ru["tip_"..k],"localized hover help "..k)
  end
end
for _,id in ipairs({"weakness","elements","recklessness","tongues"}) do
  local cb=R.options.curseButtons[id];check(cb and cb.icon and cb.icon.texture==R.curseIcon(id),"native curse texture "..id)
  cb.scripts.OnClick();eq(R.db.curse,id,"direct curse selection "..id)
end
R.options.preview.scripts.OnClick(); R.options.close.scripts.OnClick()
check(R.demo and R.hud:IsShown(),"closing settings keeps preview visible")
R.demo=false;R.render()
R.createMinimap();local mini=R.minimap;check(mini and mini:IsShown(),"minimap button independent")
R.hud.collapseBtn.scripts.OnClick();check(R.hud:IsShown() and R.db.hudCollapsed and not R.hud.scroll:IsShown(),"fold keeps one strip");check(mini:IsShown(),"minimap remains visible")
check(R.hud.collapseBtn.horizontal:IsShown() and R.hud.collapseBtn.vertical:IsShown(),"folded graphic is plus")
local _,epochBefore=R.visibilityContext();R.refreshRoster();R.render()
check(R.db.hudCollapsed and R.hud:IsShown(),"ordinary roster update keeps folded strip")
mini.scripts.OnClick(mini,"LeftButton");check(not R.db.hudCollapsed and R.hud.scroll:IsShown(),"left click unfolds HUD")
check(not R.hud.collapseBtn.vertical:IsShown(),"minimap unfold restores minus")
mini.scripts.OnClick(mini,"RightButton");check(R.options:IsShown(),"right click opens settings")
R.options.close.scripts.OnClick();check(R.hud:IsShown(),"closing settings keeps live HUD")
R.manualHUD=nil;R.db.showParty=false;R.render();check(not R.hud:IsShown(),"party auto rule")
mini.scripts.OnClick(mini,"LeftButton");check(R.hud:IsShown(),"manual show works even when auto rule off")
R.hud.collapseBtn.scripts.OnClick();check(R.hud:IsShown() and R.db.hudCollapsed,"fold in party")
IsInRaid=function()return true end;R.db.showRaid=true;R.render();check(R.hud:IsShown(),"raid transition respects raid rule")
eq(R.manualHUD,nil,"new context uses automatic rule")
check(select(2,R.visibilityContext())>epochBefore,"context epoch advances on raid conversion")
-- A raid with <=5 members is still a raid, not a party. Capture real subgroups.
GetNumGroupMembers=function()return 3 end
for i,k in ipairs({"player","party1","party2"}) do ids["raid"..i]=ids[k];ns["raid"..i]=ns[k] end
local oldClass=UnitClass;UnitClass=function(u) if u=="raid1" or u=="raid2" then return "Warlock","WARLOCK" end;return oldClass(u) end
GetRaidRosterInfo=function(i)return ns["raid"..i],0,i==3 and 2 or 1,60,"Class",i<3 and "WARLOCK" or "PRIEST","Zone",true end
check(R.refreshRoster(),"active raid roster uses raid units")
eq(R.model.members[c].subgroup,2,"raid subgroup captured for HS assignments")
R.hideHUD();R.groupEvent("GROUP_JOINED",1,"Party-1-new");R.refreshRoster();R.render()
check(R.hud:IsShown(),"confirmed new raid resets manual hide")
GetNumGroupMembers=nil
R.db.showRaid=false;R.render();check(not R.hud:IsShown(),"raid rule")
IsInRaid=function()return false end;IsInGroup=function()return false end
R.db.showSolo=true;R.render();check(R.hud:IsShown(),"solo enabled")
R.db.showSolo=false;R.render();check(not R.hud:IsShown(),"solo disabled")
R.db.showSolo=true;R.db.showParty=true;R.db.showRaid=true;IsInGroup=function()return true end
mini.scripts.OnDragStart(mini);mini.scripts.OnDragStop(mini);eq(R.db.minimapAngle,0,"drag persists angle")
R.hideHUD();R.resetHUD();check(R.hud:IsShown() and R.db.hudCollapsed,"position reset preserves collapsed strip")
R.manualHUD=nil;R.render();check(R.hud:IsShown(),"return to automatic visibility")
R.refreshRoster();R.sample(true)
R.setHUDCollapsed(false);R.render();local normal=R.makeRows(R.model,now);local height=R.hud.h
restrict=true;R.render();local combat=R.makeRows(R.model,now)
eq(#combat,#normal,"combat preserves collapsed header count");eq(R.hud.h,height,"combat preserves window height")
for i,r in ipairs(combat) do eq(r.section,normal[i].section,"combat preserves header ordering");if r.ico then check(R.validIcon(r.ico),"native icon in combat") end end
check(R.hud.scroll:IsShown(),"combat preserves main scroller")
restrict=false;R.render();check(R.hud.scroll:IsShown(),"same view after combat")
R.db.ssExpanded=true;M.aura(R.model,c,now+1200,a,now,now,true)
local active=R.makeRows(R.model,now);local visibleSS=details(active,"ssExpanded");eq(visibleSS[1].right,"20:00","readable SS detail timer")
restrict=true;local combatSS=R.makeRows(R.model,now);eq(#details(combatSS,"ssExpanded"),#visibleSS,"expanded SS rows preserved entering combat");eq(details(combatSS,"ssExpanded")[1].right,"-","restricted SS timer becomes dash");eq(header(combatSS,"ssExpanded").right,"-","restricted header becomes dash");restrict=false;R.db.ssExpanded=false

local locked=R.db.locked
check(not rawget(R.hud,"pin") and not rawget(R.hud,"taskBtn"),"only menu and collapse controls in HUD header")
local nativeEntries={}
MenuUtil={CreateContextMenu=function(owner,build)
  nativeEntries={};build(owner,{CreateButton=function(_,label,cb)nativeEntries[#nativeEntries+1]={label=label,action=cb} end})
end}
R.hud.gear.scripts.OnClick();eq(#nativeEntries,2,"native header menu has two entries")
eq(nativeEntries[2].label,R.L(locked and "hudUnpin" or "hudPin"),"lock menu label")
nativeEntries[2].action();eq(R.db.locked,not locked,"menu toggles position lock")
if R.db.locked then R.hud.header.scripts.OnDragStart();check(not R.hud.moving,"locked header cannot move") end
R.hud.gear.scripts.OnClick();nativeEntries[2].action();eq(R.db.locked,locked,"menu unlocks")
if not R.db.locked then R.hud.header.scripts.OnDragStart();check(R.hud.moving,"unlocked header moves");R.hud.header.scripts.OnDragStop();check(not R.hud.moving,"drag ends normally") end
R.hud.header.scripts.OnClick(R.hud.header,"RightButton");nativeEntries[1].action();check(R.options:IsShown(),"header right-click menu opens settings")
R.options.close.scripts.OnClick();MenuUtil=nil
R.setHUDCollapsed(true);R.hud.gear.scripts.OnClick();check(R.hudMenu:IsShown(),"fallback menu works while folded");eq(R.hudMenu.parent,UIParent,"menu independent of HUD flattened layer");eq(R.hudMenu.flatten,true,"fallback menu also flattened")
R.render();check(R.hudMenu:IsShown(),"timer refresh does not dismiss folded menu")
R.hudMenu.items[2].scripts.OnClick();eq(R.db.locked,not locked,"fallback menu toggles position lock")
R.hud.gear.scripts.OnClick();R.hudMenu.items[2].scripts.OnClick();eq(R.db.locked,locked,"fallback unlocks")
R.setHUDCollapsed(false)
local grip=R.hud.grip
eq(#grip.marks,3,"three native diagonal strokes");eq(grip.w,18,"invisible grip target remains generous");eq(grip.mouseEnabled,true,"hidden artwork does not disable mouse")
for _,mark in ipairs(grip.marks) do check(not mark:IsShown(),"resize marks initially invisible");eq(mark.finish[1]-mark.start[1],mark.finish[2]-mark.start[2],"45 degree stroke");eq(mark.thickness,1.2,"thin stroke") end
grip.scripts.OnEnter(grip);for _,mark in ipairs(grip.marks) do check(mark:IsShown(),"hover shows every mark") end
grip.scripts.OnLeave(grip);for _,mark in ipairs(grip.marks) do check(not mark:IsShown(),"leave hides every mark") end
grip.scripts.OnMouseDown(grip,"RightButton");check(not R.hud.resizing,"right click does not resize")
grip.scripts.OnEnter(grip)
R.hud.grip.scripts.OnMouseDown(R.hud.grip,"LeftButton");R.hud:SetSize(350,247);R.render();eq(R.hud.h,247,"timer refresh during resize does not change height")
grip.scripts.OnLeave(grip);for _,mark in ipairs(grip.marks) do check(mark:IsShown(),"drag keeps marks visible") end;grip.scripts.OnMouseUp(grip,"RightButton");check(R.hud.resizing,"right release does not end left drag");grip.scripts.OnMouseUp(grip,"LeftButton");for _,mark in ipairs(grip.marks) do check(not mark:IsShown(),"release outside hides marks") end;eq(R.db.hudWidth,350,"resize persists width");eq(R.db.hudHeight,247,"resize persists exact pixel height");eq(R.hud.h,247,"actual frame height exact even with few rows")
R.db.missingExpanded=true;R.render();eq(R.hud.h,247,"expanding section preserves fixed height");R.db.missingExpanded=false;R.render();eq(R.hud.h,247,"collapsing section preserves fixed height")
grip.scripts.OnEnter(grip);R.setHUDCollapsed(true);for _,mark in ipairs(grip.marks) do check(not mark:IsShown(),"fold hides grip artwork") end;eq(R.hud.h,29,"fold is only header");eq(R.db.hudHeight,247,"fold does not overwrite stored height");R.setHUDCollapsed(false);eq(R.hud.h,247,"unfold restores exact height")
restrict=true;R.render();eq(R.hud.h,247,"combat preserves resized height");restrict=false;R.initDB();R.render();eq(R.hud.h,247,"database reload preserves exact height")
R.hud.grip.scripts.OnMouseDown(R.hud.grip,"LeftButton");R.hud:SetSize(370,232);R.hud.scripts.OnHide(R.hud);eq(R.db.hudHeight,232,"hiding mid-resize preserves size");check(not R.hud.resizing,"hiding mid-resize clears drag guard");for _,mark in ipairs(grip.marks) do check(not mark:IsShown(),"HUD hide clears grip artwork") end;R.render();eq(R.hud.h,232,"show restores saved height")
R.resetHUD();eq(R.db.hudHeight,0,"reset restores compact automatic height")
for _,k in ipairs({"sessionStats","statsGained","statsSpent","useAutoVisibility","tip_useAutoVisibility"}) do
  check(R.locales.en[k] and R.locales.ru[k],"new control localized "..k)
end
R.hideHUD();R.options.autoVisibility.scripts.OnClick()
check(R.manualHUD==nil and R.hud:IsShown(),"return to automatic via settings")
R.openIconAudit();check(R.iconAudit:IsShown(),"icon inspection gallery opens");eq(R.iconAudit.flatten,true,"diagnostic dialog flattened");eq(R.iconAudit.toplevel,true,"diagnostic dialog raises on interaction")
for _,card in ipairs(R.iconAudit.cards) do
  local icon=card.button.icon;check(icon.w==icon.h and icon.w>=40,"gallery icon square")
  check(R.validIcon(icon.texture),"gallery native texture")
  check(icon.tex and icon.tex[1]>=0 and icon.tex[2]<=1 and icon.tex[3]==icon.tex[1] and icon.tex[4]==icon.tex[2],"symmetric native crop")
end
R.iconAudit.close.scripts.OnClick()
R.openTasks("summons");check(R.tasks:IsShown(),"task window opens");eq(R.tasks.flatten,true,"task window flattened");eq(R.tasks.toplevel,true,"task window native focus");local taskRaise=R.tasks.raised;R.render();eq(R.tasks.raised,taskRaise,"periodic refresh does not steal focus")
R.openOptions();check(R.options:IsShown() and not R.tasks:IsShown(),"options replaces task dialog")
R.openIconAudit();check(R.iconAudit:IsShown() and not R.options:IsShown(),"icon audit replaces options dialog")
R.openTasks("summons");check(R.tasks:IsShown() and not R.iconAudit:IsShown(),"tasks replaces icon audit dialog")

eq(R.tasks.selected,"summons","queue task tab")
R.openTasks("assignments");eq(R.tasks.selected,"assignments","assignments tab")
R.openTasks("stats");eq(R.tasks.selected,"stats","session stats tab");check(not rawget(R.tasks.pages,"ready"),"no readiness tab");check(not rawget(R.tasks,"scanReady"),"no preparation scan button")
R.tasks.close.scripts.OnClick()
assert(loadfile("RaidLock/Boot.lua"))("RaidLock",R)
local boot=lastFrame;boot.scripts.OnEvent(boot,"ADDON_LOADED","RaidLock")
check(boot.events.CHAT_MSG_ADDON,"boot registered sync")
check(boot.events.GROUP_JOINED and boot.events.CHAT_MSG_RAID,"coordination events registered")
for _,event in ipairs({"READY_CHECK","READY_CHECK_FINISHED","ENCOUNTER_START","ENCOUNTER_END","UNIT_PET","PLAYER_EQUIPMENT_CHANGED"}) do check(not boot.events[event],"retired raid prep event "..event) end
check(R.Session.startCheck==nil,"no readiness runtime")
boot.scripts.OnEvent(boot,"CHAT_MSG_PARTY","123","Healer-Test");eq(#R.Coord.view(R.model,now).summons,1,"boot readable group chat request")
check(not boot.events.CHAT_MSG_WHISPER,"summon chat restricted to group channels")
R.db.summonExpanded=false;local activeRows=R.makeRows(R.model,now);eq(header(activeRows,"summonExpanded").right,"1","live queue counter in main HUD")
R.db.summonExpanded=true;activeRows=R.makeRows(R.model,now);eq(details(activeRows,"summonExpanded")[1].left,"Healer","live request rendered inside HUD")
R.setHUDCollapsed(false);R.render();local function clickLiveSummon()
  local current=R.makeRows(R.model,now)
  for i,r in ipairs(current) do if r.section=="summonExpanded" and not r.header and r.left=="Healer" then R.hud.rows[i].scripts.OnClick(R.hud.rows[i]);return end end
  error("missing summon row")
end
clickLiveSummon();check(R.hudMenu:IsShown() and not R.tasks:IsShown(),"queue row opens a local context menu, not a task dialog")
local function selectRequestAction(key)
  for _,item in ipairs(R.hudMenu.items) do if item:IsShown() and item.label.value==R.L(key) then item.scripts.OnClick();return end end
  error("missing menu action "..key)
end
selectRequestAction("taskClaim");eq(R.Coord.view(R.model,now).summons[1].claimedBy,R.me,"row menu claim updates shared queue")
clickLiveSummon();selectRequestAction("taskInvite");check(R.Coord.view(R.model,now).summons[1].invited,"row menu invitation updates shared queue")
clickLiveSummon();selectRequestAction("taskRelease");eq(R.Coord.view(R.model,now).summons[1].claimedBy,nil,"row menu release updates shared queue")
R.db.summonExpanded=false;R.render()

check(not boot.events.COMBAT_LOG_EVENT_UNFILTERED,"no restricted combat log event")
check(type(SlashCmdList.RAIDLOCK)=="function","slash registered")
SlashCmdList.RAIDLOCK("demo");check(R.demo,"slash preview")
SlashCmdList.RAIDLOCK("demo");check(not R.demo,"slash exits preview")
-- New controls: preserve legacy mode as an explicit toggle; click target opens
-- a scrollable current roster picker, not a protected game target change.
R.demo=false;R.refreshRoster();R.sample(true);R.openTasks("assignments")
local f=R.tasks
f.pages.assignments.targetControl.scripts.OnClick()
check(f.roster:IsShown() and f.rosterOpen,"scrollable roster opens from target control")
check(#f.roster.rows>=2,"roster rows populated")
f.roster.rows[2].scripts.OnClick(f.roster.rows[2])
check(not f.rosterOpen and not f.roster:IsShown(),"selecting roster row returns to tasks")
check(not rawget(f.pages,"utility") and not rawget(f,"portalBtn") and not rawget(f,"utilityBtn"),"retired utility/portal controls absent")
R.openTasks("assignments")
check(rawget(f,"groupButtons")==nil,"HS assignments absent from task UI")
R.openOptions("curses")
check(not rawget(R.options,"requireButtons"),"required curse preparation checklist removed")
R.options.checks.noCurseDuty.scripts.OnClick()
check(R.db.noCurseDuty and R.db.curse=="none","explicit no curse duty control")
R.selectCurse("elements");eq(R.db.noCurseDuty,false,"selecting a curse clears opt-out")
R.openOptions("coord");check(not R.tasks:IsShown(),"opening settings closes task overlay")
R.options.summonEdit:SetText("please summon me; 777 *");R.options.summonApply.scripts.OnClick()
eq(R.db.summonKeywords,"please summon me; 777 *","custom summon phrases saved")
check(R.Coord.summonMatch("777 sum please",R.db.summonKeywords),"custom prefix")
check(not R.Coord.summonMatch("123",R.db.summonKeywords),"custom list replaces defaults")
R.options.summonDefaults.scripts.OnClick();eq(R.db.summonKeywords,R.defaults.summonKeywords,"restore default phrases")
R.demo=true;R.setHUDCollapsed(false);R.db.summonExpanded=false;R.render()
local function clickSection(key)
  local rows=R.makeRows(R.previewModel(),now);for i,r in ipairs(rows) do if r.header and r.section==key then R.hud.rows[i].scripts.OnClick(R.hud.rows[i]);return end end
  error("missing header "..key)
end
clickSection("summonExpanded");check(R.db.summonExpanded,"queue header click expands")
local rows=R.makeRows(R.previewModel(),now);eq(#details(rows,"summonExpanded"),2,"click shows requests in main HUD")
clickSection("summonExpanded");check(not R.db.summonExpanded,"second click folds queue")
for _,key in ipairs({"missingExpanded","ssExpanded","ssCDExpanded","stockExpanded","curseExpanded"}) do
  R.db[key]=false;R.render();clickSection(key);check(R.db[key],"independent header expands "..key);clickSection(key);check(not R.db[key],"independent header collapses "..key)
end
R.demo=false
-- Both locales: no placeholder keys, native square icons, preview never sends.
for _,lang in ipairs({"en","ru"}) do
  R.db.language=lang;R.demo=true;R.refreshOptions()
  local view=R.makeRows(R.previewModel(),now,false)
  for _,x in ipairs(view) do
    check(type(x.left)=="string" and x.left~="","localized preview row")
    if x.ico then check(R.validIcon(x.ico),"preview native icon") end
  end
  R.openOptions("main");eq(R.options.pages.main.title.value,R.L("sectionMain"),"localized general settings title")
end
R.demo=false
SlashCmdList.RAIDLOCK("stats");eq(R.tasks.selected,"stats","stats slash opens separate statistics")
eq(#R.tasks.pages.stats.rows,5,"all five session counters available")
R.db.showNonWarlock=true;R.isLock=false;R.demo=true;R.render();check(not R.hud:IsShown(),"nonwarlock legacy setting and demo cannot expose HUD")
R.isLock=true;R.demo=false;R.db.showNonWarlock=true;R.db.showReadiness=true;R.initDB();eq(R.db.showNonWarlock,nil,"old class setting removed");eq(R.db.showReadiness,nil,"old prep setting removed")
R.db.summonPatternVersion=nil;R.db.summonKeywords=R.legacySummonKeywords;R.initDB()
eq(R.db.summonKeywords,R.defaults.summonKeywords,"existing profiles receive compact pattern defaults")
R.db.summonKeywords="777; special summon";R.initDB()
eq(R.db.summonKeywords,"777; special summon","subsequent reload preserves customized patterns")
local oldHUD=R.hud;local oldCreateLine=Methods.CreateLine
Methods.CreateLine=nil;R.hud=nil;R.createHUD()
eq(#R.hud.grip.marks,27,"diagonal texture fallback without native line API")
for _,mark in ipairs(R.hud.grip.marks) do check(not mark:IsShown(),"fallback marks hidden by default") end
Methods.CreateLine=oldCreateLine;R.hud=oldHUD;frames.RaidLockHUD=oldHUD
print("Raid Lock: "..n.." total mock checks passed")
