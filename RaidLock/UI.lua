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
local function button(parent, label, width, height, cb)
  local b=CreateFrame("Button",nil,parent,"BackdropTemplate");b:SetSize(width,height);bg(b,.65)
  local t=font(b,11);t:SetPoint("TOPLEFT",4,-1);t:SetPoint("BOTTOMRIGHT",-4,1);t:SetJustifyH("CENTER");t:SetText(label)
  b.label=t
  b:SetScript("OnEnter",function(self) self:SetBackdropBorderColor(.70,.56,.92,1) end)
  b:SetScript("OnLeave",function(self) self:SetBackdropBorderColor(.26,.21,.36,.95) end)
  b:SetScript("OnClick",cb)
  return b
end
local function tooltip(owner,txt)
  if not txt or txt=="" or not GameTooltip then return end
  GameTooltip:SetOwner(owner,"ANCHOR_RIGHT");GameTooltip:SetText("Raid Lock",.77,.62,.98)
  GameTooltip:AddLine(txt,.93,.92,.97,true);GameTooltip:Show()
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
    add(rows,R.L("hs").."  "..R.L("missing")..": "..#v.missing,total,COL.purple,COL.dim,R.icons.hs,R.L("countHint"))
    if d.showMissing then
      for _,r in ipairs(v.missing) do add(rows,r.name,"− HS",classColor(r.class),COL.red,nil,R.L("demand").."\n"..R.L("ownBags")) end
      if #v.missing==0 and #v.unknown==0 and #v.given==0 then add(rows,R.L("allSet"),"",COL.green) end
    end
    if d.showReady then
      for _,r in ipairs(v.held) do
        if not (r.p and r.p.hcd>now) then add(rows,r.name,R.L("held"),classColor(r.class),COL.green,nil,R.L("ownBags")) end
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
    add(rows,R.L("stockShort").." · "..table.concat(labels,"/"),table.concat(totals," / "),COL.purple,COL.white,R.icons.shard,R.L("stockHint"),function() prefToggle("stockExpanded") end)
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
        -- Long localized curse names use the full row width on a second compact line by tooltip;
        -- visible short label is chosen from the assignment ID, not text truncation.
        local short={elements={en="Elements",ru="Стихии"},recklessness={en="Reckless",ru="Безрассуд."},weakness={en="Weakness",ru="Слабость"},tongues={en="Tongues",ru="Языки"},exhaustion={en="Exhaust.",ru="Изнемож."},agony={en="Agony",ru="Агония"},doom={en="Doom",ru="Судьба"},none={en="—",ru="—"}}
        local display=id and short[id] and short[id][R.lang()] or "?"
        add(rows,r.name,(conflict and "! " or "")..display,classColor(r.class),conflict and COL.gold or COL.dim,nil,label..(conflict and "\n"..R.L("conflict") or ""))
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
  header:SetScript("OnEnter",function(self) tooltip(self,R.L("peer").."\n"..(R.chatLocked() and R.L("paused") or R.L("syncOn"))) end)
  header:SetScript("OnLeave",function() if GameTooltip then GameTooltip:Hide() end end)
  f.gear=button(f,"...",23,20,function() R.toggleOptions() end);f.gear:SetPoint("TOPRIGHT",-26,-4)
  f.hideBtn=button(f,"X",20,20,function() R.demo=false;R.db.hidden=true;R.render() end);f.hideBtn:SetPoint("TOPRIGHT",-4,-4)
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
  local grouped=R.channel()~=nil
  if not R.demo and (d.hidden or not (R.isLock or d.showNonWarlock) or (grouped and not d.showParty) or (not grouped and not d.showSolo)) then f:Hide();return end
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
end
local optionsRows={
 {"showMissing","showUnknown","unknownExpanded","showReady","showHSCD","showSS","showSSCD","showStock","stockExpanded","stockShards","stockHS","stockSS"},
 {"showCurses","curseExpanded","showNonWarlock","showSolo","showParty","share","locked","hidden"},
}
function R.selectCurse(id)
  if not R.isLock or not R.curseByID[id] then return end
  R.db.curse=id;R.sample(true);R.render();R.refreshOptions()
end
function R.createOptions()
  if R.options then return end
  local f=CreateFrame("Frame","RaidLockOptions",UIParent,"BackdropTemplate");R.options=f
  bg(f);f:SetSize(650,430);f:SetPoint("CENTER");f:SetFrameStrata("DIALOG");f:SetMovable(true);f:SetClampedToScreen(true);f:EnableMouse(true)
  local drag=CreateFrame("Frame",nil,f);drag:SetPoint("TOPLEFT",7,-4);drag:SetPoint("TOPRIGHT",-40,-4);drag:SetHeight(29)
  drag:EnableMouse(true);drag:RegisterForDrag("LeftButton");drag:SetScript("OnDragStart",function() f:StartMoving() end);drag:SetScript("OnDragStop",function() f:StopMovingOrSizing() end)
  f.title=font(drag,16);f.title:SetPoint("LEFT",4,0);textColor(f.title,COL.purple)
  f.close=button(f,"X",25,25,function() f:Hide();R.demo=false;R.render() end);f.close:SetPoint("TOPRIGHT",-7,-7)
  f.note=font(f,11);f.note:SetPoint("TOPLEFT",13,-39);textColor(f.note,COL.dim)
  f.checks={}
  for col,keys in ipairs(optionsRows) do
    for i,k in ipairs(keys) do
      local b=button(f,"",295,22,function()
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
      end)
      b:SetPoint("TOPLEFT",13+(col-1)*318,-61-(i-1)*23);b.label:SetJustifyH("LEFT");f.checks[k]=b
    end
  end
  f.lang=button(f,"",295,23,function() local l=R.db.language;R.db.language=l=="auto" and "en" or l=="en" and "ru" or "auto";R.refreshOptions();R.render() end);f.lang:SetPoint("TOPLEFT",331,-251)
  f.scaleMinus=button(f,"-",30,23,function() R.db.scale=math.max(.65,R.db.scale-.1);R.position();R.render();R.refreshOptions() end);f.scaleMinus:SetPoint("TOPLEFT",331,-279)
  f.scaleLabel=font(f,11);f.scaleLabel:SetPoint("LEFT",f.scaleMinus,"RIGHT",8,0)
  f.scalePlus=button(f,"+",30,23,function() R.db.scale=math.min(1.6,R.db.scale+.1);R.position();R.render();R.refreshOptions() end);f.scalePlus:SetPoint("TOPRIGHT",-24,-279)
  f.curseLabel=font(f,12);f.curseLabel:SetPoint("TOPLEFT",15,-344);textColor(f.curseLabel,COL.purple)
  f.cursePrev=button(f,"<",26,24,function() R.cycleCurse(-1) end);f.cursePrev:SetPoint("TOPLEFT",13,-362)
  f.curseBtn=button(f,"",237,24,function() R.cycleCurse(1) end);f.curseBtn:SetPoint("LEFT",f.cursePrev,"RIGHT",3,0)
  f.curseNext=button(f,">",26,24,function() R.cycleCurse(1) end);f.curseNext:SetPoint("LEFT",f.curseBtn,"RIGHT",3,0)
  f.preview=button(f,"",136,24,function() R.demo=not R.demo;R.render();R.refreshOptions() end);f.preview:SetPoint("TOPLEFT",331,-318)
  f.reset=button(f,"",136,24,function() R.db.x=R.defaults.x;R.db.y=R.defaults.y;R.position() end);f.reset:SetPoint("LEFT",f.preview,"RIGHT",7,0)
  f.syncBtn=button(f,"",279,24,function() R.resync();R.render() end);f.syncBtn:SetPoint("TOPLEFT",331,-362)
  f.beta=font(f,11);f.beta:SetPoint("BOTTOMLEFT",15,12);textColor(f.beta,COL.dim)
  f:SetScript("OnHide",function() if R.demo then R.demo=false;R.render() end end)
  if UISpecialFrames then tinsert(UISpecialFrames,"RaidLockOptions") end
  f:Hide()
end
function R.cycleCurse(delta)
  local index=1
  for i,c in ipairs(R.curses) do if c.id==R.db.curse then index=i;break end end
  index=(index-1+delta)%#R.curses+1
  R.selectCurse(R.curses[index].id)
end
function R.refreshOptions()
  local f=R.options;if not f then return end
  f.title:SetText("Raid Lock · "..R.L("settings"));f.note:SetText(R.L("settingsHint"))
  for k,b in pairs(f.checks) do
    local label=k=="hidden" and R.L("hide") or R.L(k)
    b.label:SetText((R.db[k] and "[x]  " or "[ ]  ")..label);textColor(b.label,R.db[k] and COL.green or COL.dim)
  end
  f.lang.label:SetText(R.L("language")..": "..(R.db.language=="auto" and R.L("auto") or R.db.language=="ru" and "Русский" or "English"))
  f.scaleLabel:SetText(R.L("scale")..": "..string.format("%.2f",R.db.scale))
  f.curseLabel:SetText(R.L("assign"));f.curseBtn.label:SetText(R.isLock and R.curseName(R.db.curse) or R.L("notLock"))
  f.preview.label:SetText(R.L("demo")..(R.demo and " [x]" or ""));f.reset.label:SetText(R.L("reset"));f.syncBtn.label:SetText(R.L("sync"));f.beta:SetText(R.version.." · "..R.L("beta"))
end
function R.toggleOptions()
  R.createOptions();local f=R.options
  if f:IsShown() then f:Hide() else R.refreshOptions();f:Show() end
end
