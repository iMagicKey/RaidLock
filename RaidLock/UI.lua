local _, R = ...
local M=R.Model
local W, RH, MAX_ROWS = 270, 19, 13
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
  if not exp or exp<0 then return "?" end
  if exp==0 or exp<=now then return R.L("ready") end
  local s=math.ceil(exp-now);return string.format("%02d:%02d",math.floor(s/60),s%60)
end
local function prefToggle(k) R.db[k]=not R.db[k]; R.render(); if R.refreshOptions then R.refreshOptions() end end
local function row(parent)
  local b=CreateFrame("Button",nil,parent);b:SetHeight(RH)
  local h=b:CreateTexture(nil,"BACKGROUND");h:SetAllPoints();h:SetColorTexture(1,1,1,.04);h:Hide();b.highlight=h
  b.icon=b:CreateTexture(nil,"ARTWORK");b.icon:SetSize(15,15);b.icon:SetPoint("LEFT",3,0)
  b.left=font(b,11);b.left:SetPoint("LEFT",22,0);b.left:SetPoint("RIGHT",b,"RIGHT",-101,0);b.left:SetWordWrap(false)
  b.right=font(b,11);b.right:SetPoint("TOPRIGHT",-4,0);b.right:SetPoint("BOTTOMLEFT",b,"BOTTOMRIGHT",-98,0);b.right:SetJustifyH("RIGHT");b.right:SetWordWrap(false)
  b:SetScript("OnEnter",function(self) if self.action then self.highlight:Show() end; tooltip(self,self.tip) end)
  b:SetScript("OnLeave",function(self) self.highlight:Hide(); if GameTooltip then GameTooltip:Hide() end end)
  b:SetScript("OnClick",function(self) if self.action then self.action() end end)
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
    m.members[id]={id=id,name=d[1],class=d[2],connected=true}
    if d[3]>=0 then
      M.state(m,id,{t=now,hs=d[3],ss=d[4],shards=d[5],hcd=d[7],scd=d[2]=="WARLOCK" and now+1400 or -1,curse=d[6]},now)
    end
    if i==4 then M.aura(m,id,now+1480,"Player-1-00000001",now,now,true) end
  end
  return m
end
function R.makeRows(model,now)
  local v=M.view(model,now);local d=R.db;local rows={}
  if d.showMissing or d.showReady or d.showUnknown or d.showHSCD then
    local has=#v.held+#v.given
    local total=string.format("%d/%d",has,v.count)
    if #v.given>0 then total="~"..total end
    add(rows,R.L("missing")..": "..#v.missing,total,COL.purple,COL.dim,R.icons.hs,R.L("countHint"))
    if d.showMissing then
      for _,r in ipairs(v.missing) do add(rows,r.name,"- HS",classColor(r.class),COL.red,nil,R.L("demand").."\n"..R.L("ownBags")) end
      if #v.missing==0 and #v.unknown==0 and #v.given==0 then add(rows,R.L("allSet"),"",COL.green) end
    end
    if d.showReady then
      for _,r in ipairs(v.held) do
        if not (d.showHSCD and r.p and r.p.hcd>now) then add(rows,r.name,R.L("held"),classColor(r.class),COL.green,nil,R.L("ownBags")) end
      end
      for _,r in ipairs(v.given) do add(rows,r.name,"~ HS",classColor(r.class),COL.gold,nil,R.L("issued")) end
    end
    if d.showHSCD then
      for _,r in ipairs(v.cooldowns) do
        add(rows,r.name,timer(r.p.hcd,now),classColor(r.class),COL.gold,R.icons.hs,R.L("ownBags"))
      end
    end
    if d.showUnknown and #v.unknown>0 then
      add(rows,R.L("unknown"),tostring(#v.unknown)..(d.unknownExpanded and "  -" or "  +"),COL.dim,COL.dim,nil,R.L("noAddon"),function() prefToggle("unknownExpanded") end)
      if d.unknownExpanded then for _,r in ipairs(v.unknown) do add(rows,r.name,"?",classColor(r.class),COL.dim,nil,R.L("noAddon")) end end
    end
  end
  if d.showSS then
    add(rows,R.L("ss"),tostring(#v.ss),COL.purple,COL.dim,R.icons.ss)
    for _,r in ipairs(v.ss) do
      local a=r.aura;local dirty=r.stale or not R.demo and R.auraRestricted()
      local caster=a.source and model.members[a.source]
      local tip=R.L(a.direct and "visible" or "observed")..(caster and "\n"..R.L("source")..": "..caster.name or "")
      if dirty then tip=tip.."\n"..R.L("stale") end
      add(rows,r.name,(dirty and "~" or "")..timer(a.expires,now),classColor(r.class),a.expires-now<120 and COL.gold or COL.purple,nil,tip)
    end
    if #v.ss==0 then add(rows,R.L(not R.demo and R.auraRestricted() and "noSSRestricted" or "noSS"),"",COL.dim) end
  end
  if d.showSSCD then
    add(rows,"SS "..R.L("cd"),"",COL.purple,COL.dim,R.icons.ss)
    for _,r in ipairs(v.locks) do add(rows,r.name,timer(r.p and r.p.scd,now),classColor(r.class),COL.dim,nil,R.L("ownBags")) end
  end
  local stockKeys={}
  if d.stockShards then stockKeys[#stockKeys+1]="shards" end
  if d.stockHS then stockKeys[#stockKeys+1]="hs" end
  if d.stockSS then stockKeys[#stockKeys+1]="ss" end
  if d.showStock and #stockKeys>0 then
    local totals={};local labels={}
    for _,k in ipairs(stockKeys) do
      local n=0; for _,r in ipairs(v.locks) do if r.p and r.p[k]>=0 then n=n+1 end end
      totals[#totals+1]=n==0 and "?" or (n<v.lockCount and "~" or "")..v.totals[k]
      labels[#labels+1]=R.L(k)
    end
    add(rows,R.L("stockShort")..": "..table.concat(labels,"/"),table.concat(totals," / "),COL.purple,COL.white,R.icons.shard,R.L("stockHint"),function() prefToggle("stockExpanded") end)
    if d.stockExpanded then
      for _,r in ipairs(v.locks) do
        local x={};for _,k in ipairs(stockKeys) do x[#x+1]=r.p and r.p[k]>=0 and tostring(r.p[k]) or "?" end
        add(rows,r.name,table.concat(x," / "),classColor(r.class),COL.white)
      end
    end
  end
  if d.showCurses then
    add(rows,R.L("curses"),d.curseExpanded and "-" or "+",COL.purple,COL.dim,R.icons.curse,R.L("curseHint"),function() prefToggle("curseExpanded") end)
    if d.curseExpanded then
      for _,r in ipairs(v.locks) do
        local id=r.p and r.p.curse
        local conflict=id and (v.conflicts[id] or 0)>1
        local label=id and R.curseName(id) or "?"
        -- Native spell icon + local compact label. Hover for the full localized spell name.
        local display=id and R.curseShort(id) or "?"
        local icon=id and id~="none" and R.curseIcon(id) or nil
        add(rows,r.name,(conflict and "! " or "")..display,classColor(r.class),conflict and COL.gold or COL.dim,icon,label..(conflict and "\n"..R.L("conflict") or ""))
      end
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
-- Manual hide is separate from the automatic visibility preferences. Settings
-- and the minimap launcher remain available even while the HUD is hidden.
function R.hudAllowed()
  local d=R.db
  if not d then return false,"hudRuleHidden" end
  if not (R.isLock or d.showNonWarlock) then return false,"hudNonWarlock" end
  local mode=R.groupMode()
  if (mode=="raid" and d.showRaid) or (mode=="party" and d.showParty) or (mode=="solo" and d.showSolo) then return true end
  return false,"hudRuleHidden"
end
local function hudStatus()
  if R.demo then return "preview" end
  if R.db.hidden then return "hudHidden" end
  local allowed,why=R.hudAllowed()
  return allowed and "hudVisible" or why
end
function R.hideHUD()
  R.demo=false;R.db.hidden=true;R.render()
  if R.refreshOptions then R.refreshOptions() end
end
function R.toggleHUD()
  if not R.db then return end
  if R.demo or (not R.db.hidden and R.hudAllowed()) then R.hideHUD()
  else
    R.db.hidden=false;R.render()
    if not R.hudAllowed() then R.openOptions("display") end
    if R.refreshOptions then R.refreshOptions() end
  end
end
function R.resetHUD()
  if not R.db then return end
  R.db.x=R.defaults.x;R.db.y=R.defaults.y;R.db.hidden=false
  R.position();R.render()
  if R.refreshOptions then R.refreshOptions() end
end
function R.createHUD()
  if R.hud then return end
  local f=CreateFrame("Frame","RaidLockHUD",UIParent,"BackdropTemplate");R.hud=f;bg(f)
  f:SetSize(W,48);f:SetFrameStrata("MEDIUM"); f:SetMovable(true);f:SetClampedToScreen(true);f:EnableMouse(true)
  local header=CreateFrame("Button",nil,f);header:SetPoint("TOPLEFT",5,-3);header:SetPoint("TOPRIGHT",-52,-3);header:SetHeight(22)
  header:RegisterForDrag("LeftButton");header:RegisterForClicks("LeftButtonUp","RightButtonUp")
  header:SetScript("OnDragStart",function() if not R.db.locked then f:StartMoving() end end)
  header:SetScript("OnDragStop",function() f:StopMovingOrSizing();R.savePosition() end)
  header:SetScript("OnClick",function(_,b) if b=="RightButton" then R.toggleOptions() end end)
  local title=font(header,13);title:SetPoint("LEFT",2,0);title:SetText("Raid Lock");textColor(title,COL.purple)
  f.sync=font(header,11);f.sync:SetPoint("RIGHT",-5,0);f.sync:SetJustifyH("RIGHT")
  header:SetScript("OnEnter",function(self) tooltip(self,R.L("peer").."\n"..(R.chatLocked() and R.L("paused") or R.L("syncOn")).."\n"..R.L("tip_hudHeader")) end)
  header:SetScript("OnLeave",function() if GameTooltip then GameTooltip:Hide() end end)
  f.gear=button(f,"...",23,20,function() R.toggleOptions() end);f.gear:SetPoint("TOPRIGHT",-26,-4);f.gear.tipKey="tip_settings"
  f.hideBtn=button(f,"X",20,20,R.hideHUD);f.hideBtn:SetPoint("TOPRIGHT",-4,-4);f.hideBtn.tipKey="tip_toggleHUD"
  local line=f:CreateTexture(nil,"ARTWORK");line:SetColorTexture(.3,.25,.4,.7);line:SetPoint("TOPLEFT",5,-27);line:SetPoint("TOPRIGHT",-5,-27);line:SetHeight(1)
  local scroll=CreateFrame("ScrollFrame",nil,f);f.scroll=scroll;scroll:SetPoint("TOPLEFT",5,-30);scroll:SetPoint("BOTTOMRIGHT",-5,5)
  local child=CreateFrame("Frame",nil,scroll);child:SetSize(W-10,1);scroll:SetScrollChild(child);f.child=child;f.rows={}
  scroll:EnableMouseWheel(true);scroll:SetScript("OnMouseWheel",function(self,d)
    local max=math.max(0,child:GetHeight()-self:GetHeight())
    self:SetVerticalScroll(math.max(0,math.min(max,self:GetVerticalScroll()-d*RH*2)))
  end)
  R.position(); f:Hide()
end
function R.render()
  if not R.hud or not R.db then return end
  local f=R.hud;local d=R.db
  if not R.demo and (d.hidden or not R.hudAllowed()) then
    f:Hide();if R.refreshHUDStatus then R.refreshHUDStatus() end;return
  end
  local model=R.demo and R.previewModel() or R.model
  local view,v=R.makeRows(model,R.now())
  f.sync:SetText(R.demo and R.L("preview") or string.format("%d/%d%s",v.lockReports,v.lockCount,R.chatLocked() and "  ~" or ""))
  textColor(f.sync,R.chatLocked() and COL.gold or COL.green)
  for i,r in ipairs(view) do
    local b=f.rows[i] or row(f.child);f.rows[i]=b
    b:ClearAllPoints();b:SetPoint("TOPLEFT",0,-(i-1)*RH);b:SetPoint("TOPRIGHT",0,-(i-1)*RH)
    b.left:SetText(r.left or "");b.right:SetText(r.right or "");textColor(b.left,r.color);textColor(b.right,r.rightColor)
    if r.ico then b.icon:SetTexture(r.ico);b.icon:Show() else b.icon:Hide() end
    b.tip,b.action=r.tip,r.action;b:Show()
  end
  for i=#view+1,#f.rows do f.rows[i]:Hide() end
  f.child:SetHeight(math.max(1,#view*RH));f:SetHeight(35+math.max(1,math.min(MAX_ROWS,#view))*RH)
  f.scroll:SetVerticalScroll(math.min(f.scroll:GetVerticalScroll(),math.max(0,(#view-MAX_ROWS)*RH)))
  f:Show()
  if R.refreshHUDStatus then R.refreshHUDStatus() end
end
-- Each page has a focused set of controls; no long undifferentiated list.
local sections={
  {id="hs",key="sectionHS",icon=R.icons.hs,checks={"showMissing","showUnknown","unknownExpanded","showReady","showHSCD"}},
  {id="ss",key="sectionSS",icon=R.icons.ss,checks={"showSS","showSSCD"}},
  {id="stock",key="sectionStock",icon=R.icons.shard,checks={"showStock","stockExpanded","stockShards","stockHS","stockSS"}},
  {id="curses",key="sectionCurses",icon=R.icons.curse,checks={"showCurses","curseExpanded"}},
  {id="display",key="sectionDisplay",checks={"showSolo","showParty","showRaid","showNonWarlock","locked"}},
  {id="sync",key="sectionSync",checks={"share"}},
}
R.optionSections=sections
local function addIcon(b,icon,size)
  local t=b:CreateTexture(nil,"ARTWORK");t:SetSize(size,size);t:SetPoint("LEFT",7,0);b.icon=t
  if icon then t:SetTexture(icon);t:Show() else t:Hide() end
  b.label:ClearAllPoints();b.label:SetPoint("TOPLEFT",size+14,-1);b.label:SetPoint("BOTTOMRIGHT",-6,1);b.label:SetJustifyH("LEFT")
end
local function toggleSetting(k)
  R.db[k]=not R.db[k]
  if k=="share" then
    R.queue={}
    if R.db.share then R.resync()
    else
      for id in pairs(R.model.peers) do if id~=R.me then R.model.peers[id]=nil end end
      R.model.trades={}; for id,a in pairs(R.model.auras) do if not a.direct then R.model.auras[id]=nil end end
    end
  end
  R.render();R.refreshOptions()
end
function R.selectCurse(id)
  if not R.isLock or not R.curseByID[id] then return end
  R.db.curse=id;R.sample(true);R.render();R.refreshOptions()
end
function R.refreshHUDStatus()
  local f=R.options;if not f or not f.hudStatus or not f.toggle then return end
  local status=hudStatus()
  f.hudStatus:SetText(R.L(status));textColor(f.hudStatus,(status=="hudVisible" or status=="preview") and COL.green or COL.gold)
  f.toggle.label:SetText(R.L((status=="hudVisible" or status=="preview") and "hide" or "showHUD"))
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
  bg(f);f:SetSize(640,440);f:SetPoint("CENTER");f:SetFrameStrata("DIALOG");f:SetMovable(true);f:SetClampedToScreen(true);f:EnableMouse(true)
  local drag=CreateFrame("Frame",nil,f);drag:SetPoint("TOPLEFT",7,-4);drag:SetPoint("TOPRIGHT",-40,-4);drag:SetHeight(29)
  drag:EnableMouse(true);drag:RegisterForDrag("LeftButton");drag:SetScript("OnDragStart",function() f:StartMoving() end);drag:SetScript("OnDragStop",function() f:StopMovingOrSizing() end)
  f.title=font(drag,16);f.title:SetPoint("LEFT",5,0);textColor(f.title,COL.purple)
  f.close=button(f,"X",25,25,function() f:Hide() end);f.close:SetPoint("TOPRIGHT",-7,-7);f.close.tipKey="tip_close"
  f.note=font(f,11);f.note:SetPoint("TOPLEFT",14,-38);f.note:SetPoint("TOPRIGHT",-14,-38);textColor(f.note,COL.dim)
  f.checks={};f.pages={};f.tabs={};f.curseButtons={};f.selected="hs"
  for i,s in ipairs(sections) do
    local id=s.id
    local tab=button(f,"",162,32,function() R.selectOptionSection(id) end);tab:SetPoint("TOPLEFT",14,-64-(i-1)*38)
    if s.icon then addIcon(tab,s.icon,20) else tab.label:SetJustifyH("LEFT");tab.label:SetPoint("TOPLEFT",10,-1) end
    f.tabs[id]=tab
    local p=CreateFrame("Frame",nil,f,"BackdropTemplate");bg(p,.38);p:SetSize(440,320);p:SetPoint("TOPLEFT",186,-64);f.pages[id]=p
    p.title=font(p,15);p.title:SetPoint("TOPLEFT",12,-12);textColor(p.title,COL.purple)
    for index,key in ipairs(s.checks) do
      local k=key
      local b=button(p,"",416,27,function() toggleSetting(k) end);b:SetPoint("TOPLEFT",12,-42-(index-1)*30)
      b.label:SetJustifyH("LEFT");b.label:SetPoint("TOPLEFT",8,-1);b.tipKey="tip_"..k;f.checks[k]=b
    end
    p:Hide()
  end
  local p=f.pages.display
  f.lang=button(p,"",416,27,function()
    local l=R.db.language;R.db.language=l=="auto" and "en" or l=="en" and "ru" or "auto";R.refreshOptions();R.render()
  end);f.lang:SetPoint("TOPLEFT",12,-199);f.lang.tipKey="tip_language";f.lang.label:SetJustifyH("LEFT");f.lang.label:SetPoint("TOPLEFT",8,-1)
  f.scaleLabel=font(p,12);f.scaleLabel:SetPoint("TOPLEFT",16,-238)
  f.scaleMinus=button(p,"-",30,27,function() R.db.scale=math.max(.65,R.db.scale-.1);R.position();R.render();R.refreshOptions() end);f.scaleMinus:SetPoint("TOPRIGHT",-48,-232);f.scaleMinus.tipKey="tip_scale"
  f.scalePlus=button(p,"+",30,27,function() R.db.scale=math.min(1.6,R.db.scale+.1);R.position();R.render();R.refreshOptions() end);f.scalePlus:SetPoint("TOPRIGHT",-12,-232);f.scalePlus.tipKey="tip_scale"
  f.reset=button(p,"",204,27,R.resetHUD);f.reset:SetPoint("TOPLEFT",12,-266);f.reset.tipKey="tip_reset"
  f.minimapReset=button(p,"",204,27,function() R.db.minimapAngle=R.defaults.minimapAngle;R.positionMinimap() end);f.minimapReset:SetPoint("TOPLEFT",224,-266);f.minimapReset.tipKey="tip_minimapReset"

  p=f.pages.curses
  f.curseLabel=font(p,12);f.curseLabel:SetPoint("TOPLEFT",12,-108);f.curseLabel:SetPoint("TOPRIGHT",-12,-108);f.curseLabel:SetWordWrap(false);textColor(f.curseLabel,COL.purple)
  local i=0
  for _,entry in ipairs(R.curses) do
    if entry.id=="none" or entry.exclusive then
      local id=entry.id;local b=button(p,"",204,42,function() R.selectCurse(id) end)
      b:SetPoint("TOPLEFT",12+(i%2)*212,-130-math.floor(i/2)*48)
      addIcon(b,id~="none" and R.curseIcon(id) or nil,22);b.label:SetWordWrap(true)
      if id=="none" then b.label:ClearAllPoints();b.label:SetPoint("TOPLEFT",8,-1);b.label:SetPoint("BOTTOMRIGHT",-6,1) end
      f.curseButtons[id]=b;i=i+1
    end
  end
  p=f.pages.sync
  f.syncBtn=button(p,"",416,28,function() R.resync();R.render() end);f.syncBtn:SetPoint("TOPLEFT",12,-77);f.syncBtn.tipKey="tip_sync"
  f.syncStatus=font(p,12);f.syncStatus:SetPoint("TOPLEFT",16,-119);f.syncStatus:SetPoint("TOPRIGHT",-12,-119);f.syncStatus:SetWordWrap(true)

  f.toggle=button(f,"",162,27,R.toggleHUD);f.toggle:SetPoint("TOPLEFT",14,-393);f.toggle.tipKey="tip_toggleHUD"
  f.preview=button(f,"",130,27,function() R.demo=not R.demo;R.render();R.refreshOptions() end);f.preview:SetPoint("TOPLEFT",186,-393);f.preview.tipKey="tip_demo"
  f.hudStatus=font(f,11);f.hudStatus:SetPoint("TOPLEFT",326,-397);f.hudStatus:SetPoint("TOPRIGHT",-14,-397);f.hudStatus:SetWordWrap(true)
  f.beta=font(f,10);f.beta:SetPoint("BOTTOMRIGHT",-14,6);textColor(f.beta,COL.dim)
  -- Settings closure never changes the HUD or preview mode. The X on the HUD,
  -- the preview control, or slash commands are explicit separate actions.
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
    f.pages[section.id].title:SetText(R.L(section.key));f.tabs[section.id].label:SetText(R.L(section.key))
  end
  for k,b in pairs(f.checks) do
    b.label:SetText((R.db[k] and "[x]  " or "[ ]  ")..R.L(k));textColor(b.label,R.db[k] and COL.green or COL.white)
  end
  f.lang.label:SetText(R.L("language")..": "..(R.db.language=="auto" and R.L("auto") or R.db.language=="ru" and "Русский" or "English"))
  f.scaleLabel:SetText(R.L("scale")..": "..string.format("%.2f",R.db.scale))
  f.curseLabel:SetText(R.L("assign")..": "..(R.isLock and R.curseName(R.db.curse) or R.L("notLock")))
  for id,b in pairs(f.curseButtons) do
    local label=R.curseName(id)
    b.selected=R.isLock and R.db.curse==id;buttonBorder(b,false)
    b.label:SetText(label);textColor(b.label,not R.isLock and COL.dim or b.selected and COL.green or COL.white)
    b.tip=label.."\n"..R.L(R.isLock and "tip_curseSelect" or "notLock")
    if b.icon and id~="none" then local icon=R.curseIcon(id);if icon then b.icon:SetTexture(icon);b.icon:Show() else b.icon:Hide() end end
  end
  f.preview.label:SetText(R.L("demo")..(R.demo and " [x]" or ""));f.reset.label:SetText(R.L("reset"));f.minimapReset.label:SetText(R.L("minimapReset"));f.syncBtn.label:SetText(R.L("sync"))
  f.beta:SetText(R.version.." - "..R.L("beta"))
  R.refreshHUDStatus()
end
function R.openOptions(section)
  R.createOptions();local f=R.options
  if section then R.selectOptionSection(section) end
  R.refreshOptions();f:Show()
end
function R.toggleOptions()
  R.createOptions();local f=R.options
  if f:IsShown() then f:Hide() else R.openOptions() end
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
  local icon=b:CreateTexture(nil,"ARTWORK");icon:SetSize(20,20);icon:SetPoint("CENTER",-1,1);icon:SetTexture(R.icons.minimap or R.icons.shard)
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
