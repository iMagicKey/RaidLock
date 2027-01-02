local _, R = ...
local M=R.Model
local W, RH, MAX_ROWS = 270, 21, 12
local HEADER_H, PAD_H = 29, 38
local MIN_H, MAX_H = PAD_H+5*RH, PAD_H+25*RH
local function clamp(v,lo,hi) return math.max(lo,math.min(hi,v)) end
local function nativeIcon(key) return R.icon and R.icon(key) or R.icons[key] end
local COL={white={.92,.91,.96},dim={.57,.57,.65},purple={.76,.62,.97},red={1,.40,.42},green={.41,.84,.53},gold={.97,.78,.34},blue={.42,.72,.95}}
local function textColor(fs,c) c=c or COL.white; fs:SetTextColor(c[1],c[2],c[3]) end
local function classColor(c)
  local v=RAID_CLASS_COLORS and RAID_CLASS_COLORS[c]
  return v and {v.r,v.g,v.b} or COL.white
end
local function bg(f,a)
  f:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8", edgeFile="Interface\\Buttons\\WHITE8X8",edgeSize=1})
  f:SetBackdropColor(.045,.037,.065,a or .94);f:SetBackdropBorderColor(.26,.21,.36,.95)
end
local function font(parent,size,layer)
  local fs=parent:CreateFontString(nil,layer or "OVERLAY","GameFontHighlightSmall")
  fs:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF",size or 11,"")
  fs:SetJustifyH("LEFT");fs:SetJustifyV("MIDDLE");textColor(fs)
  return fs
end
local function tooltip(owner,txt,title,anchor)
  if not txt or txt=="" or not GameTooltip then return end
  GameTooltip:SetOwner(owner,anchor or "ANCHOR_RIGHT");GameTooltip:SetText(title or "Raid Lock",.77,.62,.98)
  GameTooltip:AddLine(txt,.93,.92,.97,true);GameTooltip:Show()
end
local function buttonBorder(b,hover)
  if hover then b:SetBackdropBorderColor(.70,.56,.92,1)
  elseif b.selected then b:SetBackdropBorderColor(.41,.84,.53,.9)
  else b:SetBackdropBorderColor(.26,.21,.36,.95) end
end
local function button(parent, label, width, height, cb)
  local b=CreateFrame("Button",nil,parent,"BackdropTemplate");b:SetSize(width,height);bg(b,.65)
  local t=font(b,11);t:SetPoint("TOPLEFT",4,-1);t:SetPoint("BOTTOMRIGHT",-4,1);t:SetJustifyH("CENTER");t:SetText(label)
  b.label=t
  b:SetScript("OnEnter",function(self)
    buttonBorder(self,true)
    local help=self.tipKey and R.L(self.tipKey) or self.tip
    tooltip(self,help)
  end)
  b:SetScript("OnLeave",function(self) buttonBorder(self,false);if GameTooltip then GameTooltip:Hide() end end)
  b:SetScript("OnClick",cb)
  return b
end
local function timer(exp,now)
  if not exp or exp<0 then return "-" end
  if exp==0 or exp<=now then return R.L("ready") end
  local s=math.ceil(exp-now);return string.format("%02d:%02d",math.floor(s/60),s%60)
end
local function prefToggle(k) R.db[k]=not R.db[k]; R.render(); if R.refreshOptions then R.refreshOptions() end end
local function row(parent)
  local b=CreateFrame("Button",nil,parent);b:SetHeight(RH)
  local h=b:CreateTexture(nil,"BACKGROUND");h:SetAllPoints();h:SetColorTexture(1,1,1,.04);h:Hide();b.highlight=h
  b.icon=b:CreateTexture(nil,"ARTWORK");b.icon:SetSize(18,18);b.icon:SetPoint("LEFT",3,0);b.icon:SetTexCoord(.06,.94,.06,.94)
  b.left=font(b,11);b.left:SetPoint("LEFT",25,0);b.left:SetPoint("RIGHT",b,"RIGHT",-101,0);b.left:SetWordWrap(false)
  b.right=font(b,11);b.right:SetPoint("TOPRIGHT",-4,0);b.right:SetPoint("BOTTOMLEFT",b,"BOTTOMRIGHT",-98,0);b.right:SetJustifyH("RIGHT");b.right:SetWordWrap(false)
  b:SetScript("OnEnter",function(self) if self.action then self.highlight:Show() end; tooltip(self,self.tip) end)
  b:SetScript("OnLeave",function(self) self.highlight:Hide(); if GameTooltip then GameTooltip:Hide() end end)
  b:SetScript("OnClick",function(self) if self.action then self.action(self) end end)
  return b
end
local function add(rows,left,right,color,rightColor,ico,tip,action)
  rows[#rows+1]={left=left,right=right,color=color,rightColor=rightColor,ico=ico,tip=tip,action=action}
end
function R.previewModel()
  local now=R.now();local m=M.new()
  local data={{"Felcaster","WARLOCK",1,1,12,"elements",0},{"Shadowweaver","WARLOCK",2,0,9,"recklessness",0},
    {"Ironwall","WARRIOR",0,-1,-1,"none",0},{"Lightpriest","PRIEST",1,-1,-1,"none",now+84},
    {"Frostmage","MAGE",-1,-1,-1,"none",-1},{"Swiftblade","ROGUE",0,-1,-1,"none",now+35}}
  for i,d in ipairs(data) do
    local id="Player-1-"..string.format("%08X",i)
    m.members[id]={id=id,name=d[1],class=d[2],connected=true,subgroup=i<=3 and 1 or 2,role=i==3 and "TANK" or i==4 and "HEALER" or "DAMAGER"}
    if d[3]>=0 then
      M.state(m,id,{t=now,hs=d[3],ss=d[4],shards=d[5],hcd=d[7],scd=d[2]=="WARLOCK" and now+1400 or -1,curse=d[6]},now)
    end
    if i==4 then M.aura(m,id,now+1480,"Player-1-00000001",now,now,true) end
  end
  return m
end
local function coordView(model,now)
  if R.demo then
    local a="Player-1-00000001"; local b="Player-1-00000002"; local c="Player-1-00000005"
    return {summons={{id=c,name="Frostmage",class="MAGE",claimedBy=b,claimName="Shadowweaver",t=now-20,range="far"},{id="Player-1-00000006",name="Swiftblade",class="ROGUE",t=now-10,range="unknown"}},
      hsRequests={{id=c,name="Frostmage",class="MAGE",role="DAMAGER",requestOnly=true,t=now-5}},
      hsClaims={{id=a,name="Felcaster",group=1,groups={1,3},mask=5},{id=b,name="Shadowweaver",group=2,groups={2},mask=2}},
      ssPlans={{id=a,name="Felcaster",target="Player-1-00000004",targetName="Lightpriest",observed=true,status="own",expires=now+1480,cd=now+1400}},
      myHSGroup=0,myHSMask=5,mySSTarget="Player-1-00000004",hsMissingGroups={},
      hsMine={{id="Player-1-00000003",name="Ironwall",class="WARRIOR",role="TANK"},{id=c,name="Frostmage",class="MAGE",role="DAMAGER",requestOnly=true}},
      hsConflict=false,portals={{id=b,name="Shadowweaver",cd=0,cost=5,assigned=true}},utilities={{id=a,name="Felcaster",utility="imp",mark=1}},
      myPortal=false,myUtility="imp",myMark=1,previewMe=a,plans={[a]={reserve=3,mask=5},[b]={reserve=4,mask=2}},hsWork={[a]=2,[b]=1},hsUnallocated=0}
  end
  return R.Coord and R.Coord.view and R.Coord.view(model,now) or nil
end
local function readyView(model,now,coord)
  return R.Ready and R.Ready.view and R.Ready.view(model,now,coord) or nil
end
local function budgetText(b)
  if not b then return "?" end
  local available=b.reported==0 and "-" or tostring(b.available or "-")
  return available.." / "..(b.unknown and "-" or tostring(b.needed or "-"))
end
local function personalColor(status)
  return status=="ready" and COL.green or status=="missing" and COL.red or COL.gold
end
local function issueText(detail) return type(detail)=="string" and detail or tostring(detail or "") end
local function readyReason(ready)
  if ready and ready.reason=="afterWipe" then return "afterWipeStatus" end
  if ready and ready.reason=="manualReady" then return "manualReadyStatus" end
  return "readyCheckStatus"
end
local roleKeys={TANK="roleTank",HEALER="roleHealer",DAMAGER="roleDamage"}
local function roleText(r) return R.L(roleKeys[r and r.role] or "roleUnknown") end
local function ssPlanText(p,now)
  if p.status=="own" then return R.L("taskSSOwn") end
  if p.status=="other" then return R.L("taskSSOther") end
  if p.status=="activeUnknown" then return R.L("taskSSUnknownSource") end
  if p.status=="missing" then return p.cd and p.cd>now and R.L("taskSSCooldown").." "..timer(p.cd,now) or R.L("taskPending") end
  return "?"
end
-- A single, stable accordion. Each section retains its expansion preference.
local function hsSummary(v)
  local known=#v.missing+#v.held
  return (v.count==0 or known==0) and ("- / "..(v.count>0 and v.count or "-")) or string.format("%d / %d",#v.missing,v.count)
end
local function section(rows,key,label,summary,icon,tip,color,width)
  add(rows,R.L(label),summary or "",COL.purple,color or COL.dim,nativeIcon(icon),R.L("hudSectionToggle")..(tip and "\n"..tip or ""),function() prefToggle(key) end)
  local r=rows[#rows];r.header=true;r.section=key;r.expanded=R.db[key];r.rightWidth=width or (summary and summary~="" and 90 or 4)
  return r.expanded
end
local function detail(rows,key,name,value,color,rightColor,ico,tip,width)
  add(rows,name,value,color,rightColor,ico,tip);local r=rows[#rows];r.section=key;r.rightWidth=width or 112
end
local function empty(rows,key) detail(rows,key,"-","",COL.dim,COL.dim,nil,R.L("hudUnavailable")) end
local function summonStatus(q,now)
  local status=q.claimedBy and (q.claimName or "-") or R.L("summonWaiting")
  local range=R.L(q.range=="near" and "summonNear" or q.range=="far" and "summonFar" or "summonUnknown")
  local color=q.claimedBy and COL.green or COL.gold
  local evidence
  if q.evidence=="pending" then evidence=R.L("taskInviteObserved").." "..timer(q.inviteExpires,now)
  elseif q.evidence=="ended" then evidence=R.L("taskInviteEnded")
  elseif q.invited then evidence=R.L("taskInvited") end
  -- Keep the worker's name visible even after an invitation is reported.
  -- The full evidence and locally observed range remain available on hover.
  if not q.claimedBy then
    if q.evidence=="pending" or q.invited then status=R.L("hudInvited")
    elseif q.evidence=="ended" then status=R.L("hudVerifyArrival")
    elseif q.range=="near" then status=range;color=COL.dim end
  end
  if evidence then color=COL.blue end
  local tip=q.name.."\n"..status.."\n"..range
  if evidence then tip=tip.."\n"..evidence end
  if q.claimedBy then tip=tip.."\n"..R.L("summonInProgress")..": "..(q.claimName or "-") end
  return status,color,tip
end
function R.makeRows(model,now,coord)
  local v=M.view(model,now);local d=R.db;local rows={}
  local restricted=not R.demo and R.auraRestricted()
  local combat=not R.demo and R.inCombat()
  if d.showMissing then
    local tip=R.L("hudMissingTip").."\n"..R.L("unknown")..": "..#v.unknown
    if #v.given>0 then tip=tip.."\n"..R.L("given")..": "..#v.given end
    if section(rows,"missingExpanded","hudMissing",hsSummary(v),"hs",tip,#v.missing>0 and COL.red or COL.dim,68) then
      for _,r in ipairs(v.missing) do detail(rows,"missingExpanded",r.name,"",classColor(r.class),COL.dim,nil,R.L("ownBags")) end
      if #v.missing==0 then empty(rows,"missingExpanded") end
    end
  end
  if d.showSS then
    local ss={};for _,r in ipairs(v.ss) do ss[#ss+1]=r end
    table.sort(ss,function(a,b)
      if a.aura.expires~=b.aura.expires then return a.aura.expires>b.aura.expires end
      if a.name~=b.name then return a.name<b.name end;return a.id<b.id
    end)
    local times,hints={},{}
    for _,r in ipairs(ss) do local t=not restricted and not r.stale and timer(r.aura.expires,now) or "-"
      if t~="-" then times[#times+1]=t end;hints[#hints+1]=r.name..": "..t
    end
    local limit=math.max(1,math.min(3,math.floor(((d.hudWidth or W)-170)/43)))
    local selected={};for i=1,math.min(limit,#times) do selected[#selected+1]=times[i] end
    local summary=#selected>0 and table.concat(selected,"  ") or "-"
    if #times>limit then summary=summary.." +"..(#times-limit) end
    if section(rows,"ssExpanded","hudSS",summary,"ss",#hints>0 and table.concat(hints,"\n") or R.L("hudUnavailable"),COL.purple,limit*45+18) then
      for _,r in ipairs(ss) do
        local a=r.aura;local dirty=r.stale or restricted;local caster=a.source and model.members[a.source]
        local tip=R.L(dirty and "hudUnavailable" or a.direct and "visible" or "observed")..(caster and "\n"..R.L("source")..": "..caster.name or "")
        detail(rows,"ssExpanded",r.name,dirty and "-" or timer(a.expires,now),classColor(r.class),dirty and COL.dim or a.expires-now<120 and COL.gold or COL.purple,nil,tip)
      end
      if #ss==0 then empty(rows,"ssExpanded") end
    end
  end
  if d.showSSCD and section(rows,"ssCDExpanded","hudSSCD","","ss",R.L("tip_showSSCD")) then
    for _,r in ipairs(v.locks) do local cd=r.p and r.p.scd;local unknown=not cd or cd<0
      detail(rows,"ssCDExpanded",r.name,unknown and (combat and "-" or R.L("hudUnknownCD")) or timer(cd,now),classColor(r.class),unknown and COL.dim or cd>now and COL.gold or COL.green,nil,R.L("ownBags"))
    end
    if #v.locks==0 then empty(rows,"ssCDExpanded") end
  end
  if d.showStock and section(rows,"stockExpanded","hudShards","","shard",R.L("tip_showStock")) then
    for _,r in ipairs(v.locks) do local n=r.p and r.p.shards
      detail(rows,"stockExpanded",r.name,n and n>=0 and tostring(n) or "-",classColor(r.class),n and n>=0 and COL.white or COL.dim,nil,R.L("tip_stockShards"))
    end
    if #v.locks==0 then empty(rows,"stockExpanded") end
  end
  if d.showCurses and section(rows,"curseExpanded","hudCurses","","curse",R.L("curseHint")) then
    for _,r in ipairs(v.locks) do
      local id=r.p and r.p.curse;local conflict=id and (v.conflicts[id] or 0)>1
      detail(rows,"curseExpanded",r.name,id and R.curseShort(id) or "-",classColor(r.class),conflict and COL.gold or COL.dim,id and id~="none" and R.curseIcon(id) or nil,(id and R.curseName(id) or R.L("hudUnavailable"))..(conflict and "\n"..R.L("conflict") or ""),125)
    end
    if #v.locks==0 then empty(rows,"curseExpanded") end
  end
  if d.showSummons then
    coord=coord or coordView(model,now)
    local queue=coord and coord.summons or {}
    if section(rows,"summonExpanded","hudSummons",coord and tostring(#queue) or "-","summon",R.L("tip_hudSummons"),#queue>0 and COL.gold or COL.dim,58) then
      for _,q in ipairs(queue) do
        local status,color,tip=summonStatus(q,now)
        detail(rows,"summonExpanded",q.name,status,classColor(q.class),color,nil,tip,128)
        local id=q.id;rows[#rows].action=function(owner) R.openSummonMenu(owner,id) end
      end
      if #queue==0 then empty(rows,"summonExpanded") end
    end
  end
  return rows,v
end
function R.position()
  local f=R.hud;if not f then return end
  f:ClearAllPoints()
  f:SetScale(R.db.scale)
  f:SetPoint("TOPLEFT",UIParent,"TOPLEFT",R.db.x/R.db.scale,R.db.y/R.db.scale)
end
function R.savePosition()
  local f=R.hud;if not f then return end
  local ratio=f:GetEffectiveScale()/UIParent:GetEffectiveScale()
  local x,y=f:GetLeft(),f:GetTop()
  if x and y then R.db.x=x*ratio;R.db.y=y*ratio-UIParent:GetTop() end
end
-- The group visibility rule controls hiding; a manual show lasts only for
-- the current group context. Folding never hides the entire frame.
local function visibilityContext()
  local mode,epoch
  if R.visibilityContext then mode,epoch=R.visibilityContext() else mode=R.groupMode() end
  mode=mode or "solo";epoch=epoch or mode
  if R.manualEpoch~=epoch then R.manualHUD=nil;R.manualEpoch=epoch end
  return mode,epoch
end
function R.hudAutomatic()
  if not R.db then return false,"hudRuleHidden" end
  local mode=visibilityContext();local d=R.db
  if not (R.isLock or d.showNonWarlock) then return false,"hudNonWarlock" end
  if (mode=="raid" and d.showRaid) or (mode=="party" and d.showParty) or (mode=="solo" and d.showSolo) then return true,"hudVisible" end
  return false,"hudRuleHidden"
end
function R.hudAllowed()
  local automatic,reason=R.hudAutomatic()
  if reason=="hudNonWarlock" then return false,reason end
  if R.manualHUD==true then return true,"hudManualVisible" end
  return automatic,reason
end
local function hudStatus()
  if R.demo then return "preview" end
  local _,why=R.hudAllowed();return why
end
function R.setHUDCollapsed(collapsed)
  if not R.db then return end
  if R.closeHUDMenu then R.closeHUDMenu() end
  R.db.hudCollapsed=not not collapsed;R.render()
  if R.refreshOptions then R.refreshOptions() end
end
function R.hideHUD() R.setHUDCollapsed(true) end
function R.toggleHUD()
  if not R.db then return end
  local allowed,why=R.hudAllowed()
  if R.demo or allowed then R.setHUDCollapsed(not R.db.hudCollapsed)
  elseif why=="hudNonWarlock" then R.openOptions("visibility")
  else R.manualHUD=true;R.setHUDCollapsed(false) end
end
function R.resetAutomaticHUD()
  visibilityContext();R.manualHUD=nil;R.demo=false;R.render();if R.refreshOptions then R.refreshOptions() end
end
function R.resetHUD()
  if not R.db then return end
  R.db.x=R.defaults.x;R.db.y=R.defaults.y;R.db.hudWidth=R.defaults.hudWidth;R.db.hudRows=R.defaults.hudRows;R.db.hudHeight=0
  R.position();R.render()
  if R.refreshOptions then R.refreshOptions() end
end
-- Use the same native context-menu API as Nemesis, with a small opaque
-- fallback on clients where MenuUtil isn't available. No game actions.
function R.closeHUDMenu()
  if R.hudMenu then R.hudMenu:Hide() end
end
local function openMenu(owner,entries)
  if not owner then return end
  if GameTooltip then GameTooltip:Hide() end
  local f=R.hudMenu
  if f and f:IsShown() and f.owner==owner then f:Hide();return end
  R.closeHUDMenu()
  if MenuUtil and type(MenuUtil.CreateContextMenu)=="function" then
    local ok=pcall(MenuUtil.CreateContextMenu,owner,function(_,root)
      for _,entry in ipairs(entries) do
        local item=root:CreateButton(R.L(entry.key),entry.action or function() end)
        if not entry.action and item and item.SetEnabled then item:SetEnabled(false) end
      end
    end)
    if ok then return end
  end
  if not f then
    f=CreateFrame("Frame",nil,R.hud,"BackdropTemplate");R.hudMenu=f;bg(f,1)
    f:SetFrameStrata("DIALOG");f:SetFrameLevel(20);f:EnableMouse(true);f:SetClampedToScreen(true);f.items={}
  end
  f.owner=owner;f:ClearAllPoints();f:SetPoint("TOPRIGHT",owner,"BOTTOMRIGHT",0,-3);f:SetSize(228,8+#entries*27)
  for i,entry in ipairs(entries) do
    local item=f.items[i] or button(f,"",220,26);f.items[i]=item
    item:ClearAllPoints();item:SetPoint("TOPLEFT",4,-4-(i-1)*27);item.label:SetText(R.L(entry.key));item.label:SetJustifyH("LEFT")
    item:SetEnabled(entry.action~=nil);item:SetScript("OnClick",function() f:Hide();if entry.action then entry.action() end end);item:Show()
  end
  for i=#entries+1,#f.items do f.items[i]:Hide() end
  f:Show()
end
function R.openHUDMenu(owner)
  openMenu(owner or R.hud.gear,{
    {key="settings",action=function() R.openOptions() end},
    {key=R.db.locked and "hudUnpin" or "hudPin",action=function()
      R.db.locked=not R.db.locked;R.render();if R.refreshOptions then R.refreshOptions() end
    end},
  })
end
function R.openSummonMenu(owner,id)
  local mode,epoch=visibilityContext();local entries={}
  if not R.demo and mode~="solo" and R.Coord then
    local coord=coordView(R.model,R.now());local q
    for _,v in ipairs(coord and coord.summons or {}) do if v.id==id then q=v;break end end
    if q then
      local mine=q.claimedBy==R.me;local free=not q.claimedBy
      local function addAction(key,op)
        entries[#entries+1]={key=key,action=function()
          local _,current=visibilityContext()
          if not R.demo and current==epoch and R.Coord[op] then R.Coord[op](id);R.render() end
        end}
      end
      if R.isLock and free and q.range~="near" then addAction("taskClaim","claim") end
      if R.isLock and mine then
        if not q.invited then addAction("taskInvite","invite") end
        addAction("taskRelease","release")
      end
      if R.isLock and (free or mine) then addAction("taskDone","complete") end
      if id==R.me or R.isLock and (free or mine) then addAction("taskCancel","cancel") end
    end
  end
  if #entries==0 then entries[1]={key="hudMenuEmpty"} end
  openMenu(owner,entries)
end
local function stopResize(f,render)
  if not f.resizing then return end
  f.resizing=false;f:StopMovingOrSizing()
  R.db.hudWidth=clamp(math.floor(f:GetWidth()+.5),W,480)
  R.db.hudHeight=clamp(math.floor(f:GetHeight()+.5),MIN_H,MAX_H)
  R.db.hudRows=clamp(math.floor((R.db.hudHeight-PAD_H)/RH+.5),5,25) -- legacy migration only
  R.savePosition();R.position()
  if render then R.render() end
end
function R.createHUD()
  if R.hud then return end
  local f=CreateFrame("Frame","RaidLockHUD",UIParent,"BackdropTemplate");R.hud=f;f.resizing=false;f.moving=false;bg(f)
  f:SetSize(W,48);f:SetFrameStrata("MEDIUM");f:SetFrameLevel(1);f:SetMovable(true);f:SetResizable(true);f:SetClampedToScreen(true);f:EnableMouse(true)
  f:SetScript("OnHide",function(self)
    stopResize(self,false)
    if self.moving then self.moving=false;self:StopMovingOrSizing();R.savePosition();R.position() end
    R.closeHUDMenu()
  end)
  if type(f.SetResizeBounds)=="function" then f:SetResizeBounds(W,MIN_H,480,MAX_H) end
  local header=CreateFrame("Button",nil,f);header:SetPoint("TOPLEFT",5,-3);header:SetPoint("TOPRIGHT",-51,-3);header:SetHeight(22);f.header=header
  header:RegisterForDrag("LeftButton");header:RegisterForClicks("LeftButtonUp","RightButtonUp")
  header:SetScript("OnDragStart",function() if not R.db.locked then R.closeHUDMenu();f.moving=true;f:StartMoving() end end)
  header:SetScript("OnDragStop",function() if f.moving then f.moving=false;f:StopMovingOrSizing();R.savePosition();R.position() end end)
  header:SetScript("OnClick",function(_,b) if b=="RightButton" then R.openHUDMenu(f.gear) end end)
  local title=font(header,13);title:SetPoint("LEFT",2,0);title:SetText("Raid Lock");textColor(title,COL.purple)
  f.sync=font(header,11);f.sync:SetPoint("RIGHT",-3,0);f.sync:SetJustifyH("RIGHT")
  f.summaryIcon=header:CreateTexture(nil,"ARTWORK");f.summaryIcon:SetSize(14,14);f.summaryIcon:SetPoint("RIGHT",f.sync,"LEFT",-4,0);f.summaryIcon:SetTexture(nativeIcon("hs"));f.summaryIcon:SetTexCoord(.06,.94,.06,.94);f.summaryIcon:Hide()
  header:SetScript("OnEnter",function(self) tooltip(self,R.L("peer").."\n"..(R.chatLocked() and R.L("paused") or R.L("syncOn")).."\n"..R.L("tip_hudHeader")) end)
  header:SetScript("OnLeave",function() if GameTooltip then GameTooltip:Hide() end end)
  f.gear=button(f,"...",23,20,function() R.openHUDMenu(f.gear) end);f.gear:SetPoint("TOPRIGHT",-26,-4);f.gear.tipKey="hudMenu"
  f.collapseBtn=button(f,"-",20,20,function() R.setHUDCollapsed(not R.db.hudCollapsed) end);f.collapseBtn:SetPoint("TOPRIGHT",-4,-4)
  local line=f:CreateTexture(nil,"ARTWORK");line:SetColorTexture(.3,.25,.4,.7);line:SetPoint("TOPLEFT",5,-27);line:SetPoint("TOPRIGHT",-5,-27);line:SetHeight(1);f.line=line
  local scroll=CreateFrame("ScrollFrame",nil,f);f.scroll=scroll;scroll:SetPoint("TOPLEFT",5,-30);scroll:SetPoint("BOTTOMRIGHT",-5,8)
  local child=CreateFrame("Frame",nil,scroll);child:SetSize(W-10,1);scroll:SetScrollChild(child);f.child=child;f.rows={}
  scroll:EnableMouseWheel(true);scroll:SetScript("OnMouseWheel",function(self,d)
    local max=math.max(0,child:GetHeight()-self:GetHeight());self:SetVerticalScroll(math.max(0,math.min(max,self:GetVerticalScroll()-d*RH*2)))
  end)
  f.grip=CreateFrame("Button",nil,f);f.grip:SetSize(16,16);f.grip:SetPoint("BOTTOMRIGHT",-1,1);f.grip:SetFrameLevel((R.safe(f.GetFrameLevel,f) or 1)+5);f.grip:EnableMouse(true)
  for i=1,3 do local t=f.grip:CreateTexture(nil,"OVERLAY");t:SetSize(2,2+i*3);t:SetPoint("BOTTOMRIGHT",-2-(i-1)*3,2);t:SetColorTexture(.76,.62,.97,.8) end
  f.grip:SetScript("OnEnter",function(self) tooltip(self,R.L("hudResize")) end);f.grip:SetScript("OnLeave",function() if GameTooltip then GameTooltip:Hide() end end)
  f.grip:SetScript("OnMouseDown",function(_,mouse) if mouse=="LeftButton" and not R.db.hudCollapsed and not f.resizing then
    R.closeHUDMenu();f.resizing=true;f:StartSizing("BOTTOMRIGHT")
  end end)
  f.grip:SetScript("OnMouseUp",function() stopResize(f,true) end)
  f:SetScript("OnSizeChanged",function(self,width) if self.resizing then self.child:SetWidth(math.max(1,width-10)) end end)
  R.position();f:Hide()
end
function R.render()
  if not R.hud or not R.db then return end
  local f=R.hud;local d=R.db;local allowed=R.hudAllowed()
  if not R.demo and not allowed and not (R.tasks and R.tasks:IsShown()) then f:Hide();if R.refreshHUDStatus then R.refreshHUDStatus() end;return end
  local model=R.demo and R.previewModel() or R.model;local now=R.now()
  local coord
  if R.tasks and R.tasks:IsShown() then coord=coordView(model,now);R.refreshTasks(model,now,coord,readyView(model,now,coord)) end
  if not R.demo and not allowed then f:Hide();if R.refreshHUDStatus then R.refreshHUDStatus() end;return end
  if f.resizing then return end
  local view,v=R.makeRows(model,now,coord)
  f:SetWidth(d.hudWidth or W);f.child:SetWidth((d.hudWidth or W)-10)
  f.collapseBtn.label:SetText(d.hudCollapsed and "+" or "-");f.collapseBtn.tipKey=d.hudCollapsed and "hudExpand" or "hudCollapse"
  if d.hudCollapsed then
    f.summaryIcon:Hide();f.sync:SetText("")
    if d.showMissing then
      f.summaryIcon:SetTexture(nativeIcon("hs"));f.sync:SetText(hsSummary(v));textColor(f.sync,#v.missing>0 and COL.red or COL.dim);f.summaryIcon:Show()
    elseif d.showSummons then
      for _,r in ipairs(view) do if r.header and r.section=="summonExpanded" then f.summaryIcon:SetTexture(nativeIcon("summon"));f.sync:SetText(r.right);textColor(f.sync,r.rightColor);f.summaryIcon:Show();break end end
    end
    f.line:Hide();f.scroll:Hide();f.grip:Hide();f:SetHeight(HEADER_H);f:Show()
    if R.refreshHUDStatus then R.refreshHUDStatus() end;return
  end
  f.summaryIcon:Hide();f.sync:SetText(R.demo and R.L("preview") or "");textColor(f.sync,COL.green)
  f.line:Show();f.scroll:Show();f.grip:Show()
  for i,r in ipairs(view) do
    local b=f.rows[i] or row(f.child);f.rows[i]=b
    b:ClearAllPoints();b:SetPoint("TOPLEFT",0,-(i-1)*RH);b:SetPoint("TOPRIGHT",0,-(i-1)*RH)
    local rw=r.rightWidth or 112
    b.left:ClearAllPoints();b.left:SetPoint("LEFT",r.header and 25 or 32,0);b.left:SetPoint("RIGHT",b,"RIGHT",-(rw+5),0)
    b.right:ClearAllPoints();b.right:SetPoint("TOPRIGHT",-4,0);b.right:SetPoint("BOTTOMLEFT",b,"BOTTOMRIGHT",-rw,0)
    b.left:SetText(r.left or "");b.right:SetText(r.right or "");textColor(b.left,r.color);textColor(b.right,r.rightColor)
    if r.ico then b.icon:SetTexture(r.ico);b.icon:Show() else b.icon:Hide() end
    b.tip,b.action=r.tip,r.action;b:Show()
  end
  for i=#view+1,#f.rows do f.rows[i]:Hide() end
  local maxRows=d.hudRows or MAX_ROWS
  local height=d.hudHeight and d.hudHeight>0 and d.hudHeight or PAD_H+math.max(1,math.min(maxRows,#view))*RH
  f.child:SetHeight(math.max(1,#view*RH));f:SetHeight(height)
  f.scroll:SetVerticalScroll(math.max(0,math.min(f.scroll:GetVerticalScroll(),math.max(0,#view*RH-(height-PAD_H)))))
  f:Show();if R.refreshHUDStatus then R.refreshHUDStatus() end
end
-- Each page has a focused set of controls; no long undifferentiated list.
local sections={
  {id="main",key="sectionMain",checks={"showMissing","showSS","showSSCD","showStock","showCurses","showSummons"}},
  {id="curses",key="sectionCurses",iconKey="curse",checks={"noCurseDuty"}},
  {id="coord",key="sectionCoord",iconKey="summon",checks={"parseSummonChat"}},
  {id="ready",key="sectionReady",iconKey="ready",checks={"showReadiness","afterWipe","showBudget","showPet","expectSacrifice","showSessionStats"}},
  {id="visibility",key="sectionVisibility",checks={"showSolo","showParty","showRaid","showNonWarlock"}},
  {id="display",key="sectionDisplay",checks={}},
  {id="sync",key="sectionSync",checks={"share"}},
}
R.optionSections=sections
local function addIcon(b,icon,size)
  local t=b:CreateTexture(nil,"ARTWORK");t:SetSize(size,size);t:SetPoint("LEFT",7,0);t:SetTexCoord(.06,.94,.06,.94);b.icon=t
  if icon then t:SetTexture(icon);t:Show() else t:Hide() end
  b.label:ClearAllPoints();b.label:SetPoint("TOPLEFT",size+14,-1);b.label:SetPoint("BOTTOMRIGHT",-6,1);b.label:SetJustifyH("LEFT")
end
local function toggleSetting(k)
  R.db[k]=not R.db[k]
  if k=="noCurseDuty" then
    if R.db[k] then R.db.curse="none" end
    R.sample(true);if R.Coord then R.Coord.resync(true) end
  end
  if k=="share" then
    R.queue={}
    if R.db.share then R.resync();if R.Coord and R.Coord.resync then R.Coord.resync(true) end
    else
      for id in pairs(R.model.peers) do if id~=R.me then R.model.peers[id]=nil end end
      R.model.trades={}; for id,a in pairs(R.model.auras) do if not a.direct then R.model.auras[id]=nil end end
      if R.Coord and R.Coord.clearRemote then R.Coord.clearRemote() end
    end
  end
  R.render();R.refreshOptions()
end
function R.selectCurse(id)
  if R.demo or not R.isLock or not R.curseByID[id] or R.curseLearned and R.curseLearned(id)==false then return end
  if id~="none" then R.db.noCurseDuty=false end
  R.db.curse=id;R.sample(true);if R.Coord then R.Coord.resync(true) end;R.render();R.refreshOptions()
end
function R.refreshHUDStatus()
  local f=R.options;if not f or not f.hudStatus or not f.toggle then return end
  local status=hudStatus();local shown=status=="hudVisible" or status=="hudManualVisible" or status=="preview"
  f.hudStatus:SetText(R.L(status));textColor(f.hudStatus,shown and COL.green or COL.gold)
  f.toggle.label:SetText(R.L(shown and (R.db.hudCollapsed and "hudExpand" or "hudCollapse") or "showHUD"))
  if f.syncStatus then
    f.syncStatus:SetText(R.L(not R.db.share and "syncOff" or R.chatLocked() and "paused" or "syncOn"))
    textColor(f.syncStatus,(R.db.share and not R.chatLocked()) and COL.green or COL.gold)
  end
end
function R.selectOptionSection(id)
  local f=R.options;if not f or not f.pages[id] then return end
  f.selected=id
  for _,section in ipairs(sections) do
    local page,b=f.pages[section.id],f.tabs[section.id]
    local selected=section.id==id
    b.selected=selected;buttonBorder(b,false);textColor(b.label,selected and COL.green or COL.white)
    if selected then page:Show() else page:Hide() end
  end
end
function R.createOptions()
  if R.options then return end
  local f=CreateFrame("Frame","RaidLockOptions",UIParent,"BackdropTemplate");R.options=f
  bg(f,1);f:SetSize(660,500);f:SetPoint("CENTER");f:SetFrameStrata("DIALOG");f:SetMovable(true);f:SetClampedToScreen(true);f:EnableMouse(true)
  local drag=CreateFrame("Frame",nil,f);drag:SetPoint("TOPLEFT",7,-4);drag:SetPoint("TOPRIGHT",-40,-4);drag:SetHeight(29)
  drag:EnableMouse(true);drag:RegisterForDrag("LeftButton");drag:SetScript("OnDragStart",function() f:StartMoving() end);drag:SetScript("OnDragStop",function() f:StopMovingOrSizing() end)
  f.title=font(drag,16);f.title:SetPoint("LEFT",5,0);textColor(f.title,COL.purple)
  f.close=button(f,"X",25,25,function() f:Hide() end);f.close:SetPoint("TOPRIGHT",-7,-7);f.close.tipKey="tip_close"
  f.note=font(f,11);f.note:SetPoint("TOPLEFT",14,-38);f.note:SetPoint("TOPRIGHT",-14,-38);textColor(f.note,COL.dim)
  f.checks={};f.pages={};f.tabs={};f.curseButtons={};f.selected="main"
  for i,s in ipairs(sections) do
    local id=s.id
    local tab=button(f,"",162,32,function() R.selectOptionSection(id) end);tab:SetPoint("TOPLEFT",14,-64-(i-1)*34)
    if s.iconKey then addIcon(tab,nativeIcon(s.iconKey),20) else tab.label:SetJustifyH("LEFT");tab.label:SetPoint("TOPLEFT",10,-1) end
    f.tabs[id]=tab
    local p=CreateFrame("Frame",nil,f,"BackdropTemplate");bg(p,.38);p:SetSize(460,380);p:SetPoint("TOPLEFT",186,-64);f.pages[id]=p
    p.title=font(p,15);p.title:SetPoint("TOPLEFT",12,-12);textColor(p.title,COL.purple)
    for index,key in ipairs(s.checks) do
      local k=key
      local b=button(p,"",436,27,function() toggleSetting(k) end);b:SetPoint("TOPLEFT",12,-42-(index-1)*30)
      b.label:SetJustifyH("LEFT");b.label:SetPoint("TOPLEFT",8,-1);b.tipKey="tip_"..k;f.checks[k]=b
    end
    p:Hide()
  end
  local p=f.pages.display
  f.lang=button(p,"",436,27,function()
    local l=R.db.language;R.db.language=l=="auto" and "en" or l=="en" and "ru" or "auto";R.refreshOptions();R.render()
  end);f.lang:SetPoint("TOPLEFT",12,-42);f.lang.tipKey="tip_language";f.lang.label:SetJustifyH("LEFT");f.lang.label:SetPoint("TOPLEFT",8,-1)
  f.scaleLabel=font(p,12);f.scaleLabel:SetPoint("TOPLEFT",16,-79)
  f.scaleMinus=button(p,"-",30,27,function() R.db.scale=math.max(.65,R.db.scale-.1);R.position();R.render();R.refreshOptions() end);f.scaleMinus:SetPoint("TOPRIGHT",-48,-73);f.scaleMinus.tipKey="tip_scale"
  f.scalePlus=button(p,"+",30,27,function() R.db.scale=math.min(1.6,R.db.scale+.1);R.position();R.render();R.refreshOptions() end);f.scalePlus:SetPoint("TOPRIGHT",-12,-73);f.scalePlus.tipKey="tip_scale"
  f.reset=button(p,"",214,27,R.resetHUD);f.reset:SetPoint("TOPLEFT",12,-105);f.reset.tipKey="tip_reset"
  f.minimapReset=button(p,"",214,27,function() R.db.minimapAngle=R.defaults.minimapAngle;R.positionMinimap() end);f.minimapReset:SetPoint("TOPLEFT",234,-105);f.minimapReset.tipKey="tip_minimapReset"
  p=f.pages.visibility
  f.autoVisibility=button(p,"",436,27,R.resetAutomaticHUD);f.autoVisibility:SetPoint("TOPLEFT",12,-174);f.autoVisibility.tipKey="tip_useAutoVisibility"

  p=f.pages.curses
  f.curseLabel=font(p,12);f.curseLabel:SetPoint("TOPLEFT",12,-82);f.curseLabel:SetPoint("TOPRIGHT",-12,-82);f.curseLabel:SetWordWrap(false);textColor(f.curseLabel,COL.purple)
  local i=0
  for _,entry in ipairs(R.curses) do
    if entry.id=="none" or entry.exclusive then
      local id=entry.id;local b=button(p,"",214,35,function() R.selectCurse(id) end)
      b:SetPoint("TOPLEFT",12+(i%2)*222,-102-math.floor(i/2)*39)
      addIcon(b,id~="none" and R.curseIcon(id) or nil,22);b.label:SetWordWrap(true)
      if id=="none" then b.label:ClearAllPoints();b.label:SetPoint("TOPLEFT",8,-1);b.label:SetPoint("BOTTOMRIGHT",-6,1) end
      f.curseButtons[id]=b;i=i+1
    end
  end
  f.requireTitle=font(p,11);f.requireTitle:SetPoint("TOPLEFT",12,-224);textColor(f.requireTitle,COL.purple)
  f.requireButtons={};local j=0
  for _,c in ipairs(R.curses) do if c.exclusive then
    local id,key=c.id,R.requiredCurseKeys[c.id]
    local b=button(p,"",140,26,function() toggleSetting(key) end);b:SetPoint("TOPLEFT",12+(j%3)*148,-243-math.floor(j/3)*31)
    addIcon(b,R.curseIcon(id),16);b.tipKey="tip_requiredCurses";f.requireButtons[id]=b;j=j+1
  end end
  p=f.pages.coord
  f.summonPhraseLabel=font(p,12);f.summonPhraseLabel:SetPoint("TOPLEFT",12,-82);textColor(f.summonPhraseLabel,COL.purple)
  local edit=CreateFrame("EditBox",nil,p,"BackdropTemplate");f.summonEdit=edit
  bg(edit,1);edit:SetSize(436,100);edit:SetPoint("TOPLEFT",12,-102);edit:SetMultiLine(true);edit:SetAutoFocus(false);edit:SetMaxLetters(512);edit:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF",11,"");edit:SetTextInsets(7,7,5,5);edit:SetText(R.db.summonKeywords)
  edit:SetScript("OnEscapePressed",function(self) self:ClearFocus() end)
  edit:SetScript("OnEnter",function(self) tooltip(self,R.L("tip_summonKeywords")) end)
  edit:SetScript("OnLeave",function() if GameTooltip then GameTooltip:Hide() end end)
  local function applyPhrases(reset)
    local value=reset and R.defaults.summonKeywords or R.safe(edit.GetText,edit)
    if type(value)~="string" or #value>512 or not value:find("[^%s;]") then value=R.defaults.summonKeywords end
    R.db.summonKeywords=value;edit:SetText(value);edit:ClearFocus()
  end
  f.summonApply=button(p,"",214,27,function() applyPhrases(false) end);f.summonApply:SetPoint("TOPLEFT",12,-206);f.summonApply.tipKey="tip_summonKeywords"
  f.summonDefaults=button(p,"",214,27,function() applyPhrases(true) end);f.summonDefaults:SetPoint("TOPLEFT",234,-206);f.summonDefaults.tipKey="tip_summonKeywords"
  p=f.pages.ready
  local function valueCycle(key,values,delta)
    local i=1;for j,v in ipairs(values) do if R.db[key]==v then i=j;break end end
    R.db[key]=values[(i-1+delta)%#values+1];R.render();R.refreshOptions()
  end
  local function spinner(key,y,change,icon)
    local holder=CreateFrame("Frame",nil,p);holder:SetSize(436,29);holder:SetPoint("TOPLEFT",12,y)
    local prev=button(holder,"<",30,27,function() change(-1) end);prev:SetPoint("LEFT",0,0);prev.tipKey="tip_"..key
    local next=button(holder,">",30,27,function() change(1) end);next:SetPoint("RIGHT",0,0);next.tipKey="tip_"..key
    local label=button(holder,"",368,27,function() change(1) end);label:SetPoint("CENTER",0,0);label.tipKey="tip_"..key
    if icon then addIcon(label,icon,18) end
    return label
  end
  f.reserve=spinner("shardReserve",-256,function(delta) R.db.shardReserve=math.max(0,math.min(40,(tonumber(R.db.shardReserve) or 0)+delta));if R.Coord then R.Coord.resync(true) end;R.render();R.refreshOptions() end,nativeIcon("shard"))
  f.pet=spinner("expectPet",-289,function(delta) valueCycle("expectPet",{"any","none","imp","voidwalker","sayaad","felhunter","felguard"},delta) end,nativeIcon("pet"))
  f.imbue=spinner("expectImbue",-322,function(delta) valueCycle("expectImbue",{"none","firestone","spellstone"},delta) end,nativeIcon("firestone"))
  p=f.pages.sync
  f.syncBtn=button(p,"",436,28,function() R.resync();if R.Coord and R.Coord.resync then R.Coord.resync(true) end;R.render() end);f.syncBtn:SetPoint("TOPLEFT",12,-77);f.syncBtn.tipKey="tip_sync"
  f.syncStatus=font(p,12);f.syncStatus:SetPoint("TOPLEFT",16,-119);f.syncStatus:SetPoint("TOPRIGHT",-12,-119);f.syncStatus:SetWordWrap(true)

  f.audit=button(f,"",162,27,function() f:Hide();R.openIconAudit() end);f.audit:SetPoint("TOPLEFT",14,-383);f.audit.tipKey="tip_iconAudit"
  f.toggle=button(f,"",162,27,R.toggleHUD);f.toggle:SetPoint("TOPLEFT",14,-453);f.toggle.tipKey="tip_toggleHUD"
  f.preview=button(f,"",130,27,function() R.demo=not R.demo;R.demoReady=false;R.render();R.refreshOptions() end);f.preview:SetPoint("TOPLEFT",186,-453);f.preview.tipKey="tip_demo"
  f.hudStatus=font(f,11);f.hudStatus:SetPoint("TOPLEFT",326,-457);f.hudStatus:SetPoint("TOPRIGHT",-14,-457);f.hudStatus:SetWordWrap(true)
  f.beta=font(f,10);f.beta:SetPoint("BOTTOMRIGHT",-14,6);textColor(f.beta,COL.dim)
  -- Settings closure does not alter HUD visibility, folding, or preview mode.
  if UISpecialFrames then tinsert(UISpecialFrames,"RaidLockOptions") end
  f:Hide();R.selectOptionSection(f.selected)
end
-- Legacy helper kept for slash/third-party usage; settings selection is direct.
function R.cycleCurse(delta)
  local index=1
  for i,c in ipairs(R.curses) do if c.id==R.db.curse then index=i;break end end
  index=(index-1+delta)%#R.curses+1
  R.selectCurse(R.curses[index].id)
end
function R.refreshOptions()
  local f=R.options;if not f then return end
  f.title:SetText("Raid Lock - "..R.L("settings"));f.note:SetText(R.L("hintTitle"))
  for _,section in ipairs(sections) do
    f.pages[section.id].title:SetText(R.L(section.key));local tab=f.tabs[section.id];tab.label:SetText(R.L(section.key))
    if section.iconKey and tab.icon then tab.icon:SetTexture(nativeIcon(section.iconKey));tab.icon:Show() end
  end
  for k,b in pairs(f.checks) do
    b.label:SetText((R.db[k] and "[x]  " or "[ ]  ")..R.L(k));textColor(b.label,R.db[k] and COL.green or COL.white)
  end
  f.lang.label:SetText(R.L("language")..": "..(R.db.language=="auto" and R.L("auto") or R.db.language=="ru" and "Русский" or "English"))
  f.scaleLabel:SetText(R.L("scale")..": "..string.format("%.2f",R.db.scale))
  f.curseLabel:SetText(R.L("assign")..": "..(R.isLock and R.curseName(R.db.curse) or R.L("notLock")))
  for id,b in pairs(f.curseButtons) do
    local label=R.curseName(id)
    b.selected=R.isLock and R.db.curse==id and not R.db.noCurseDuty;buttonBorder(b,false)
    b.label:SetText(label);textColor(b.label,(not R.isLock or R.demo) and COL.dim or b.selected and COL.green or COL.white)
    local learned=not R.curseLearned or R.curseLearned(id)~=false
    b:SetEnabled(not R.demo and R.isLock and learned)
    b.tip=label.."\n"..R.L(not learned and "portalUnlearned" or R.demo and "taskPreview" or R.isLock and "tip_curseSelect" or "notLock")
    if not learned then textColor(b.label,COL.dim) end
    if b.icon and id~="none" then local icon=R.curseIcon(id);if icon then b.icon:SetTexture(icon);b.icon:Show() else b.icon:Hide() end end
  end
  f.requireTitle:SetText(R.L("requiredCurses"))
  for id,b in pairs(f.requireButtons) do
    b.selected=R.db[R.requiredCurseKeys[id]];buttonBorder(b,false);b.label:SetText(R.curseShort(id));textColor(b.label,b.selected and COL.green or COL.dim)
    b.icon:SetTexture(R.curseIcon(id))
  end
  f.preview.label:SetText(R.L("demo")..(R.demo and " [x]" or ""));f.reset.label:SetText(R.L("reset"));f.minimapReset.label:SetText(R.L("minimapReset"));f.syncBtn.label:SetText(R.L("sync"))
  f.summonPhraseLabel:SetText(R.L("summonKeywords"));f.summonApply.label:SetText(R.L("summonApply"));f.summonDefaults.label:SetText(R.L("summonDefaults"))
  f.audit.label:SetText(R.L("iconAudit"));f.autoVisibility.label:SetText(R.L("useAutoVisibility"))
  f.reserve.label:SetText(R.L("shardReserve")..": "..tostring(R.db.shardReserve or 0))
  f.pet.label:SetText(R.L("expectPet")..": "..R.L("pet_"..(R.db.expectPet or "any")))
  f.imbue.label:SetText(R.L("expectImbue")..": "..R.L("imbue_"..(R.db.expectImbue or "none")))
  f.beta:SetText(R.version.." - "..R.L("beta"))
  R.refreshHUDStatus()
end
function R.openOptions(section)
  R.closeHUDMenu();R.createOptions();local f=R.options
  if R.tasks then R.tasks:Hide() end;if R.iconAudit then R.iconAudit:Hide() end
  if section then R.selectOptionSection(section) end
  if not f:IsShown() then f.summonEdit:SetText(R.db.summonKeywords) end
  R.refreshOptions();f:Show()
end
function R.toggleOptions()
  R.createOptions();local f=R.options
  if f:IsShown() then f:Hide() else R.openOptions() end
end

-- Planning cockpit. Each tab has a different small job, but shares the same
-- selected character. All mutations are explicit clicks on the live roster.
local taskTabs={{id="assignments",key="hudSS",icon="ss"},{id="summons",key="summonQueue",icon="summon"},{id="ready",key="sectionReady",icon="ready"}}
local function taskModel() return R.demo and R.previewModel() or R.model end
local function targets(model)
  local t={};for id,m in pairs(model and model.members or {}) do if m.connected~=false then t[#t+1]={id=id,name=m.name or id,class=m.class,subgroup=m.subgroup,role=m.role} end end
  table.sort(t,function(a,b) if a.name==b.name then return a.id<b.id end return a.name<b.name end)
  return t
end
local function taskAction(action,value,forWarlock)
  local f=R.tasks;if not f or R.demo then return end
  local mode=visibilityContext()
  if mode=="solo" or forWarlock and not R.isLock or not R.Coord or type(R.Coord[action])~="function" then f.notice="taskUnavailable";R.refreshTasks();return end
  local ok=R.Coord[action](value);if ok then f.notice=nil else f.notice="taskUnavailable" end;R.render()
end
local function chooseTarget(delta)
  local f=R.tasks;if not f then return end
  local list=f.targets or {};if #list==0 then return end
  local i=1;for j,m in ipairs(list) do if m.id==f.target then i=j;break end end
  f.target=list[(i-1+delta)%#list+1].id;f.notice=nil;R.refreshTasks()
end
local function createTargetControl(parent,y)
  local left=button(parent,"<",32,28,function() chooseTarget(-1) end);left:SetPoint("TOPLEFT",8,y);left.tipKey="tip_taskTarget"
  local next=button(parent,">",32,28,function() chooseTarget(1) end);next:SetPoint("TOPRIGHT",-8,y);next.tipKey="tip_taskTarget"
  local label=button(parent,"",426,28,function() R.tasks.rosterOpen=true;R.refreshTasks() end);label:SetPoint("TOPLEFT",44,y);label.tipKey="tip_taskTarget"
  label.label:SetWordWrap(false);return label
end
local function taskScroll(p,y)
  local scroll=CreateFrame("ScrollFrame",nil,p);scroll:SetPoint("TOPLEFT",8,y);scroll:SetPoint("BOTTOMRIGHT",-8,8)
  local child=CreateFrame("Frame",nil,scroll);child:SetSize(498,1);scroll:SetScrollChild(child)
  p.scroll=scroll;p.child=child;p.rows={}
  scroll:EnableMouseWheel(true);scroll:SetScript("OnMouseWheel",function(self,d)
    local max=math.max(0,child:GetHeight()-self:GetHeight());self:SetVerticalScroll(math.max(0,math.min(max,self:GetVerticalScroll()-d*RH*2)))
  end)
end
local function fillTasks(p,rows)
  for i,r in ipairs(rows) do
    local b=p.rows[i]
    if not b then
      b=row(p.child);p.rows[i]=b
      b.left:ClearAllPoints();b.left:SetPoint("LEFT",25,0);b.left:SetPoint("RIGHT",b,"RIGHT",-205,0)
      b.right:ClearAllPoints();b.right:SetPoint("TOPRIGHT",-4,0);b.right:SetPoint("BOTTOMLEFT",b,"BOTTOMRIGHT",-201,0)
    end
    b:ClearAllPoints();b:SetPoint("TOPLEFT",0,-(i-1)*RH);b:SetPoint("TOPRIGHT",0,-(i-1)*RH)
    b.left:SetText(r.left or "");b.right:SetText(r.right or "");textColor(b.left,r.color);textColor(b.right,r.rightColor)
    if r.ico then b.icon:SetTexture(r.ico);b.icon:Show() else b.icon:Hide() end
    b.tip,b.action=r.tip,r.action;b:Show()
  end
  for i=#rows+1,#p.rows do p.rows[i]:Hide() end
  p.child:SetHeight(math.max(1,#rows*RH));p.scroll:SetVerticalScroll(math.min(p.scroll:GetVerticalScroll(),math.max(0,#rows*RH-p.scroll:GetHeight())))
end
local function taskButton(parent,key,w,x,y,fn)
  local b=button(parent,"",w,28,fn);b:SetPoint("TOPLEFT",x,y);b.tipKey="tip_"..key;b.labelKey=key;return b
end
function R.selectTaskPage(id)
  local f=R.tasks;if not f or not f.pages[id] then return end
  f.selected=id;f.notice=nil;f.rosterOpen=false
  for _,tab in ipairs(taskTabs) do
    local selected=tab.id==id;local b=f.tabs[tab.id];b.selected=selected;buttonBorder(b,false);textColor(b.label,selected and COL.green or COL.white)
    if selected then f.pages[tab.id]:Show() else f.pages[tab.id]:Hide() end
  end
  R.refreshTasks()
end
function R.createTasks()
  if R.tasks then return end
  local f=CreateFrame("Frame","RaidLockTasks",UIParent,"BackdropTemplate");R.tasks=f
  bg(f,1);f:SetSize(540,444);f:SetPoint("CENTER");f:SetFrameStrata("DIALOG");f:SetMovable(true);f:SetClampedToScreen(true);f:EnableMouse(true)
  local drag=CreateFrame("Frame",nil,f);drag:SetPoint("TOPLEFT",8,-4);drag:SetPoint("TOPRIGHT",-40,-4);drag:SetHeight(29);drag:EnableMouse(true);drag:RegisterForDrag("LeftButton")
  drag:SetScript("OnDragStart",function() f:StartMoving() end);drag:SetScript("OnDragStop",function() f:StopMovingOrSizing() end)
  f.title=font(drag,16);f.title:SetPoint("LEFT",4,0);textColor(f.title,COL.purple)
  f.close=button(f,"X",25,25,function() f:Hide() end);f.close:SetPoint("TOPRIGHT",-7,-7);f.close.tipKey="tip_close"
  f.tabs={};f.pages={};f.selected="summons";f.targets={};f.buttons={}
  for i,tab in ipairs(taskTabs) do
    local id=tab.id;local tabWidth=math.floor((520-(#taskTabs-1)*6)/#taskTabs);local b=button(f,"",tabWidth,32,function() R.selectTaskPage(id) end);b:SetPoint("TOPLEFT",10+(i-1)*(tabWidth+6),-40);addIcon(b,nativeIcon(tab.icon),18);b.label:SetWordWrap(true);b.tipKey="tip_taskTabs";f.tabs[id]=b
    local p=CreateFrame("Frame",nil,f,"BackdropTemplate");bg(p,.34);p:SetPoint("TOPLEFT",10,-80);p:SetSize(520,329);p:Hide();f.pages[id]=p
  end
  local p=f.pages.summons;p.targetControl=createTargetControl(p,-8)
  for i,key in ipairs({"taskRequest","taskClaim","taskInvite","taskRelease","taskDone","taskCancel"}) do
    local op=({taskRequest="request",taskClaim="claim",taskInvite="invite",taskRelease="release",taskDone="complete",taskCancel="cancel"})[key]
    local b=taskButton(p,key,80,8+(i-1)*85,-43,function() taskAction(op,f.target,op~="request" and op~="cancel") end);b.label:SetWordWrap(true);f.buttons[key]=b
  end
  taskScroll(p,-80)
  p=f.pages.assignments;p.targetControl=createTargetControl(p,-8)
  f.buttons.taskSSPlan=taskButton(p,"taskSSPlan",248,8,-43,function() taskAction("setSSTarget",f.target,true) end)
  f.buttons.taskClearSS=taskButton(p,"taskClearSS",248,264,-43,function() taskAction("setSSTarget",nil,true) end)
  taskScroll(p,-80)
  p=f.pages.ready
  f.scanReady=taskButton(p,"taskScanReady",504,8,-8,function() if not R.demo and R.isLock and R.db.showReadiness and R.Ready and R.Ready.startCheck then R.Ready.startCheck(30,true);R.render() end end);taskScroll(p,-44)
  f.roster=CreateFrame("Frame",nil,f,"BackdropTemplate");bg(f.roster,1);f.roster:SetFrameLevel((R.safe(f.GetFrameLevel,f) or 1)+10);f.roster:SetPoint("TOPLEFT",10,-80);f.roster:SetSize(520,329)
  f.roster.back=taskButton(f.roster,"taskRosterClose",504,8,-8,function() f.rosterOpen=false;R.refreshTasks() end);f.roster.back.tipKey="tip_taskRosterAll";taskScroll(f.roster,-44);f.roster:Hide()
  f.noticeText=font(f,11);f.noticeText:SetPoint("TOPLEFT",12,-418);f.noticeText:SetPoint("TOPRIGHT",-12,-418);f.noticeText:SetWordWrap(false);textColor(f.noticeText,COL.gold)
  if UISpecialFrames then tinsert(UISpecialFrames,"RaidLockTasks") end
  f:Hide()
end
function R.refreshTasks(model,now,coord,ready)
  local f=R.tasks;if not f then return end
  model=model or taskModel();now=now or R.now();coord=coord or coordView(model,now);ready=ready or readyView(model,now,coord)
  f.title:SetText("Raid Lock - "..R.L("tasks"));for _,tab in ipairs(taskTabs) do local b=f.tabs[tab.id];b.label:SetText(R.L(tab.key));b.icon:SetTexture(nativeIcon(tab.icon)) end
  f.targets=targets(model);local selected,index
  for i,m in ipairs(f.targets) do if m.id==f.target then selected,index=m,i;break end end
  if not selected then
    for i,m in ipairs(f.targets) do if m.id==R.me then selected,index=m,i;break end end
    selected=selected or f.targets[1];index=index or 1;f.target=selected and selected.id or nil
  end
  local label=R.L("taskTarget")..": "..(selected and selected.name.."  ("..index.."/"..#f.targets..")" or R.L("taskNoTarget"))
  f.pages.summons.targetControl.label:SetText(label);f.pages.assignments.targetControl.label:SetText(label)
  local mode=visibilityContext();local allowed=not R.demo and mode~="solo" and coord~=nil
  local lock=allowed and R.isLock;local queue,claim,invited=nil,nil,nil
  if coord then for _,s in ipairs(coord.summons or {}) do if s.id==f.target then queue=s;claim=s.claimedBy;invited=s.invited;break end end end
  local canRequest=allowed and selected and (R.isLock or selected.id==R.me)
  local enabled={taskRequest=canRequest and not queue,taskClaim=lock and queue and not claim and queue.range~="near",taskInvite=lock and queue and claim==R.me and not invited,
    taskRelease=lock and queue and claim==R.me,taskDone=lock and queue and (not claim or claim==R.me),taskCancel=allowed and queue and (f.target==R.me or lock and (not claim or claim==R.me)),
    taskSSPlan=lock and selected,taskClearSS=lock and coord.mySSTarget~=nil}
  for key,b in pairs(f.buttons) do b.label:SetText(R.L(key));b:SetEnabled(not not enabled[key]);textColor(b.label,enabled[key] and COL.white or COL.dim) end
  f.scanReady.label:SetText(R.L("taskScanReady"));f.scanReady:SetEnabled(not R.demo and R.isLock and R.Ready~=nil and R.db.showReadiness)
  f.noticeText:SetText(R.L(R.demo and "taskPreview" or f.notice or mode=="solo" and "noGroup" or not R.db.share and "syncOff" or ""))
  local r={};local function select(id) return function() f.target=id;f.notice=nil;f.rosterOpen=false;R.refreshTasks() end end
  f.roster.back.label:SetText(R.L("taskRosterClose"))
  if f.rosterOpen then
    for _,page in pairs(f.pages) do page:Hide() end;f.roster:Show()
    local list={};for _,m in ipairs(f.targets) do
      add(list,m.name,(m.subgroup and "G"..m.subgroup.." / " or "")..roleText(m),classColor(m.class),COL.dim,nil,R.L("tip_taskRosterAll"),select(m.id))
    end
    fillTasks(f.roster,list);return
  else f.roster:Hide();if f.pages[f.selected] then f.pages[f.selected]:Show() end end
  if coord then
    for _,q in ipairs(coord.summons or {}) do
      local status,color,tip=summonStatus(q,now)
      add(r,q.name,status,classColor(q.class),color,nativeIcon("summon"),tip,select(q.id))
    end
  end
  if #r==0 then add(r,R.L("taskNoQueue"),"",COL.dim) end
  fillTasks(f.pages.summons,r)
  r={}
  if coord then
    add(r,R.L("ssPlans"),"",COL.purple,COL.dim,nativeIcon("ss"))
    for _,p in ipairs(coord.ssPlans or {}) do
      local status=ssPlanText(p,now)
      if p.observedStale then status="-" end
      local summary=(p.conflict and "! " or "")..p.targetName.." / "..status
      local tip=p.name.." -> "..summary..(p.backup and "\n"..R.L("taskSSBackup")..": "..p.backup.name or "")
      add(r,p.name,summary,COL.white,p.conflict and COL.gold or p.status=="own" and COL.green or COL.dim,nativeIcon("ss"),tip,select(p.target))
    end
    if #(coord.ssPlans or {})==0 then add(r,R.L("taskUnassigned"),"",COL.dim) end
    local all=M.view(model,now)
    add(r,R.L("showSS"),tostring(#all.ss),COL.purple,COL.dim,nativeIcon("ss"))
    for _,m in ipairs(all.ss) do
      add(r,m.name,(m.stale or not R.demo and R.auraRestricted()) and "-" or timer(m.aura.expires,now),classColor(m.class),COL.purple,nil,R.L("tip_showSS"),select(m.id))
    end
    add(r,R.L("curses"),"",COL.purple,COL.dim,nativeIcon("curse"))
    for _,m in ipairs(all.locks) do local id=m.p and m.p.curse;local plan=coord.plans and coord.plans[m.id]
      add(r,m.name,plan and plan.noCurse and R.L("utility_none") or id and R.curseShort(id) or "?",classColor(m.class),id and (all.conflicts[id] or 0)>1 and COL.gold or COL.dim,id and R.curseIcon(id) or nil,id and R.curseName(id),select(m.id))
    end
  else add(r,R.L("taskUnavailable"),"",COL.dim) end
  fillTasks(f.pages.assignments,r)
  r={}
  if ready then
    if R.db.showReadiness then
      add(r,R.L(ready.active and readyReason(ready) or "readyIssues"),tostring(#(ready.issues or {})),COL.purple,COL.dim,nativeIcon("ready"))
      for _,p in ipairs(ready.issues or {}) do add(r,R.L(p.key),issueText(p.detail),COL.white,personalColor(p.status),p.icon,R.L(p.key).."\n"..issueText(p.detail)) end
      if #(ready.issues or {})==0 then add(r,R.L("noIssues"),"",COL.green) end
      for _,p in ipairs(ready.personal or {}) do if p.status=="ready" then add(r,R.L(p.key),issueText(p.detail),COL.white,personalColor(p.status),p.icon,R.L(p.key).."\n"..issueText(p.detail)) end end
    end
    if R.db.showStock then
      local all=M.view(model,now)
      add(r,R.L("hudShards"),"",COL.purple,COL.dim,nativeIcon("shard"))
      for _,w in ipairs(all.locks) do add(r,w.name,w.p and w.p.shards>=0 and tostring(w.p.shards) or "-",classColor(w.class),COL.white) end
    end
    if R.db.showBudget and ready.budget then
      local b=ready.budget;add(r,R.L("shardBudget"),budgetText(b),COL.purple,b.short and b.short>0 and COL.red or b.unknown and COL.gold or COL.green,nativeIcon("shard"),R.L("tip_shardReserve"))
      for _,e in ipairs({{"budgetHS","reservedHS","hs"},{"budgetSummons","summons","summon"},{"budgetSS","ss","ss"},{"budgetGroupReserve","reserve","shard"}}) do add(r,R.L(e[1]),tostring(b[e[2]] or 0),COL.white,COL.dim,nativeIcon(e[3])) end
      if b.perLock then
        add(r,R.L("budgetPerLock"),"",COL.purple,COL.dim,nativeIcon("shard"))
        local list={};for _,w in pairs(b.perLock) do list[#list+1]=w end;table.sort(list,function(a,c)return a.name<c.name end)
        for _,w in ipairs(list) do
          local amount=(w.available and tostring(w.available) or "-").." / "..(w.uncertain and "-" or tostring(w.needed))
          add(r,w.name,amount,COL.white,w.short and w.short>0 and COL.red or w.uncertain and COL.gold or COL.dim,nativeIcon("shard"),R.L("budgetHS")..": "..w.hs.."\n"..R.L("budgetSummons")..": "..w.summons.."\n"..R.L("budgetSS")..": "..w.ss.."\n"..R.L("budgetGroupReserve")..": "..w.reserve)
        end
      end
    end
    if R.db.showSessionStats and ready.stats then
      add(r,R.L("sessionStats"),"",COL.purple,COL.dim,nativeIcon("stats"))
      for _,entry in ipairs({{"statsGained","gained","shard"},{"statsSpent","spent","shard"},{"statsHS","hs","hs"},{"statsSummons","summons","summon"},{"statsSS","ss","ss"}}) do add(r,R.L(entry[1]),tostring(ready.stats[entry[2]] or 0),COL.white,COL.dim,nativeIcon(entry[3])) end
    end
  else add(r,R.L("taskUnavailable"),"",COL.dim) end
  fillTasks(f.pages.ready,r)
end
function R.openTasks(page,id)
  R.closeHUDMenu();visibilityContext();R.createTasks();local f=R.tasks
  if R.options then R.options:Hide() end;if R.iconAudit then R.iconAudit:Hide() end
  if id then f.target=id end
  R.selectTaskPage(page or f.selected);f:Show()
end

-- Native texture inspection is intentionally local and read-only; the IDs or
-- paths shown on hover help identify incorrect client icons in screenshots.
local gallery={{key="minimap",label="minimapIcon"},{key="hs",label="sectionHS"},{key="ss",label="sectionSS"},{key="shard",label="shards"},{key="curse",label="curses"},{key="summon",label="summonQueue"},{key="ready",label="sectionReady"},{key="pet",label="showPet"},{key="sacrifice",label="expectSacrifice"},{key="firestone",label="imbue_firestone"},{key="spellstone",label="imbue_spellstone"},{key="stats",label="sessionStats"}}
function R.openIconAudit()
  R.closeHUDMenu()
  local f=R.iconAudit
  if not f then
    f=CreateFrame("Frame","RaidLockIconAudit",UIParent,"BackdropTemplate");R.iconAudit=f;bg(f,1);f:SetSize(620,446);f:SetPoint("CENTER");f:SetFrameStrata("DIALOG");f:EnableMouse(true);f:SetMovable(true);f:SetClampedToScreen(true)
    local drag=CreateFrame("Frame",nil,f);drag:SetPoint("TOPLEFT",8,-4);drag:SetPoint("TOPRIGHT",-40,-4);drag:SetHeight(29);drag:EnableMouse(true);drag:RegisterForDrag("LeftButton");drag:SetScript("OnDragStart",function() f:StartMoving() end);drag:SetScript("OnDragStop",function() f:StopMovingOrSizing() end)
    f.title=font(drag,16);f.title:SetPoint("LEFT",4,0);textColor(f.title,COL.purple)
    f.close=button(f,"X",25,25,function() f:Hide() end);f.close:SetPoint("TOPRIGHT",-7,-7);f.close.tipKey="tip_close";f.cards={}
    local entries={};for _,e in ipairs(gallery) do entries[#entries+1]=e end
    for _,c in ipairs(R.curses) do if c.id~="none" then entries[#entries+1]={curse=c.id} end end
    f:SetHeight(49+math.ceil(#entries/5)*99)
    for i,e in ipairs(entries) do
      local b=button(f,"",114,94,function() end);b:SetPoint("TOPLEFT",12+((i-1)%5)*121,-42-math.floor((i-1)/5)*99)
      local icon=b:CreateTexture(nil,"ARTWORK");icon:SetSize(48,48);icon:SetPoint("TOP",0,-6);icon:SetTexCoord(.04,.96,.04,.96);b.icon=icon
      b.label:ClearAllPoints();b.label:SetPoint("TOPLEFT",4,-58);b.label:SetPoint("BOTTOMRIGHT",-4,3);b.label:SetWordWrap(true)
      f.cards[#f.cards+1]={button=b,entry=e}
    end
    if UISpecialFrames then tinsert(UISpecialFrames,"RaidLockIconAudit") end
  end
  f.title:SetText("Raid Lock - "..R.L("iconAudit"))
  for _,c in ipairs(f.cards) do
    local b,e=c.button,c.entry;local icon=e.curse and R.curseIcon(e.curse) or nativeIcon(e.key);local name=e.curse and R.curseName(e.curse) or R.L(e.label)
    b.icon:SetTexture(icon);b.label:SetText(name);b.tip=name.."\n"..R.L("iconFile")..": "..tostring(icon or "?")
  end
  if R.options then R.options:Hide() end;if R.tasks then R.tasks:Hide() end;f:Show()
end

-- A self-contained, round minimap launcher using the game's own texture and a
-- mask where supported. No map data, secure actions, or external dependencies.
local function atan2(y,x)
  if math.atan2 then return math.atan2(y,x) end
  if x>0 then return math.atan(y/x) end
  if x<0 then return math.atan(y/x)+(y>=0 and math.pi or -math.pi) end
  return y>=0 and math.pi/2 or -math.pi/2
end
local function number(v,fallback)
  if type(v)=="number" and v==v then return v end
  return fallback
end
function R.positionMinimap()
  local b=R.minimap;if not b or not Minimap or not R.db then return end
  local angle=math.rad(number(R.db.minimapAngle,225))
  local rx=number(R.safe(Minimap.GetWidth,Minimap),140)/2+4
  local ry=number(R.safe(Minimap.GetHeight,Minimap),140)/2+4
  b:ClearAllPoints();b:SetPoint("CENTER",Minimap,"CENTER",math.cos(angle)*rx,math.sin(angle)*ry)
end
local function dragMinimap()
  if not Minimap or not R.db then return end
  local x,y=R.safe(GetCursorPosition);local cx,cy=R.safe(Minimap.GetCenter,Minimap);local scale=R.safe(Minimap.GetEffectiveScale,Minimap)
  if type(x)~="number" or type(y)~="number" or type(cx)~="number" or type(cy)~="number" or type(scale)~="number" or scale<=0 then return end
  R.db.minimapAngle=math.deg(atan2(y/scale-cy,x/scale-cx))%360;R.positionMinimap()
end
function R.createMinimap()
  if R.minimap or not Minimap then return end
  local b=CreateFrame("Button","RaidLockMinimapButton",Minimap);R.minimap=b
  b:SetSize(31,31);b:SetFrameStrata("MEDIUM");b:SetFrameLevel(number(R.safe(Minimap.GetFrameLevel,Minimap),0)+8);b:EnableMouse(true)
  local background=b:CreateTexture(nil,"BACKGROUND");background:SetSize(24,24);background:SetPoint("CENTER",-1,1);background:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
  local icon=b:CreateTexture(nil,"ARTWORK");icon:SetSize(20,20);icon:SetPoint("CENTER",-1,1);icon:SetTexture(nativeIcon("minimap") or nativeIcon("shard"))
  icon:SetTexCoord(.07,.93,.07,.93);b.icon=icon
  -- A client without MaskTexture still receives a usable icon and round frame.
  if type(b.CreateMaskTexture)=="function" and type(icon.AddMaskTexture)=="function" then
    pcall(function()
      local mask=b:CreateMaskTexture();mask:SetSize(20,20);mask:SetPoint("CENTER",icon,"CENTER");mask:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask","CLAMPTOBLACKADDITIVE","CLAMPTOBLACKADDITIVE");icon:AddMaskTexture(mask);b.mask=mask
    end)
  end
  local border=b:CreateTexture(nil,"OVERLAY");border:SetSize(53,53);border:SetPoint("TOPLEFT",0,0);border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
  b:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
  b:RegisterForClicks("LeftButtonUp","RightButtonUp");b:RegisterForDrag("LeftButton")
  b:SetScript("OnClick",function(self,which)
    local now=R.safe(GetTime)
    if type(self.dragFinished)=="number" and type(now)=="number" and now-self.dragFinished<.2 then return end
    if which=="RightButton" then R.toggleOptions() else R.toggleHUD() end
  end)
  b:SetScript("OnDragStart",function(self) self:SetScript("OnUpdate",dragMinimap);dragMinimap();if GameTooltip then GameTooltip:Hide() end end)
  b:SetScript("OnDragStop",function(self) self:SetScript("OnUpdate",nil);dragMinimap();self.dragFinished=R.safe(GetTime) end)
  b:SetScript("OnEnter",function(self) tooltip(self,R.L("minimapHint").."\n"..R.L(hudStatus()),"Raid Lock","ANCHOR_LEFT") end)
  b:SetScript("OnLeave",function() if GameTooltip then GameTooltip:Hide() end end)
  R.positionMinimap();b:Show()
end
