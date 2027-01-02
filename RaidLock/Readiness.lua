local _, R = ...
-- Read-only preparation guidance and local session counters. No combat-log,
-- protected action, chat, auto-resurrection, or inventory-changing operations.
local Q={};R.Ready=Q
local M=R.Model
local WIPE_SECONDS=60
local SS_WARNING=120
local FAMILY={ [15]="felhunter",[16]="voidwalker",[17]="sayaad",[23]="imp",[29]="felguard" }
local SACRIFICE={18789,18790,18791,18792}
-- Forever-specific weapon enchant IDs, not classic temporary-enchant spell IDs.
local ENCHANTS={firestone={[1803]=true,[1823]=true,[1824]=true,[1825]=true},spellstone={[8059]=true,[8060]=true,[8061]=true}}
local PETCHOICES={any=true,none=true,imp=true,voidwalker=true,sayaad=true,felhunter=true,felguard=true}
local function clean(v) return R.clean(v) end
local function number(v) return clean(v) and type(v)=="number" and v==v and v~=math.huge and v~=-math.huge and v or nil end
local function boolean(v) if clean(v) and type(v)=="boolean" then return v end end
local function get(t,k)
  if not clean(t) or type(t)~="table" then return nil end
  local ok,v=pcall(function() return t[k] end)
  if ok and clean(v) then return v end
end
local function call(fn,...)
  if type(fn)~="function" then return false end
  local ok,v=pcall(fn,...)
  if ok and clean(v) then return true,v end
  return false
end
local function icon(key)
  if R.icon then return R.icon(key) end
  return R.icons and R.icons[key]
end
local function n(v) return tostring(v) end
local function online(row) return row and row.connected~=false end
local function countOnline(rows)
  local count=0
  for _,row in ipairs(rows or {}) do if online(row) then count=count+1 end end
  return count
end
local function countValue(v)
  v=number(v)
  if v and v>=0 and v<=1000 and math.floor(v)==v then return v end
end
local function statsNew() return {gained=0,spent=0,hs=0,summons=0,ss=0,samples=0,gaps=0} end
function Q.init() Q.reset() end
function Q.reset()
  -- Session scope deliberately transient; never carry counters across a new group or login.
  Q.stats=statsNew();Q.lastShards=nil;Q.lastSSCast=nil;Q.lastSSCastGUID=nil
  Q.untilTime=nil;Q.reason=nil;Q.personalCache=nil
end
local function stats() if not Q.stats then Q.stats=statsNew() end;return Q.stats end
function Q.sample(bag)
  if not R.isLock then Q.lastShards=nil;return end
  local s=stats(); local shards=countValue(get(bag,"shards"))
  if shards==nil then
    if Q.lastShards~=nil then s.gaps=s.gaps+1 end
    Q.lastShards=nil;return
  end
  s.samples=s.samples+1
  if Q.lastShards~=nil then
    local delta=shards-Q.lastShards
    if delta>0 then s.gained=s.gained+delta elseif delta<0 then s.spent=s.spent-delta end
  end
  Q.lastShards=shards
end
function Q.trade() if R.isLock then local s=stats();s.hs=s.hs+1 end end
-- A manually completed summon request is a declaration, not a game-confirmed teleport.
function Q.summon() if R.isLock then local s=stats();s.summons=s.summons+1 end end
function Q.spell(spell,castGUID)
  if not R.isLock or not clean(spell) or type(spell)~="number" then return end
  if not ((R.SSAuraSet and R.SSAuraSet[spell]) or (R.itemSpells and R.itemSpells[spell]=="ss")) then return end
  -- A client-confirmed successful use of an SS item, not confirmation of the recipient aura.
  local now=R.now()
  local guid=clean(castGUID) and type(castGUID)=="string" and castGUID or nil
  if guid and Q.lastSSCastGUID==guid or Q.lastSSCast and now-Q.lastSSCast<2 then return end
  Q.lastSSCast=now;Q.lastSSCastGUID=guid
  local s=stats();s.ss=s.ss+1
end
function Q.startCheck(duration,manual)
  if not R.db or not R.isLock or (not manual and (not R.db.showReadiness or R.groupMode()=="solo")) then return false end
  local d=number(duration) or 30
  d=math.max(1,math.min(120,math.floor(d)))
  Q.untilTime=R.now()+d;Q.reason=manual and "manualReady" or "readyCheck"
  Q.personalCache=nil
  return true
end
function Q.finishCheck(force)
  if force or Q.reason=="readyCheck" then Q.untilTime=nil;Q.reason=nil end
end
function Q.encounterEnd(success)
  if not clean(success) or type(success)~="number" then return end
  if success==1 then
    if Q.reason=="afterWipe" then Q.untilTime=nil;Q.reason=nil end
    return
  end
  if success==0 and R.isLock and R.db and R.db.showReadiness and R.db.afterWipe and R.groupMode()~="solo" then
    Q.reason="afterWipe";Q.untilTime=R.now()+WIPE_SECONDS;Q.personalCache=nil
  end
end
function Q.isActive(now,preview)
  if not R.db then return false end
  if preview then return R.demoReady==true and R.db.showReadiness==true,"manualReady" end
  if Q.untilTime and Q.untilTime<=now then Q.untilTime=nil;Q.reason=nil end
  if not Q.untilTime or R.inCombat() or not (R.db.showReadiness or Q.reason=="manualReady") then return false end
  return true,Q.reason
end

-- All aura states are proven by a recent readable observation. A retained timer,
-- an assignment or no recipient report is not equivalent to a living aura.
local function ssStatus(model,id,now,restricted)
  local a=model.auras and model.auras[id]
  if not a or restricted then return "unknown" end
  local t,expires=number(a.t),number(a.expires)
  if not t or not expires or now-t>(R.auraFresh or 20) or t>now+5 then return "unknown" end
  if expires>now then return "active",expires-now end
  if a.direct==true then return "missing" end
  return "unknown"
end
Q.ssStatus=ssStatus

-- A shard plan, not actual required casts: count confirmed shortages and open
-- requests. Never assume unreported stock nor treat "given" as an owned item.
function Q.budget(model,v,now,coord,restricted)
  coord=coord or {};local d=R.db or {};local myID=coord.previewMe or R.me
  local reserve=countValue(d.shardReserve) or (R.defaults and countValue(R.defaults.shardReserve)) or 3
  reserve=math.min(100,reserve)
  local b={available=0,needed=0,short=nil,unknown=false,missingHS=countOnline(v.missing),unknownHS=countOnline(v.unknown),estimatedHS=countOnline(v.given),
    preparedHS=0,preparedSS=0,summons=0,ss=0,ssUnknown=0,ssPlanned=0,reserve=0,personalReserve=reserve,reported=0,totalLocks=0,
    personalAvailable=nil,personalShort=nil,hsStockUnknown=false}
  local stockSS={}
  -- A warlock's own held HS is never a distributable extra: at most the
  -- surplus above one could cover a shortage. They may keep other ranks, so
  -- subtraction is explicitly a planning estimate, not guaranteed transfer.
  for _,row in ipairs(v.locks or {}) do
    if online(row) then
      b.totalLocks=b.totalLocks+1
      local p=row.p
      if p then
        local shards=countValue(p.shards)
        if shards~=nil then
          b.available=b.available+shards;b.reported=b.reported+1
          if row.id==myID then b.personalAvailable=shards;b.personalShort=math.max(0,reserve-shards) end
        end
        local hs=countValue(p.hs)
        if hs~=nil then b.preparedHS=b.preparedHS+math.max(0,hs-1) else b.hsStockUnknown=true end
        stockSS[row.id]=countValue(p.ss)
      else b.hsStockUnknown=true end
    end
  end
  b.preparedHS=math.min(b.preparedHS,b.missingHS)
  b.reservedHS=math.max(0,b.missingHS-b.preparedHS)
  local targets, targetOwners={},{ }
  for _,plan in ipairs(coord.ssPlans or {}) do
    if M.guid(plan.target) and online(model.members[plan.target]) and online(model.members[plan.id]) then
      if not targets[plan.target] then targets[plan.target]=true;targetOwners[plan.target]={};b.ssPlanned=b.ssPlanned+1 end
      targetOwners[plan.target][#targetOwners[plan.target]+1]=plan.id
    end
  end
  local sorted={};for id in pairs(targets) do sorted[#sorted+1]=id end;table.sort(sorted)
  for _,target in ipairs(sorted) do
    local state=ssStatus(model,target,now,restricted)
    if state=="missing" then
      local owners=targetOwners[target];table.sort(owners)
      local found,unknownStock=false,false
      for _,owner in ipairs(owners) do
        if stockSS[owner]==nil then unknownStock=true
        elseif stockSS[owner]>0 then stockSS[owner]=stockSS[owner]-1;found=true;break end
      end
      if found then b.preparedSS=b.preparedSS+1
      elseif unknownStock then b.ssUnknown=b.ssUnknown+1
      else b.ss=b.ss+1 end
    elseif state=="unknown" then b.ssUnknown=b.ssUnknown+1 end
  end
  -- If every online player was freshly observed and no SS is active, include
  -- just one basic group SS when no recipient has been assigned. If coverage
  -- is unreadable, postpone estimating this cost rather than invent a deficit.
  if #sorted==0 and b.totalLocks>0 then
    local active,unknown,nOnline=false,false,0
    for id,member in pairs(model.members) do
      if online(member) then
        nOnline=nOnline+1; local s=ssStatus(model,id,now,restricted)
        active=active or s=="active";unknown=unknown or s=="unknown"
      end
    end
    if not active and nOnline>1 then
      if unknown then b.ssUnknown=b.ssUnknown+1
      else
        local found,uncertain=false,false
        for _,w in ipairs(v.locks or {}) do
          if online(w) then
            if stockSS[w.id]==nil then uncertain=true
            elseif stockSS[w.id]>0 then found=true;break end
          end
        end
        if found then b.preparedSS=b.preparedSS+1 elseif uncertain then b.ssUnknown=b.ssUnknown+1 else b.ss=b.ss+1 end
      end
    end
  end
  local requested={}
  for _,s in ipairs(coord.summons or {}) do
    if M.guid(s.id) and online(model.members[s.id]) and not requested[s.id] then requested[s.id]=true;b.summons=b.summons+1 end
  end
  b.reserve=b.personalReserve*b.totalLocks
  b.needed=b.reservedHS+b.ss+b.summons+b.reserve
  b.unknown=b.reported<b.totalLocks or b.unknownHS>0 or b.estimatedHS>0 or b.ssUnknown>0 or b.hsStockUnknown
  -- Unknown prepared HS could reduce the known deficit; do not label it
  -- as confirmed just because all shard counts happened to be readable.
  if b.reported==b.totalLocks and b.totalLocks>0 and not (b.hsStockUnknown and b.reservedHS>0) then b.short=math.max(0,b.needed-b.available) end
  -- New coordination plans carry each warlock's own reserve and deterministic
  -- responsibility allocation. Keep the older group estimate for legacy peers.
  if coord.plans then
    b.perLock={};b.portal=0;b.ssBlocked=0;b.ssCDUnknown=0;b.unallocated=coord.hsUnallocated or 0
    local ids={}
    for _,row in ipairs(v.locks or {}) do if online(row) then
      local plan=coord.plans[row.id];local p=row.p
      local r=plan and countValue(plan.reserve)
      local entry={id=row.id,name=row.name,reserve=r or reserve,reserveEstimated=r==nil,
        available=p and countValue(p.shards),hs=coord.hsWork and coord.hsWork[row.id] or 0,ss=0,summons=0,portal=0,
        hsStock=p and countValue(p.hs),ssStock=p and countValue(p.ss),cd=p and p.scd or -1}
      b.perLock[row.id]=entry;ids[#ids+1]=row.id
    end end
    table.sort(ids)
    local function choose(owners,forSS)
      local best,bestReady,bestLoad
      for _,id in ipairs(owners or ids) do
        local w=b.perLock[id]
        if w then
          local priority=0
          if forSS then priority=w.cd>=0 and w.cd<=now and 0 or w.cd<0 and 1 or 2 end
          local load=w.hs+w.ss+w.summons
          if not best or priority<bestReady or priority==bestReady and load<bestLoad or priority==bestReady and load==bestLoad and id<best then
            best,bestReady,bestLoad=id,priority,load
          end
        end
      end
      return best and b.perLock[best]
    end
    -- First honour explicit summon claims, then distribute unclaimed requests
    -- deterministically. The latter is planning guidance, not a synced claim.
    local pending={}
    for _,q in ipairs(coord.summons or {}) do
      if requested[q.id] then
        requested[q.id]=nil
        local w=q.claimedBy and b.perLock[q.claimedBy]
        if w then w.summons=w.summons+1 else pending[#pending+1]=q end
      end
    end
    table.sort(pending,function(a,c) return a.id<c.id end)
    for _,q in ipairs(pending) do local w=choose();if w then w.summons=w.summons+1 else b.unallocated=b.unallocated+1 end end
    for _,target in ipairs(sorted) do
      if ssStatus(model,target,now,restricted)=="missing" then
        local w=choose(targetOwners[target],true)
        if w then
          w.ss=w.ss+1
          if w.cd>now then b.ssBlocked=b.ssBlocked+1 elseif w.cd<0 then b.ssCDUnknown=b.ssCDUnknown+1 end
        else b.unallocated=b.unallocated+1 end
      end
    end
    if #sorted==0 and b.ss+b.preparedSS>0 then
      local w=choose(nil,true)
      if w then w.ss=w.ss+1;if w.cd>now then b.ssBlocked=b.ssBlocked+1 elseif w.cd<0 then b.ssCDUnknown=b.ssCDUnknown+1 end
      else b.unallocated=b.unallocated+1 end
    end
    for _,portal in ipairs(d.showPortal and coord.portals or {}) do
      local w=b.perLock[portal.id]
      if w and portal.assigned then
        if portal.cost and portal.cost>0 then w.portal=portal.cost;b.portal=b.portal+portal.cost
        else w.portalUnknown=true;b.unknown=true end
      end
    end
    b.reserve,b.reservedHS,b.preparedHS,b.ss,b.preparedSS=0,0,0,0,0
    local personalTotal=0;local missingStock=false;b.shortLocks=0
    for _,id in ipairs(ids) do
      local w=b.perLock[id]
      local hsPrepared=w.hsStock and math.min(w.hs,math.max(0,w.hsStock-1)) or 0
      local ssPrepared=w.ssStock and math.min(w.ss,w.ssStock) or 0
      w.needed=w.reserve+w.hs-hsPrepared+w.ss-ssPrepared+w.summons+w.portal
      w.uncertain=w.reserveEstimated or w.portalUnknown or w.hs>0 and w.hsStock==nil or w.ss>0 and w.ssStock==nil
      w.short=w.available and not w.uncertain and math.max(0,w.needed-w.available) or nil
      if w.short and w.short>0 then b.shortLocks=b.shortLocks+1 end
      b.unknown=b.unknown or w.uncertain or w.available==nil
      missingStock=missingStock or w.uncertain
      b.reserve=b.reserve+w.reserve;b.reservedHS=b.reservedHS+w.hs-hsPrepared;b.preparedHS=b.preparedHS+hsPrepared
      b.ss=b.ss+w.ss-ssPrepared;b.preparedSS=b.preparedSS+ssPrepared;personalTotal=personalTotal+w.needed
    end
    b.needed=personalTotal+b.unallocated
    b.short=b.reported==b.totalLocks and b.totalLocks>0 and not missingStock and math.max(0,b.needed-b.available) or nil
    local mine=b.perLock[myID]
    if mine then b.personalAvailable=mine.available;b.personalNeeded=mine.needed;b.personalShort=mine.short end
    if b.unallocated>0 then b.unknown=true end
  end
  return b
end

local function petStatus(expect)
  if expect=="none" then return end -- explicitly disables this check, e.g. sacrifice builds
  if R.inCombat() then return "unknown" end
  local exists=boolean(R.safe(UnitExists,"pet"))
  if exists==false then return "missing" end
  if exists~=true then return "unknown" end
  local dead=boolean(R.safe(UnitIsDeadOrGhost,"pet"))
  if dead==true then return "missing","readyPetDead" end
  if dead~=false then return "unknown" end
  if expect=="any" then return "ready" end
  local _,family=R.safe(UnitCreatureFamily,"pet")
  local id=number(family)
  if not id or not FAMILY[id] then return "unknown" end
  if FAMILY[id]~=expect then return "missing","readyPetMismatch" end
  return "ready"
end
local function sacrificeStatus()
  if R.inCombat() or R.auraRestricted() or not C_UnitAuras or type(C_UnitAuras.GetUnitAuraBySpellID)~="function" then return "unknown" end
  local uncertain=false
  for _,spell in ipairs(SACRIFICE) do
    if C_Secrets and C_Secrets.ShouldSpellAuraBeSecret and R.safe(C_Secrets.ShouldSpellAuraBeSecret,spell)~=false then uncertain=true
    else
      local ok,a=call(C_UnitAuras.GetUnitAuraBySpellID,"player",spell)
      if not ok then uncertain=true
      elseif a~=nil then
        -- Some aura table fields can still be secret. Do not compare them until clean.
        local actual=number(get(a,"spellId"))
        if actual and actual==spell then return "ready" end
        uncertain=true
      end
    end
  end
  return uncertain and "unknown" or "missing"
end
local function imbueStatus(expect)
  if R.inCombat() then return "unknown" end
  local known=ENCHANTS[expect]
  if not known or not C_Item or type(C_Item.GetWeaponEnchantInfo)~="function" then return "unknown" end
  -- Modern Forever API supports simultaneous enchant and imbue on one weapon.
  -- A one-enchant fallback could return the oil instead of the warlock stone.
  local slot=Enum and Enum.WeaponSlot and Enum.WeaponSlot.MainHand or 0
  local ok,enchants=call(C_Item.GetWeaponEnchantInfo,slot)
  if not ok or type(enchants)~="table" then return "unknown" end
  local unknown=false
  for _,e in pairs(enchants) do
    local has=boolean(get(e,"hasEnchant"))
    if has==true then
      local id=number(get(e,"enchantID"))
      if id and known[id] then return "ready" end
      if not id then unknown=true end
    elseif has==nil then unknown=true end
  end
  return unknown and "unknown" or "missing"
end
Q.petStatus,Q.sacrificeStatus,Q.imbueStatus=petStatus,sacrificeStatus,imbueStatus
local statusLabel={ready="readyStatusReady",missing="readyStatusMissing",unknown="readyStatusUnknown"}
local function personalRow(rows,key,status,detailKey,ico)
  if status then rows[#rows+1]={key=key,status=status,detail=R.L(detailKey or statusLabel[status]),icon=icon(ico)} end
end
local function personal(now,preview)
  local d=R.db or {};local rows={}
  if not R.isLock or not d.showPet then return rows end
  local expect=PETCHOICES[d.expectPet] and d.expectPet or "any"
  local imbue=ENCHANTS[d.expectImbue] and d.expectImbue or "none"
  local cacheKey=table.concat({expect,tostring(d.expectSacrifice),imbue,R.lang()},":")
  local combat=not preview and R.inCombat()
  local cache=Q.personalCache
  if not preview and cache and cache.key==cacheKey and cache.combat==combat and now>=cache.at and now-cache.at<3 then return cache.rows end
  if expect~="none" then
    local s,k
    if preview then s="ready" else s,k=petStatus(expect) end
    personalRow(rows,"readyPet",s,k,"pet")
  end
  if d.expectSacrifice then personalRow(rows,"readySacrifice",preview and "ready" or sacrificeStatus(),nil,"sacrifice") end
  if imbue~="none" then personalRow(rows,imbue=="firestone" and "readyFirestone" or "readySpellstone",preview and "missing" or imbueStatus(imbue),nil,imbue) end
  if not preview then Q.personalCache={key=cacheKey,combat=combat,at=now,rows=rows} end
  return rows
end
function Q.view(model,now,coord)
  local d=R.db or {};coord=coord or {};local v=M.view(model,now);local issues={}
  -- Do not let preview values enter live counters or game-API reads.
  local preview=R.demo and model~=R.model
  local restricted=not preview and R.auraRestricted()
  local active,reason=Q.isActive(now,preview)
  local b=Q.budget(model,v,now,coord,restricted)
  local function issue(key,amount,ico,status)
    if type(amount)=="number" and amount==0 then return end
    issues[#issues+1]={key=key,detail=amount==nil and "" or n(amount),icon=icon(ico),status=status}
  end
  local onlineMembers=0;for _,member in pairs(model.members) do if online(member) then onlineMembers=onlineMembers+1 end end
  issue("readyMissingHS",b.missingHS,"hs","missing")
  issue("readyUnknownHS",b.unknownHS,"hs","unknown")
  issue("readyEstimatedHS",b.estimatedHS,"hs","unknown")
  local activeSS,unknownSS,expiringSS=0,0,0
  for id,member in pairs(model.members) do
    if online(member) then
      local status,left=ssStatus(model,id,now,restricted)
      if status=="active" then activeSS=activeSS+1;if left<=SS_WARNING then expiringSS=expiringSS+1 end
      elseif status=="unknown" then unknownSS=unknownSS+1 end
    end
  end
  if activeSS==0 and onlineMembers>1 then
    if unknownSS>0 then issue("readyUnknownSS",unknownSS,"ss","unknown") else issue("readyNoSS",nil,"ss","missing") end
  end
  issue("readyExpiringSS",expiringSS,"ss","warning")
  local planned,unknownPlans,pendingPlans,duplicatePlans={},0,0,0
  local otherPlans=0
  for _,plan in ipairs(coord.ssPlans or {}) do
    if M.guid(plan.target) and online(model.members[plan.target]) then
      if not planned[plan.target] then
        planned[plan.target]=true
        local s=ssStatus(model,plan.target,now,restricted)
        if s=="unknown" then unknownPlans=unknownPlans+1 elseif s=="missing" then pendingPlans=pendingPlans+1 end
      end
      if plan.conflict then duplicatePlans=duplicatePlans+1 end
      if plan.status=="other" then otherPlans=otherPlans+1 end
    end
  end
  issue("readyPlannedSS",pendingPlans,"ss","missing")
  issue("readyPlanUnknownSS",unknownPlans,"ss","unknown")
  issue("readyDuplicatePlans",duplicatePlans,"ss","warning")
  issue("readySSOther",otherPlans,"ss","warning")
  issue("readySSOnCD",b.ssBlocked or 0,"ss","warning")
  issue("readySSCDUnknown",b.ssCDUnknown or 0,"ss","unknown")
  local duplicates,missingCurse,unknownCurse=0,0,0
  if onlineMembers>1 then
    for _,row in ipairs(v.locks or {}) do
      if online(row) then
        if not row.p then unknownCurse=unknownCurse+1
        elseif not (R.curseByID[row.p.curse] and R.curseByID[row.p.curse].exclusive)
            and not (coord.plans and coord.plans[row.id] and coord.plans[row.id].noCurse) then missingCurse=missingCurse+1 end
      end
    end
    for _,count in pairs(v.conflicts or {}) do if count>1 then duplicates=duplicates+1 end end
  end
  local required={}
  if onlineMembers>1 then for id,key in pairs(R.requiredCurseKeys or {}) do
    if d[key]==true and not v.conflicts[id] then required[#required+1]=id end
  end end
  table.sort(required)
  for _,id in ipairs(required) do issue("readyRequiredCurse",R.curseShort(id),"curse",unknownCurse>0 and "unknown" or "missing") end
  -- With a configured coverage checklist, surplus warlocks need not carry an
  -- exclusive curse; only missing coverage or duplicate assignments matters.
  if not d.requireElements and not d.requireRecklessness and not d.requireWeakness and not d.requireTongues and not d.requireExhaustion then
    if not coord.plans then issue("readyMissingCurse",missingCurse,"curse","missing") end
  end
  issue("readyCurseUnknown",unknownCurse,"curse","unknown")
  issue("readyDuplicateCurse",duplicates,"curse","warning")
  issue("readySummons",b.summons,"summon","warning")
  if d.showHSAssignments~=false then
    local conflicts=0;for _,claim in ipairs(coord.hsClaims or {}) do if claim.conflict then conflicts=conflicts+1 end end
    issue("readyDuplicateHSGroup",conflicts,"hs","warning")
    issue("readyHSRequests",#(coord.hsRequests or {}),"hs","warning")
    issue("readyUnallocatedHS",coord.hsUnallocated or 0,"hs","warning")
  end
  if d.showPortal then
    local providers,unavailable=0,0
    for _,p in ipairs(coord.portals or {}) do if p.assigned then
      providers=providers+1;if not p.cd or p.cd<0 or p.cd>now then unavailable=unavailable+1 end
    end end
    if providers>1 then issue("readyPortalConflict",providers,"portal","warning") end
    issue("readyPortalUnavailable",unavailable,"portal","warning")
  end
  if d.showUtility then
    local duties,overlap={},0
    for _,p in ipairs(coord.utilities or {}) do if p.mark and p.mark>0 then
      local key=p.utility..":"..p.mark;duties[key]=(duties[key] or 0)+1
    end end
    for _,n in pairs(duties) do if n>1 then overlap=overlap+1 end end
    issue("readyUtilityConflict",overlap,"pet","warning")
  end
  if d.showBudget then
    if b.short and b.short>0 then issue("readyBudgetShort",b.short,"shard","missing") end
    issue("readyWarlockShort",b.shortLocks or 0,"shard","warning")
    if b.unknown then issue("readyBudgetUnknown",nil,"shard","unknown") end
    if b.personalShort and b.personalShort>0 then issue(b.personalNeeded and "budgetOwn" or "readyOwnReserve",b.personalShort,"shard","warning") end
  end
  local p=personal(now,preview)
  for _,row in ipairs(p) do if row.status~="ready" then issues[#issues+1]=row end end
  local s=stats()
  if preview then s={gained=19,spent=11,hs=4,summons=2,ss=1,samples=17,gaps=0} end
  return {active=active,reason=reason,issues=issues,budget=b,personal=p,stats=s}
end
