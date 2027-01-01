local _, R = ...
local M=R.Model
local W, RH, MAX_ROWS = 270, 21, 12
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
  if not exp or exp<0 then return "?" end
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
    return {summons={{id=c,name="Frostmage",claimedBy=b,claimName="Shadowweaver",t=now-20}},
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
local function taskLink(page,id) return function() R.openTasks(page,id) end end
local function budgetText(b)
  if not b then return "?" end
  local available=b.reported==0 and "?" or (b.reported and b.totalLocks and b.reported<b.totalLocks and "~" or "")..tostring(b.available or "?")
  return available.." / "..(b.unknown and "~" or "")..tostring(b.needed or "?")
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
local function portalText(p,now)
  if p.cd==-2 then return R.L("portalUnlearned") end
  if p.cd==nil or p.cd<0 then return "?" end
  return (not R.demo and R.inCombat() and "~" or "")..timer(p.cd,now)
end
local function utilityIcon(u) return nativeIcon(u=="imp" and "pet" or u) end
local function ownRows(model,now,compact,coord,ready,v)
  local d=R.db;local rows={};local me=coord and coord.previewMe or R.me
  local p=M.fresh(model,me,now);local mine=coord and coord.hsMine or {};local requests=coord and coord.hsRequests or {}
  local hsTip=R.L("missing")..": "..#v.missing.."\n"..R.L("hsRequestCount")..": "..#requests.."\n"..R.L("unknown")..": "..#v.unknown
  if ready and ready.active and d.showReadiness then
    local issues=ready.issues or {}
    add(rows,R.L(readyReason(ready)),tostring(#issues),COL.purple,#issues==0 and COL.green or COL.gold,nativeIcon("ready"),R.L("tip_tasks"),taskLink("ready"))
    if not compact and d.readyExpand then
      for i=1,math.min(3,#issues) do local r=issues[i];add(rows,R.L(r.key),issueText(r.detail),COL.white,personalColor(r.status),r.icon,R.L(r.key),taskLink("ready")) end
      if #issues>3 then add(rows,R.L("readyIssues"),"+"..(#issues-3),COL.dim,COL.gold,nil,R.L("tip_tasks"),taskLink("ready")) end
    end
  end
  if d.showMissing or d.showUnknown or d.showReady or d.showHSCD then
    local showList={}
    if d.showMissing then
      if d.myOnlyHS and coord then for _,r in ipairs(mine) do showList[#showList+1]=r end
      else
        local seen={};for _,r in ipairs(v.missing) do showList[#showList+1]=r;seen[r.id]=true end
        for _,r in ipairs(requests) do if not seen[r.id] then showList[#showList+1]={id=r.id,name=r.name,class=r.class,role=r.role,requestOnly=true};seen[r.id]=true end end
        local rank={TANK=1,HEALER=2,DAMAGER=3}
        table.sort(showList,function(a,b)
          local x=rank[model.members[a.id] and model.members[a.id].role] or 4;local y=rank[model.members[b.id] and model.members[b.id].role] or 4
          if d.prioritizeRoles and x~=y then return x<y end;return a.name<b.name
        end)
      end
    end
    local count=#showList
    if d.showMissing or d.showUnknown and #v.unknown>0 then
      local detail=tostring(count)..(d.showUnknown and #v.unknown>0 and " / ?"..#v.unknown or "")
      add(rows,R.L("HSTasks"),detail,COL.purple,count>0 and COL.gold or #v.unknown>0 and COL.dim or COL.green,nativeIcon("hs"),hsTip,taskLink("assignments"))
      if not compact then
        for i=1,math.min(count,3) do local r=showList[i]
          add(rows,r.name,r.requestOnly and R.L("hsRequested") or "- HS",classColor(r.class),r.requestOnly and COL.gold or COL.red,nil,roleText(model.members[r.id]).."\n"..R.L(r.requestOnly and "hsRequestCount" or "demand"),taskLink("assignments",r.id))
        end
        if count>3 then add(rows,R.L("HSTasks"),"+"..(count-3),COL.dim,COL.gold,nil,hsTip,taskLink("assignments")) end
      end
    end
    if not compact and d.showUnknown and d.unknownExpanded then
      for _,r in ipairs(v.unknown) do add(rows,r.name,"?",classColor(r.class),COL.dim,nil,R.L("noAddon")) end
    end
    if not compact and d.showReady then
      for _,r in ipairs(v.held) do if not (d.showHSCD and r.p and r.p.hcd>now) then add(rows,r.name,"HS",classColor(r.class),COL.green,nil,R.L("ownBags")) end end
      for _,r in ipairs(v.given) do add(rows,r.name,"~ HS",classColor(r.class),COL.gold,nil,R.L("issued")) end
    end
    if d.showHSCD then
      if compact then if #v.cooldowns>0 then add(rows,"HS "..R.L("cd"),tostring(#v.cooldowns),COL.purple,COL.gold,nativeIcon("hs"),R.L("tip_showHSCD"),taskLink("assignments")) end
      else for _,r in ipairs(v.cooldowns) do add(rows,r.name,timer(r.p.hcd,now),classColor(r.class),COL.gold,nativeIcon("hs"),R.L("ownBags")) end end
    end
  end
  if d.showSS then
    local ownPlan
    for _,q in ipairs(coord and coord.ssPlans or {}) do if q.id==me then ownPlan=q;break end end
    local restricted=not R.demo and R.auraRestricted()
    local earliest=v.ss[1];for _,r in ipairs(v.ss) do if r.aura.expires<(earliest and earliest.aura.expires or math.huge) then earliest=r end end
    if compact then
      local label=earliest and ((earliest.stale or restricted) and "~" or "")..timer(earliest.aura.expires,now) or "?"
      add(rows,"SS",label,COL.purple,earliest and COL.purple or COL.dim,nativeIcon("ss"),R.L("tip_showSS"),taskLink("assignments"))
    else
      -- Active targets, not a duplicate plan ledger. Preserve name and timer.
      for i=1,math.min(3,#v.ss) do local r=v.ss[i];local a=r.aura;local caster=a.source and model.members[a.source]
        add(rows,"SS: "..r.name,((r.stale or restricted) and "~" or "")..timer(a.expires,now),classColor(r.class),a.expires-now<120 and COL.gold or COL.purple,nativeIcon("ss"),R.L(a.direct and "visible" or "observed")..(caster and "\n"..caster.name or ""),taskLink("assignments",r.id))
      end
      if #v.ss>3 then add(rows,"SS","+"..(#v.ss-3),COL.dim,COL.purple,nativeIcon("ss"),R.L("tip_showSS"),taskLink("assignments")) end
      if #v.ss==0 then add(rows,"SS","?",COL.purple,COL.dim,nativeIcon("ss"),R.L(restricted and "noSSRestricted" or "noSS"),taskLink("assignments")) end
      if d.showSSPlans and ownPlan and (ownPlan.status=="missing" or ownPlan.status=="unknown") then
        local tip=ssPlanText(ownPlan,now)..(ownPlan.backup and "\n"..R.L("taskSSBackup")..": "..ownPlan.backup.name or "")
        local right=ownPlan.cd and ownPlan.cd>now and timer(ownPlan.cd,now) or ownPlan.status=="missing" and R.L("taskPending") or "?"
        add(rows,ownPlan.targetName,right,COL.purple,COL.gold,nativeIcon("ss"),tip,taskLink("assignments",ownPlan.target))
      end
    end
  end
  if d.showSSPlans and not d.showSS then
    for _,q in ipairs(coord and coord.ssPlans or {}) do if q.id==me then
      add(rows,q.targetName,q.cd and q.cd>now and timer(q.cd,now) or ssPlanText(q,now),COL.purple,COL.gold,nativeIcon("ss"),ssPlanText(q,now),taskLink("assignments",q.target));break
    end end
  end
  if d.showSSCD then
    if compact then add(rows,"SS "..R.L("cd"),timer(p and p.scd,now),COL.purple,COL.gold,nativeIcon("ss"),R.L("tip_showSSCD"),taskLink("assignments"))
    else for _,r in ipairs(v.locks) do add(rows,r.name,timer(r.p and r.p.scd,now),classColor(r.class),COL.dim,nativeIcon("ss"),R.L("tip_showSSCD")) end end
  end
  if d.showCurses then
    local id=p and p.curse or (not R.demo and d.curse) or "none";local noDuty=not R.demo and d.noCurseDuty
    local conflict=(v.conflicts[id] or 0)>1
    local missing={};for k,flag in pairs(R.requiredCurseKeys) do if d[flag] and not v.conflicts[k] then missing[#missing+1]=R.curseShort(k) end end;table.sort(missing)
    local text=noDuty and R.L("utility_none") or R.curseShort(id)
    local hint=R.L("curseHint").."\n"..R.curseName(id)..(#missing>0 and "\n"..R.L("readyRequiredCurse")..": "..table.concat(missing,", ") or "")
    add(rows,R.L("assign"),(conflict or #missing>0) and "! "..text or text,COL.purple,(conflict or #missing>0) and COL.gold or COL.white,R.curseIcon(id),hint,function() R.openOptions("curses") end)
  end
  local budget=ready and ready.budget
  if d.showBudget or d.showStock and d.stockShards then
    local avail=budget and budget.personalAvailable or p and p.shards
    local need=budget and (budget.personalNeeded or budget.personalReserve)
    local available=avail and avail>=0 and tostring(avail) or "?"
    local total=d.showBudget and need and available.." / "..need or available
    local hint=R.L("tip_shardReserve")..(budget and "\n"..R.L("shardBudget")..": "..budgetText(budget) or "")
    add(rows,R.L("budgetOwn"),total,COL.purple,budget and budget.personalShort and budget.personalShort>0 and COL.red or COL.white,nativeIcon("shard"),hint,taskLink("ready"))
  end
  if d.showStock and not d.stockShards and not d.stockExpanded and (d.stockHS or d.stockSS) then
    local x={};for _,k in ipairs({"hs","ss"}) do if d[k=="hs" and "stockHS" or "stockSS"] then x[#x+1]=p and p[k]>=0 and tostring(p[k]) or "?" end end
    add(rows,R.L("stockShort"),table.concat(x," / "),COL.purple,COL.white,nativeIcon("hs"),R.L("stockHint"),taskLink("ready"))
  end
  if d.showStock and d.stockExpanded and not compact then
    for _,r in ipairs(v.locks) do
      local counts={}
      for _,k in ipairs({"shards","hs","ss"}) do if d[k=="shards" and "stockShards" or k=="hs" and "stockHS" or "stockSS"] then counts[#counts+1]=r.p and r.p[k]>=0 and tostring(r.p[k]) or "?" end end
      add(rows,r.name,table.concat(counts," / "),classColor(r.class),COL.white,nil,R.L("stockHint"),taskLink("ready"))
    end
  end
  if d.showSummons and coord and #(coord.summons or {})>0 then
    local work=0;for _,r in ipairs(coord.summons) do if r.claimedBy==me or not r.claimedBy then work=work+1 end end
    add(rows,R.L("summonQueue"),work.." / "..#coord.summons,COL.purple,COL.gold,nativeIcon("summon"),R.L("tip_tasks"),taskLink("summons"))
  end
  if d.showPortal and coord then for _,r in ipairs(coord.portals or {}) do if r.assigned and (r.id==me or #(coord.summons or {})>0) then
    add(rows,R.L("showPortal"),portalText(r,now),COL.purple,r.cd==0 and COL.green or COL.gold,nativeIcon("portal"),r.name.."\n"..R.L("tip_showPortal"),taskLink("utility"));break
  end end end
  if d.showUtility and coord then for _,r in ipairs(coord.utilities or {}) do if r.id==me then
    add(rows,R.L("utility_"..r.utility),r.mark>0 and tostring(r.mark) or "-",COL.purple,COL.white,utilityIcon(r.utility),R.L("tip_taskUtility"),taskLink("utility"));break
  end end end
  if d.showSessionStats and not compact and ready and ready.stats then add(rows,R.L("sessionStats"),"+"..ready.stats.gained.." / -"..ready.stats.spent,COL.purple,COL.dim,nativeIcon("stats"),R.L("tip_tasks"),taskLink("ready")) end
  return rows,v
end
function R.makeRows(model,now,compact,coord,ready)
  local v=M.view(model,now);local d=R.db;local rows={}
  if coord==nil then coord=coordView(model,now) end
  if ready==nil then ready=readyView(model,now,coord) end
  if d.showMyTasks and (R.isLock or R.demo) then return ownRows(model,now,compact,coord,ready,v) end
  if d.showMissing or d.showReady or d.showUnknown or d.showHSCD then
    local has=#v.held+#v.given
    local total=string.format("%d/%d",has,v.count)
    if #v.given>0 then total="~"..total end
    if compact and d.showUnknown and #v.unknown>0 then total=total.."  ?"..#v.unknown end
    local hsTip=R.L("countHint").."\n"..R.L("unknown")..": "..#v.unknown
    add(rows,R.L("missing")..": "..#v.missing,total,COL.purple,COL.dim,nativeIcon("hs"),hsTip,compact and taskLink("assignments") or nil)
    if compact then rows[#rows].tileText=tostring(#v.missing)..(d.showUnknown and #v.unknown>0 and " / ?"..#v.unknown or "");rows[#rows].rightColor=#v.missing>0 and COL.red or COL.green end
    if d.showMissing and not compact then
      for _,r in ipairs(v.missing) do add(rows,r.name,"- HS",classColor(r.class),COL.red,nil,R.L("demand").."\n"..R.L("ownBags")) end
      if #v.missing==0 and #v.unknown==0 and #v.given==0 then add(rows,R.L("allSet"),"",COL.green) end
    end
    if d.showReady and not compact then
      for _,r in ipairs(v.held) do
        if not (d.showHSCD and r.p and r.p.hcd>now) then add(rows,r.name,R.L("held"),classColor(r.class),COL.green,nil,R.L("ownBags")) end
      end
      for _,r in ipairs(v.given) do add(rows,r.name,"~ HS",classColor(r.class),COL.gold,nil,R.L("issued")) end
    end
    if d.showHSCD then
      if compact then
        local nextCD;for _,r in ipairs(v.cooldowns) do if not nextCD or r.p.hcd<nextCD then nextCD=r.p.hcd end end
        if nextCD then add(rows,"HS "..R.L("cd"),#v.cooldowns.."  "..timer(nextCD,now),COL.purple,COL.gold,nativeIcon("hs"),R.L("showHSCD")) end
      else
        for _,r in ipairs(v.cooldowns) do add(rows,r.name,timer(r.p.hcd,now),classColor(r.class),COL.gold,nativeIcon("hs"),R.L("ownBags")) end
      end
    end
    if d.showUnknown and #v.unknown>0 and not compact then
      add(rows,R.L("unknown"),tostring(#v.unknown)..(d.unknownExpanded and "  -" or "  +"),COL.dim,COL.dim,nil,R.L("noAddon"),function() prefToggle("unknownExpanded") end)
      if d.unknownExpanded then for _,r in ipairs(v.unknown) do add(rows,r.name,"?",classColor(r.class),COL.dim,nil,R.L("noAddon")) end end
    end
  end
  if d.showSS then
    local ssSummary=tostring(#v.ss)
    if compact then
      local earliest;for _,r in ipairs(v.ss) do if r.aura and (not earliest or r.aura.expires<earliest) then earliest=r.aura.expires end end
      if earliest then ssSummary=ssSummary.."  "..timer(earliest,now) end
      local stale=not R.demo and R.auraRestricted();for _,r in ipairs(v.ss) do stale=stale or r.stale end
      if stale then ssSummary="~"..ssSummary end
    end
    add(rows,R.L("ss"),ssSummary,COL.purple,COL.dim,nativeIcon("ss"),nil,compact and taskLink("assignments") or nil)
    if not compact then for _,r in ipairs(v.ss) do
      local a=r.aura;local dirty=r.stale or not R.demo and R.auraRestricted()
      local caster=a.source and model.members[a.source]
      local tip=R.L(a.direct and "visible" or "observed")..(caster and "\n"..R.L("source")..": "..caster.name or "")
      if dirty then tip=tip.."\n"..R.L("stale") end
      add(rows,r.name,(dirty and "~" or "")..timer(a.expires,now),classColor(r.class),a.expires-now<120 and COL.gold or COL.purple,nil,tip)
    end
    if #v.ss==0 then add(rows,R.L(not R.demo and R.auraRestricted() and "noSSRestricted" or "noSS"),"",COL.dim) end end
  end
  if d.showSSCD then
    if compact then
      local count,earliest=0,nil;for _,r in ipairs(v.locks) do if r.p and r.p.scd>now then count=count+1;if not earliest or r.p.scd<earliest then earliest=r.p.scd end end end
      if earliest then add(rows,"SS "..R.L("cd"),count.."  "..timer(earliest,now),COL.purple,COL.gold,nativeIcon("ss"),R.L("showSSCD")) end
    else
      add(rows,"SS "..R.L("cd"),"",COL.purple,COL.dim,nativeIcon("ss"))
      for _,r in ipairs(v.locks) do add(rows,r.name,timer(r.p and r.p.scd,now),classColor(r.class),COL.dim,nil,R.L("ownBags")) end
    end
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
    add(rows,R.L("stockShort"),table.concat(totals," / "),COL.purple,COL.white,nativeIcon("shard"),table.concat(labels," / ").."\n"..R.L("stockHint"),function() if not compact then prefToggle("stockExpanded") else R.openTasks("ready") end end)
    if compact then local short=table.concat(totals,"/");rows[#rows].tileText=#short>10 and totals[1] or short end
    if d.stockExpanded and not compact then
      for _,r in ipairs(v.locks) do
        local x={};for _,k in ipairs(stockKeys) do x[#x+1]=r.p and r.p[k]>=0 and tostring(r.p[k]) or "?" end
        add(rows,r.name,table.concat(x," / "),classColor(r.class),COL.white)
      end
    end
  end
  if d.showCurses then
    local conflicts=0;for _,n in pairs(v.conflicts) do if n>1 then conflicts=conflicts+1 end end
    add(rows,R.L("curses"),compact and (conflicts>0 and "! "..conflicts or tostring(v.lockReports)) or d.curseExpanded and "-" or "+",COL.purple,conflicts>0 and COL.gold or COL.dim,nativeIcon("curse"),R.L("curseHint"),compact and function() R.openOptions("curses") end or function() prefToggle("curseExpanded") end)
    if d.curseExpanded and not compact then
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
  if coord then
    if d.showSummons then
      local count=#(coord.summons or {})
      if count>0 then add(rows,R.L("summonQueue"),tostring(count),COL.purple,COL.gold,nativeIcon("summon"),R.L("tip_tasks"),taskLink("summons")) end
    end
    if d.showMissing and #(coord.hsRequests or {})>0 then
      add(rows,R.L("hsRequests"),tostring(#coord.hsRequests),COL.purple,COL.gold,nativeIcon("hs"),R.L("hsRequestCount"),taskLink("assignments"))
    end
    if d.showHSAssignments then
      local mine=#(coord.hsMine or {});local groups=#(coord.hsMissingGroups or {})
      if mine>0 or groups>0 or coord.hsConflict then
        local detail=(coord.hsConflict and "! " or "")..tostring(mine).." / "..tostring(groups)
        add(rows,R.L("hsAssignments"),detail,COL.purple,coord.hsConflict and COL.gold or COL.dim,nativeIcon("hs"),R.L("tip_taskHSGroup"),taskLink("assignments"))
      end
    end
    if d.showSSPlans and #(coord.ssPlans or {})>0 then
      local count,conflicts=#coord.ssPlans,0;for _,p in ipairs(coord.ssPlans) do if p.conflict then conflicts=conflicts+1 end end
      add(rows,R.L("ssPlans"),(conflicts>0 and "! " or "")..tostring(count),COL.purple,conflicts>0 and COL.gold or COL.dim,nativeIcon("ss"),R.L("tip_taskSSPlan"),taskLink("assignments"))
    end
  end
  if coord and d.showPortal then
    for _,r in ipairs(coord.portals or {}) do if r.assigned then add(rows,R.L("showPortal"),portalText(r,now),COL.purple,COL.gold,nativeIcon("portal"),r.name,taskLink("utility")) end end
  end
  if ready then
    local issues=ready.issues or {};local budget=ready.budget
    if d.showReadiness and ready.active then
      add(rows,R.L(readyReason(ready)),tostring(#issues),COL.purple,#issues==0 and COL.green or COL.gold,nativeIcon("ready"),(#issues==0 and R.L("readyClear") or R.L("readyIssues")).."\n"..R.L("tip_tasks"),taskLink("ready"))
      if not compact then
        for _,i in ipairs(issues) do add(rows,R.L(i.key),issueText(i.detail),COL.white,personalColor(i.status),i.icon,R.L(i.key).."\n"..issueText(i.detail),taskLink("ready")) end
      end
    end
    if d.showBudget and budget then
      add(rows,R.L("shardBudget"),budgetText(budget),COL.purple,budget.short and budget.short>0 and COL.red or budget.unknown and COL.gold or COL.green,nativeIcon("shard"),R.L("tip_shardReserve"),taskLink("ready"))
    end
    if d.showPet and not compact and d.showReadiness and ready.active then
      for _,p in ipairs(ready.personal or {}) do if p.status=="ready" then add(rows,R.L(p.key),issueText(p.detail),COL.white,personalColor(p.status),p.icon,R.L(p.key).."\n"..issueText(p.detail),taskLink("ready")) end end
    end
    if d.showSessionStats and not compact and ready.stats then
      local st=ready.stats;add(rows,R.L("sessionStats"),"+"..tostring(st.gained or 0).." / -"..tostring(st.spent or 0),COL.purple,COL.dim,nativeIcon("stats"),R.L("tip_tasks"),taskLink("ready"))
    end
  end
  -- Readiness is highest-priority during an active check; bring its status and
  -- actionable issues into the initially visible area, rather than below stock.
  if ready and ready.active and d.showReadiness then
    local at
    for i,r in ipairs(rows) do if r.ico==nativeIcon("ready") and r.left==R.L(readyReason(ready)) then at=i;break end end
    if at and at>1 then
      local count=1+(compact and 0 or #(ready.issues or {}));local block={}
      for _=1,count do block[#block+1]=table.remove(rows,at) end
      for i=#block,1,-1 do table.insert(rows,1,block[i]) end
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
-- Visibility preference = automatic; a user's explicit show/hide is only an
-- in-memory override for the current actual group context, not a saved flag.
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
  if R.manualHUD==false then return false,"hudManualHidden" end
  return automatic,reason
end
local function hudStatus()
  if R.demo then return "preview" end
  local _,why=R.hudAllowed();return why
end
function R.hideHUD()
  visibilityContext();R.demo=false;R.manualHUD=false;R.render()
  if R.refreshOptions then R.refreshOptions() end
end
function R.toggleHUD()
  if not R.db then return end
  local allowed,why=R.hudAllowed()
  if R.demo or allowed then R.hideHUD()
  elseif why=="hudNonWarlock" then R.openOptions("display")
  else
    R.manualHUD=true;R.render()
    if R.refreshOptions then R.refreshOptions() end
  end
end
function R.resetAutomaticHUD()
  visibilityContext();R.manualHUD=nil;R.demo=false;R.render();if R.refreshOptions then R.refreshOptions() end
end
function R.resetHUD()
  if not R.db then return end
  R.db.x=R.defaults.x;R.db.y=R.defaults.y
  R.position();R.render()
  if R.refreshOptions then R.refreshOptions() end
end
function R.createHUD()
  if R.hud then return end
  local f=CreateFrame("Frame","RaidLockHUD",UIParent,"BackdropTemplate");R.hud=f;bg(f)
  f:SetSize(W,48);f:SetFrameStrata("MEDIUM"); f:SetMovable(true);f:SetClampedToScreen(true);f:EnableMouse(true)
  local header=CreateFrame("Button",nil,f);header:SetPoint("TOPLEFT",5,-3);header:SetPoint("TOPRIGHT",-78,-3);header:SetHeight(22)
  header:RegisterForDrag("LeftButton");header:RegisterForClicks("LeftButtonUp","RightButtonUp")
  header:SetScript("OnDragStart",function() if not R.db.locked then f:StartMoving() end end)
  header:SetScript("OnDragStop",function() f:StopMovingOrSizing();R.savePosition() end)
  header:SetScript("OnClick",function(_,b) if b=="RightButton" then R.toggleOptions() end end)
  local title=font(header,13);title:SetPoint("LEFT",2,0);title:SetText("Raid Lock");textColor(title,COL.purple)
  f.sync=font(header,11);f.sync:SetPoint("RIGHT",-5,0);f.sync:SetJustifyH("RIGHT")
  header:SetScript("OnEnter",function(self) tooltip(self,R.L("peer").."\n"..(R.chatLocked() and R.L("paused") or R.L("syncOn")).."\n"..R.L("tip_hudHeader")) end)
  header:SetScript("OnLeave",function() if GameTooltip then GameTooltip:Hide() end end)
  f.taskBtn=button(f,"",23,20,function() R.openTasks() end);f.taskBtn:SetPoint("TOPRIGHT",-51,-4);f.taskBtn.tipKey="tip_tasks"
  local taskIcon=f.taskBtn:CreateTexture(nil,"ARTWORK");taskIcon:SetSize(18,18);taskIcon:SetPoint("CENTER");taskIcon:SetTexture(nativeIcon("summon"));taskIcon:SetTexCoord(.06,.94,.06,.94);f.taskBtn.icon=taskIcon
  f.gear=button(f,"...",23,20,function() R.toggleOptions() end);f.gear:SetPoint("TOPRIGHT",-26,-4);f.gear.tipKey="tip_settings"
  f.hideBtn=button(f,"X",20,20,R.hideHUD);f.hideBtn:SetPoint("TOPRIGHT",-4,-4);f.hideBtn.tipKey="tip_toggleHUD"
  local line=f:CreateTexture(nil,"ARTWORK");line:SetColorTexture(.3,.25,.4,.7);line:SetPoint("TOPLEFT",5,-27);line:SetPoint("TOPRIGHT",-5,-27);line:SetHeight(1)
  local scroll=CreateFrame("ScrollFrame",nil,f);f.scroll=scroll;scroll:SetPoint("TOPLEFT",5,-30);scroll:SetPoint("BOTTOMRIGHT",-5,5)
  local child=CreateFrame("Frame",nil,scroll);child:SetSize(W-10,1);scroll:SetScrollChild(child);f.child=child;f.rows={}
  scroll:EnableMouseWheel(true);scroll:SetScript("OnMouseWheel",function(self,d)
    local max=math.max(0,child:GetHeight()-self:GetHeight())
    self:SetVerticalScroll(math.max(0,math.min(max,self:GetVerticalScroll()-d*RH*2)))
  end)
  local panel=CreateFrame("Frame",nil,f);f.compactPanel=panel;panel:SetPoint("TOPLEFT",5,-30);panel:SetPoint("BOTTOMRIGHT",-5,5);f.tiles={};f.tilePage=1;panel:Hide()
  panel:EnableMouseWheel(true);panel:SetScript("OnMouseWheel",function(_,d)
    local count=f.tilePages or 1;if count>1 then f.tilePage=((f.tilePage-1-d)%count)+1;R.render() end
  end)
  R.position(); f:Hide()
end
local TILEW,TILEH=52,45
local function tile(parent)
  local b=CreateFrame("Button",nil,parent,"BackdropTemplate");b:SetSize(TILEW-4,TILEH-3);bg(b,.5)
  b.icon=b:CreateTexture(nil,"ARTWORK");b.icon:SetSize(22,22);b.icon:SetPoint("TOP",0,-3);b.icon:SetTexCoord(.07,.93,.07,.93)
  b.label=font(b,10);b.label:SetPoint("TOPLEFT",1,-25);b.label:SetPoint("BOTTOMRIGHT",-1,2);b.label:SetJustifyH("CENTER");b.label:SetWordWrap(false)
  b:SetScript("OnEnter",function(self) buttonBorder(self,true);tooltip(self,self.tip) end)
  b:SetScript("OnLeave",function(self) buttonBorder(self,false);if GameTooltip then GameTooltip:Hide() end end)
  b:SetScript("OnClick",function(self) if self.action then self.action() end end)
  return b
end
local function renderTiles(f,view)
  local per=#view>10 and 9 or 10;local pages=math.max(1,math.ceil(#view/per));f.tilePages=pages
  f.tilePage=math.max(1,math.min(pages,f.tilePage or 1));local visible={}
  for i=(f.tilePage-1)*per+1,math.min(f.tilePage*per,#view) do visible[#visible+1]=view[i] end
  if pages>1 then visible[#visible+1]={left=R.L("taskOpen"),right=string.format("%d/%d >",f.tilePage,pages),ico=nil,tip=R.L("tip_compactHUD"),action=function() f.tilePage=f.tilePage%pages+1;R.render() end} end
  for i,r in ipairs(visible) do
    local b=f.tiles[i] or tile(f.compactPanel);f.tiles[i]=b
    b:ClearAllPoints();b:SetPoint("TOPLEFT",((i-1)%5)*TILEW+2,-math.floor((i-1)/5)*TILEH)
    local summary=r.tileText or (r.right or ""):gsub("  +"," ")
    b.label:SetText(summary);textColor(b.label,r.rightColor or COL.white)
    if r.ico then b.icon:SetTexture(r.ico);b.icon:Show() else b.icon:Hide() end
    b.tip=(r.left or "")..((r.right or "")~="" and ": "..r.right or "")..(r.tip and "\n"..r.tip or "");b.action=r.action;b:Show()
  end
  for i=#visible+1,#f.tiles do f.tiles[i]:Hide() end
  f.scroll:Hide();f.compactPanel:Show();f:SetHeight(35+math.max(1,math.ceil(#visible/5))*TILEH)
end
function R.render()
  if not R.hud or not R.db then return end
  local f=R.hud;local d=R.db
  local allowed=R.hudAllowed()
  if not R.demo and not allowed and not (R.tasks and R.tasks:IsShown()) then
    f:Hide();if R.refreshHUDStatus then R.refreshHUDStatus() end;return
  end
  local model=R.demo and R.previewModel() or R.model
  local now=R.now();local coord=coordView(model,now);local ready=readyView(model,now,coord)
  if R.tasks and R.tasks:IsShown() then R.refreshTasks(model,now,coord,ready) end
  if not R.demo and not allowed then
    f:Hide();if R.refreshHUDStatus then R.refreshHUDStatus() end;return
  end
  local combat=not R.demo and (R.inCombat and R.inCombat() or R.safe(InCombatLockdown)==true)
  local expand=ready and ready.active and d.showReadiness and d.readyExpand and R.hudAutomatic()
  local compact=combat and d.compactCombat and not expand
  f.compact=not not compact
  local view,v=R.makeRows(model,now,compact,coord,ready)
  f.sync:SetText(R.demo and R.L("preview") or string.format("%d/%d%s",v.lockReports,v.lockCount,R.chatLocked() and "  ~" or ""))
  textColor(f.sync,R.chatLocked() and COL.gold or COL.green)
  if compact then
    renderTiles(f,view);f:Show();if R.refreshHUDStatus then R.refreshHUDStatus() end;return
  end
  f.compactPanel:Hide();f.scroll:Show();f.tilePage=1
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
  {id="hs",key="sectionHS",iconKey="hs",checks={"showMissing","showUnknown","unknownExpanded","showReady","showHSCD","parseHSChat","myOnlyHS","prioritizeRoles"}},
  {id="ss",key="sectionSS",iconKey="ss",checks={"showSS","showSSCD"}},
  {id="stock",key="sectionStock",iconKey="shard",checks={"showStock","stockExpanded","stockShards","stockHS","stockSS"}},
  {id="curses",key="sectionCurses",iconKey="curse",checks={"showCurses","curseExpanded","noCurseDuty"}},
  {id="coord",key="sectionCoord",iconKey="summon",checks={"showSummons","showHSAssignments","showSSPlans","parseSummonChat","showPortal","showUtility"}},
  {id="ready",key="sectionReady",iconKey="ready",checks={"showReadiness","readyExpand","afterWipe","showBudget","showPet","expectSacrifice","showSessionStats"}},
  {id="display",key="sectionDisplay",checks={"showSolo","showParty","showRaid","showNonWarlock","locked","compactCombat","showMyTasks"}},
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
  f.toggle.label:SetText(R.L(shown and "hide" or "showHUD"))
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
  bg(f);f:SetSize(660,500);f:SetPoint("CENTER");f:SetFrameStrata("DIALOG");f:SetMovable(true);f:SetClampedToScreen(true);f:EnableMouse(true)
  local drag=CreateFrame("Frame",nil,f);drag:SetPoint("TOPLEFT",7,-4);drag:SetPoint("TOPRIGHT",-40,-4);drag:SetHeight(29)
  drag:EnableMouse(true);drag:RegisterForDrag("LeftButton");drag:SetScript("OnDragStart",function() f:StartMoving() end);drag:SetScript("OnDragStop",function() f:StopMovingOrSizing() end)
  f.title=font(drag,16);f.title:SetPoint("LEFT",5,0);textColor(f.title,COL.purple)
  f.close=button(f,"X",25,25,function() f:Hide() end);f.close:SetPoint("TOPRIGHT",-7,-7);f.close.tipKey="tip_close"
  f.note=font(f,11);f.note:SetPoint("TOPLEFT",14,-38);f.note:SetPoint("TOPRIGHT",-14,-38);textColor(f.note,COL.dim)
  f.checks={};f.pages={};f.tabs={};f.curseButtons={};f.selected="hs"
  for i,s in ipairs(sections) do
    local id=s.id
    local tab=button(f,"",162,32,function() R.selectOptionSection(id) end);tab:SetPoint("TOPLEFT",14,-64-(i-1)*38)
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
  end);f.lang:SetPoint("TOPLEFT",12,-253);f.lang.tipKey="tip_language";f.lang.label:SetJustifyH("LEFT");f.lang.label:SetPoint("TOPLEFT",8,-1)
  f.scaleLabel=font(p,12);f.scaleLabel:SetPoint("TOPLEFT",16,-290)
  f.scaleMinus=button(p,"-",30,27,function() R.db.scale=math.max(.65,R.db.scale-.1);R.position();R.render();R.refreshOptions() end);f.scaleMinus:SetPoint("TOPRIGHT",-48,-284);f.scaleMinus.tipKey="tip_scale"
  f.scalePlus=button(p,"+",30,27,function() R.db.scale=math.min(1.6,R.db.scale+.1);R.position();R.render();R.refreshOptions() end);f.scalePlus:SetPoint("TOPRIGHT",-12,-284);f.scalePlus.tipKey="tip_scale"
  f.reset=button(p,"",214,27,R.resetHUD);f.reset:SetPoint("TOPLEFT",12,-315);f.reset.tipKey="tip_reset"
  f.minimapReset=button(p,"",214,27,function() R.db.minimapAngle=R.defaults.minimapAngle;R.positionMinimap() end);f.minimapReset:SetPoint("TOPLEFT",234,-315);f.minimapReset.tipKey="tip_minimapReset"
  f.autoVisibility=button(p,"",436,27,R.resetAutomaticHUD);f.autoVisibility:SetPoint("TOPLEFT",12,-347);f.autoVisibility.tipKey="tip_useAutoVisibility"

  p=f.pages.curses
  f.curseLabel=font(p,12);f.curseLabel:SetPoint("TOPLEFT",12,-133);f.curseLabel:SetPoint("TOPRIGHT",-12,-133);f.curseLabel:SetWordWrap(false);textColor(f.curseLabel,COL.purple)
  local i=0
  for _,entry in ipairs(R.curses) do
    if entry.id=="none" or entry.exclusive then
      local id=entry.id;local b=button(p,"",214,35,function() R.selectCurse(id) end)
      b:SetPoint("TOPLEFT",12+(i%2)*222,-153-math.floor(i/2)*39)
      addIcon(b,id~="none" and R.curseIcon(id) or nil,22);b.label:SetWordWrap(true)
      if id=="none" then b.label:ClearAllPoints();b.label:SetPoint("TOPLEFT",8,-1);b.label:SetPoint("BOTTOMRIGHT",-6,1) end
      f.curseButtons[id]=b;i=i+1
    end
  end
  f.requireTitle=font(p,11);f.requireTitle:SetPoint("TOPLEFT",12,-275);textColor(f.requireTitle,COL.purple)
  f.requireButtons={};local j=0
  for _,c in ipairs(R.curses) do if c.exclusive then
    local id,key=c.id,R.requiredCurseKeys[c.id]
    local b=button(p,"",140,26,function() toggleSetting(key) end);b:SetPoint("TOPLEFT",12+(j%3)*148,-294-math.floor(j/3)*31)
    addIcon(b,R.curseIcon(id),16);b.tipKey="tip_requiredCurses";f.requireButtons[id]=b;j=j+1
  end end
  p=f.pages.coord
  f.tasksBtn=button(p,"",436,34,function() f:Hide();R.openTasks() end);f.tasksBtn:SetPoint("TOPLEFT",12,-231);f.tasksBtn.tipKey="tip_tasks";addIcon(f.tasksBtn,nativeIcon("summon"),23)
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
  f.audit.label:SetText(R.L("iconAudit"));f.tasksBtn.label:SetText(R.L("tasks"));f.autoVisibility.label:SetText(R.L("useAutoVisibility"))
  f.reserve.label:SetText(R.L("shardReserve")..": "..tostring(R.db.shardReserve or 0))
  f.pet.label:SetText(R.L("expectPet")..": "..R.L("pet_"..(R.db.expectPet or "any")))
  f.imbue.label:SetText(R.L("expectImbue")..": "..R.L("imbue_"..(R.db.expectImbue or "none")))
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

-- Planning cockpit. Each tab has a different small job, but shares the same
-- selected character. All mutations are explicit clicks on the live roster.
local taskTabs={{id="assignments",key="HSTasks",icon="hs"},{id="summons",key="summonQueue",icon="summon"},{id="utility",key="taskUtilityTab",icon="pet"},{id="ready",key="sectionReady",icon="ready"}}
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
local function chooseHS(delta)
  local f=R.tasks;if not f then return end
  local mode=visibilityContext();local max=mode=="raid" and 8 or 1
  local group=(f.myHSGroup or 0)+delta;group=group%(max+1)
  taskAction("setHSGroup",group,true)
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
  bg(f);f:SetSize(540,444);f:SetPoint("CENTER");f:SetFrameStrata("DIALOG");f:SetMovable(true);f:SetClampedToScreen(true);f:EnableMouse(true)
  local drag=CreateFrame("Frame",nil,f);drag:SetPoint("TOPLEFT",8,-4);drag:SetPoint("TOPRIGHT",-40,-4);drag:SetHeight(29);drag:EnableMouse(true);drag:RegisterForDrag("LeftButton")
  drag:SetScript("OnDragStart",function() f:StartMoving() end);drag:SetScript("OnDragStop",function() f:StopMovingOrSizing() end)
  f.title=font(drag,16);f.title:SetPoint("LEFT",4,0);textColor(f.title,COL.purple)
  f.close=button(f,"X",25,25,function() f:Hide() end);f.close:SetPoint("TOPRIGHT",-7,-7);f.close.tipKey="tip_close"
  f.tabs={};f.pages={};f.selected="assignments";f.targets={};f.buttons={}
  for i,tab in ipairs(taskTabs) do
    local id=tab.id;local b=button(f,"",126,32,function() R.selectTaskPage(id) end);b:SetPoint("TOPLEFT",10+(i-1)*132,-40);addIcon(b,nativeIcon(tab.icon),18);b.label:SetWordWrap(true);b.tipKey="tip_taskTabs";f.tabs[id]=b
    local p=CreateFrame("Frame",nil,f,"BackdropTemplate");bg(p,.34);p:SetPoint("TOPLEFT",10,-80);p:SetSize(520,329);p:Hide();f.pages[id]=p
  end
  local p=f.pages.summons;p.targetControl=createTargetControl(p,-8)
  for i,key in ipairs({"taskRequest","taskClaim","taskInvite","taskRelease","taskDone","taskCancel"}) do
    local op=({taskRequest="request",taskClaim="claim",taskInvite="invite",taskRelease="release",taskDone="complete",taskCancel="cancel"})[key]
    local b=taskButton(p,key,80,8+(i-1)*85,-43,function() taskAction(op,f.target,op~="request" and op~="cancel") end);b.label:SetWordWrap(true);f.buttons[key]=b
  end
  taskScroll(p,-80)
  p=f.pages.assignments;p.targetControl=createTargetControl(p,-8)
  f.hsGroup=taskButton(p,"taskGroups",176,8,-43,function() taskAction("setHSGroup",0,true) end);f.hsGroup.tipKey="tip_taskGroups"
  f.groupButtons={}
  for g=1,8 do local group=g
    local b=button(p,tostring(g),36,28,function() taskAction("toggleHSGroup",group,true) end);b:SetPoint("TOPLEFT",192+(g-1)*39,-43);b.tipKey="tip_taskGroups";f.groupButtons[g]=b
  end
  f.buttons.taskSSPlan=taskButton(p,"taskSSPlan",248,8,-77,function() taskAction("setSSTarget",f.target,true) end)
  f.buttons.taskClearSS=taskButton(p,"taskClearSS",248,264,-77,function() taskAction("setSSTarget",nil,true) end)
  for i,key in ipairs({"taskHSRequest","taskHSClaim","taskHSRelease","taskHSDone","taskHSCancel"}) do
    local op=({taskHSRequest="requestHS",taskHSClaim="claimHS",taskHSRelease="releaseHS",taskHSDone="completeHS",taskHSCancel="cancelHS"})[key]
    local b=taskButton(p,key,96,8+(i-1)*102,-111,function() taskAction(op,f.target,op~="requestHS" and op~="cancelHS") end);b.label:SetWordWrap(true);f.buttons[key]=b
  end
  taskScroll(p,-147)
  p=f.pages.utility
  f.portalBtn=taskButton(p,"taskPortalProvider",504,8,-8,function() taskAction("togglePortal",nil,true) end);addIcon(f.portalBtn,nativeIcon("portal"),20)
  f.utilityBtn=taskButton(p,"taskUtility",330,8,-43,function() taskAction("cycleUtility",nil,true) end)
  f.markBtn=taskButton(p,"taskMark",166,346,-43,function() taskAction("cycleMark",nil,true) end)
  taskScroll(p,-80)
  p=f.pages.ready
  f.scanReady=taskButton(p,"taskScanReady",504,8,-8,function() if not R.demo and R.isLock and R.db.showReadiness and R.Ready and R.Ready.startCheck then R.Ready.startCheck(30,true);R.render() end end);taskScroll(p,-44)
  f.roster=CreateFrame("Frame",nil,f,"BackdropTemplate");bg(f.roster,.98);f.roster:SetPoint("TOPLEFT",10,-80);f.roster:SetSize(520,329)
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
  local hs,hclaim
  if coord then for _,s in ipairs(coord.hsRequests or {}) do if s.id==f.target then hs=s;hclaim=s.claimedBy;break end end end
  local canRequest=allowed and selected and (R.isLock or selected.id==R.me)
  local enabled={taskRequest=canRequest and not queue,taskClaim=lock and queue and not claim,taskInvite=lock and queue and claim==R.me and not invited,
    taskRelease=lock and queue and claim==R.me,taskDone=lock and queue and (not claim or claim==R.me),taskCancel=allowed and queue and (f.target==R.me or lock and (not claim or claim==R.me)),
    taskSSPlan=lock and selected,taskClearSS=lock and coord.mySSTarget~=nil,
    taskHSRequest=canRequest and not hs,taskHSClaim=lock and hs and not hclaim,taskHSRelease=lock and hs and hclaim==R.me,
    taskHSDone=lock and hs and (not hclaim or hclaim==R.me),taskHSCancel=allowed and hs and (f.target==R.me or lock and (not hclaim or hclaim==R.me))}
  for key,b in pairs(f.buttons) do
    b.label:SetText(R.L(key));b:SetEnabled(not not enabled[key]);textColor(b.label,enabled[key] and COL.white or COL.dim)
  end
  f.myHSGroup=coord and coord.myHSGroup or 0
  local mask=coord and coord.myHSMask or 0
  f.hsGroup.label:SetText(R.L("taskGroups")..": "..(mask==0 and R.L("taskAllShort") or table.concat(R.Coord.groups(mask),",")))
  f.hsGroup.selected=mask==0;buttonBorder(f.hsGroup,false);textColor(f.hsGroup.label,lock and COL.white or COL.dim);f.hsGroup:SetEnabled(not not lock)
  for g,b in ipairs(f.groupButtons) do
    b.selected=R.Coord.hasGroup(mask,g);buttonBorder(b,false);b:SetEnabled(not not (lock and (mode=="raid" or g==1)));textColor(b.label,b.selected and COL.green or COL.dim)
  end
  f.portalBtn.label:SetText((coord and coord.myPortal and "[x] " or "[ ] ")..R.L("taskPortalProvider"));f.portalBtn:SetEnabled(not not lock)
  f.utilityBtn.label:SetText(R.L("taskUtility")..": "..R.L("utility_"..(coord and coord.myUtility or "none")));f.utilityBtn:SetEnabled(not not lock)
  f.markBtn.label:SetText(R.L("taskMark")..": "..tostring(coord and coord.myMark or 0));f.markBtn:SetEnabled(not not lock)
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
      local status=q.claimedBy and (q.claimName or "?") or R.L("taskOpen")
      if q.claimedBy==R.me then status=R.L("taskMine") end
      if q.evidence=="pending" then status=R.L("taskInviteObserved").." "..timer(q.inviteExpires,now)
      elseif q.evidence=="ended" then status=R.L("taskInviteEnded")
      elseif q.invited then status=R.L("taskInvited")..": "..status end
      add(r,q.name,status,classColor(q.class),q.claimedBy and COL.green or COL.gold,nativeIcon("summon"),q.name.."\n"..status,select(q.id))
    end
  end
  if #r==0 then add(r,R.L("taskNoQueue"),"",COL.dim) end
  fillTasks(f.pages.summons,r)
  r={}
  if coord then
    add(r,R.L("hsAssignments"),"",COL.purple,COL.dim,nativeIcon("hs"))
    for _,p in ipairs(coord.hsClaims or {}) do
      local gs=p.groups or (p.group>0 and {p.group} or {})
      local group=#gs>0 and R.L("taskGroups").." "..table.concat(gs,", ") or R.L("taskAllGroups")
      add(r,p.name,(p.conflict and "! " or "")..group,COL.white,p.conflict and COL.gold or COL.dim,nil,group)
    end
    if #(coord.hsMissingGroups or {})>0 then add(r,R.L("taskUnassigned"),table.concat(coord.hsMissingGroups,", "),COL.dim,COL.gold,nil,R.L("tip_taskHSGroup")) end
    if #(coord.hsMine or {})>0 then
      add(r,R.L("missing").." - "..R.L("taskMine"),tostring(#coord.hsMine),COL.purple,COL.dim,nativeIcon("hs"))
      for _,p in ipairs(coord.hsMine) do
        add(r,p.name,p.requestOnly and R.L("hsRequested") or "- HS",classColor(p.class),p.requestOnly and COL.gold or COL.red,nil,roleText(model.members[p.id]),select(p.id))
      end
    end
    if #(coord.hsRequests or {})>0 then
      add(r,R.L("hsRequests"),tostring(#coord.hsRequests),COL.purple,COL.gold,nativeIcon("hs"),R.L("hsRequestCount"))
      for _,p in ipairs(coord.hsRequests) do add(r,p.name,p.claimedBy==R.me and R.L("taskMine") or p.claimName or R.L("taskOpen"),classColor(p.class),COL.gold,nil,roleText(p),select(p.id)) end
    end
    add(r,R.L("ssPlans"),"",COL.purple,COL.dim,nativeIcon("ss"))
    for _,p in ipairs(coord.ssPlans or {}) do
      local status=ssPlanText(p,now)
      if p.observedStale then status="~ "..status end
      local summary=(p.conflict and "! " or "")..p.targetName.." / "..status
      local tip=p.name.." -> "..summary..(p.backup and "\n"..R.L("taskSSBackup")..": "..p.backup.name or "")
      add(r,p.name,summary,COL.white,p.conflict and COL.gold or p.status=="own" and COL.green or COL.dim,nativeIcon("ss"),tip,select(p.target))
    end
    if #(coord.ssPlans or {})==0 then add(r,R.L("taskUnassigned"),"",COL.dim) end
    -- Group overview remains available even when the main HUD shows only personal work.
    local all=M.view(model,now)
    add(r,R.L("allRaid").." - "..R.L("missing"),tostring(#all.missing),COL.purple,COL.dim,nativeIcon("hs"))
    for _,m in ipairs(all.missing) do add(r,m.name,"- HS",classColor(m.class),COL.red,nil,R.L("demand"),select(m.id)) end
    add(r,R.L("unknown"),tostring(#all.unknown)..(f.expandUnknown and " -" or " +"),COL.dim,COL.dim,nil,R.L("noAddon"),function() f.expandUnknown=not f.expandUnknown;R.refreshTasks() end)
    if f.expandUnknown then for _,m in ipairs(all.unknown) do add(r,m.name,"?",classColor(m.class),COL.dim,nil,R.L("noAddon"),select(m.id)) end end
    add(r,R.L("showSS"),tostring(#all.ss),COL.purple,COL.dim,nativeIcon("ss"))
    for _,m in ipairs(all.ss) do
      add(r,m.name,(m.stale and "~" or "")..timer(m.aura.expires,now),classColor(m.class),COL.purple,nil,R.L("tip_showSS"),select(m.id))
    end
    add(r,R.L("curses"),"",COL.purple,COL.dim,nativeIcon("curse"))
    for _,m in ipairs(all.locks) do local id=m.p and m.p.curse;local plan=coord.plans and coord.plans[m.id]
      add(r,m.name,plan and plan.noCurse and R.L("utility_none") or id and R.curseShort(id) or "?",classColor(m.class),id and (all.conflicts[id] or 0)>1 and COL.gold or COL.dim,id and R.curseIcon(id) or nil,id and R.curseName(id),select(m.id))
    end
  else add(r,R.L("taskUnavailable"),"",COL.dim) end
  fillTasks(f.pages.assignments,r)
  r={}
  if coord then
    add(r,R.L("portalProviders"),"",COL.purple,COL.dim,nativeIcon("portal"))
    for _,p in ipairs(coord.portals or {}) do
      add(r,p.name,(p.assigned and "* " or "")..portalText(p,now),COL.white,p.cd==0 and COL.green or COL.gold,nativeIcon("portal"),R.L("tip_showPortal")..(p.cost and p.cost>0 and "\n"..R.L("budgetPortal")..": "..p.cost or ""),select(p.id))
    end
    add(r,R.L("showUtility"),"",COL.purple,COL.dim,nativeIcon("pet"))
    for _,p in ipairs(coord.utilities or {}) do add(r,p.name,R.L("utility_"..p.utility)..(p.mark>0 and " #"..p.mark or ""),COL.white,COL.dim,utilityIcon(p.utility),R.L("tip_taskUtility"),select(p.id)) end
  end
  fillTasks(f.pages.utility,r)
  r={}
  if ready then
    if R.db.showReadiness then
      add(r,R.L(ready.active and readyReason(ready) or "readyIssues"),tostring(#(ready.issues or {})),COL.purple,COL.dim,nativeIcon("ready"))
      for _,p in ipairs(ready.issues or {}) do add(r,R.L(p.key),issueText(p.detail),COL.white,personalColor(p.status),p.icon,R.L(p.key).."\n"..issueText(p.detail)) end
      if #(ready.issues or {})==0 then add(r,R.L("noIssues"),"",COL.green) end
      for _,p in ipairs(ready.personal or {}) do if p.status=="ready" then add(r,R.L(p.key),issueText(p.detail),COL.white,personalColor(p.status),p.icon,R.L(p.key).."\n"..issueText(p.detail)) end end
    end
    if R.db.showStock then
      local all=M.view(model,now);local keys={}
      for _,k in ipairs({"shards","hs","ss"}) do if R.db[k=="shards" and "stockShards" or k=="hs" and "stockHS" or "stockSS"] then keys[#keys+1]=k end end
      if #keys>0 then
        local labels={};for _,k in ipairs(keys) do labels[#labels+1]=R.L(k) end
        add(r,R.L("stocks"),table.concat(labels," / "),COL.purple,COL.dim,nativeIcon("shard"),R.L("stockHint"))
        for _,w in ipairs(all.locks) do local values={};for _,k in ipairs(keys) do values[#values+1]=w.p and w.p[k]>=0 and tostring(w.p[k]) or "?" end
          add(r,w.name,table.concat(values," / "),classColor(w.class),COL.white)
        end
      end
    end
    if R.db.showBudget and ready.budget then
      local b=ready.budget;add(r,R.L("shardBudget"),budgetText(b),COL.purple,b.short and b.short>0 and COL.red or b.unknown and COL.gold or COL.green,nativeIcon("shard"),R.L("tip_shardReserve"))
      for _,e in ipairs({{"budgetHS","reservedHS","hs"},{"budgetSummons","summons","summon"},{"budgetSS","ss","ss"},{"budgetPortal","portal","portal"},{"budgetGroupReserve","reserve","shard"}}) do add(r,R.L(e[1]),tostring(b[e[2]] or 0),COL.white,COL.dim,nativeIcon(e[3])) end
      if b.perLock then
        add(r,R.L("budgetPerLock"),"",COL.purple,COL.dim,nativeIcon("shard"))
        local list={};for _,w in pairs(b.perLock) do list[#list+1]=w end;table.sort(list,function(a,c)return a.name<c.name end)
        for _,w in ipairs(list) do
          local amount=(w.available and tostring(w.available) or "?").." / "..(w.uncertain and "~" or "")..w.needed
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
  visibilityContext();R.createTasks();local f=R.tasks
  if R.options then R.options:Hide() end
  if id then f.target=id end
  R.selectTaskPage(page or f.selected);f:Show()
end

-- Native texture inspection is intentionally local and read-only; the IDs or
-- paths shown on hover help identify incorrect client icons in screenshots.
local gallery={{key="minimap",label="minimapIcon"},{key="hs",label="sectionHS"},{key="ss",label="sectionSS"},{key="shard",label="shards"},{key="curse",label="curses"},{key="summon",label="summonQueue"},{key="ready",label="sectionReady"},{key="pet",label="showPet"},{key="sacrifice",label="expectSacrifice"},{key="firestone",label="imbue_firestone"},{key="spellstone",label="imbue_spellstone"},{key="stats",label="sessionStats"},{key="portal",label="showPortal"},{key="banish",label="utility_banish"},{key="spelllock",label="utility_spelllock"},{key="devour",label="utility_devour"},{key="fear",label="utility_fear"}}
function R.openIconAudit()
  local f=R.iconAudit
  if not f then
    f=CreateFrame("Frame","RaidLockIconAudit",UIParent,"BackdropTemplate");R.iconAudit=f;bg(f);f:SetSize(620,446);f:SetPoint("CENTER");f:SetFrameStrata("DIALOG");f:EnableMouse(true);f:SetMovable(true);f:SetClampedToScreen(true)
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
