local _, R = ...
local M=R.Model
R.model=M.new()
R.queue={}
R.localAura={}
R.itemSpells={}
R.stats={sent=0,received=0,blocked=0,trades=0,errors=0}
-- Never inspect or compare a restricted value. Fail closed if access cannot be established.
function R.clean(v)
  if type(issecretvalue)=="function" then
    local ok,secret=pcall(issecretvalue,v)
    if not ok or secret then return false end
  end
  if type(canaccessvalue)=="function" then
    local ok,allowed=pcall(canaccessvalue,v)
    if not ok or not allowed then return false end
  end
  return true
end
function R.safe(fn,...)
  if type(fn)~="function" then return nil end
  local ok,a,b,c,d=pcall(fn,...)
  if not ok then return nil end
  if not R.clean(a) then a=nil end
  if not R.clean(b) then b=nil end
  if not R.clean(c) then c=nil end
  if not R.clean(d) then d=nil end
  return a,b,c,d
end
function R.now() return R.safe(GetServerTime) or time() end
local function number(v) return R.clean(v) and type(v)=="number" and v==v and v or nil end
local function stringValue(v) return R.clean(v) and type(v)=="string" and v or nil end
local function bool(v) return R.clean(v) and type(v)=="boolean" and v or nil end
local function field(t,k)
  if not R.clean(t) or type(t)~="table" then return nil end
  local ok,v=pcall(function() return t[k] end)
  if ok and R.clean(v) then return v end
end
function R.inCombat() return R.safe(InCombatLockdown)==true end
function R.auraRestricted()
  if R.inCombat() then return true end -- deliberately conservative, even for possibly readable buffs
  if C_Secrets and C_Secrets.ShouldAurasBeSecret then return R.safe(C_Secrets.ShouldAurasBeSecret)~=false end
  return false
end
function R.chatLocked()
  if not R.db or not R.db.share then return true end
  if C_ChatInfo and R.safe(C_ChatInfo.AreOutgoingAddonChatMessagesRestricted)==true then return true end
  if C_ChatInfo and C_ChatInfo.InChatMessagingLockdown then return R.safe(C_ChatInfo.InChatMessagingLockdown)~=false end
  return R.inCombat()
end
function R.playerGUID(unit)
  local g=R.safe(UnitGUID,unit)
  if M.guid(g) then return g end
end
local function fullName(unit)
  local n,r=R.safe(UnitFullName,unit)
  if not n then n,r=R.safe(UnitName,unit) end
  if type(n)~="string" or n=="" or n==UNKNOWNOBJECT then return nil end
  if type(r)~="string" or r=="" then r=R.safe(GetNormalizedRealmName) or R.safe(GetRealmName) end
  if type(r)=="string" and r~="" then return n,n.."-"..r:gsub("%s+","") end
  return n,n
end
local function key(s) return type(s)=="string" and s:gsub("%s+$",""):lower() or nil end
-- Distinguish active group type from chat channel and be conservative when
-- metadata is restricted/transient. Never depend on a readable member GUID
-- just to display a HUD in a raid.
function R.groupMode()
  local raid,grouped=R.safe(IsInRaid),R.safe(IsInGroup)
  local category=LE_PARTY_CATEGORY_HOME or 1
  local instRaid,instGroup
  if LE_PARTY_CATEGORY_INSTANCE then
    instRaid=R.safe(IsInRaid,LE_PARTY_CATEGORY_INSTANCE)
    instGroup=R.safe(IsInGroup,LE_PARTY_CATEGORY_INSTANCE)
    if instGroup==true or instRaid==true then
      category=LE_PARTY_CATEGORY_INSTANCE
      raid=instRaid
      grouped=true
    elseif instGroup==nil and R.lastCategory then category=R.lastCategory end
  end
  local count=R.safe(GetNumGroupMembers,category) or R.safe(GetNumGroupMembers)
  local mode
  if raid==true or type(count)=="number" and count>5 and count<=40 then mode="raid"
  elseif grouped==true or type(count)=="number" and count>1 and count<=5 then
    -- A restricted raid flag and a small active raid are not proof of a party.
    if raid==false or not R.lastMode or R.lastMode=="solo" then mode="party"
    else mode=R.lastMode end
  elseif raid==false and grouped==false and instGroup~=true and instRaid~=true then mode="solo" end
  if mode then R.lastMode=mode;R.lastCategory=mode~="solo" and category or nil end
  return mode or R.lastMode or "solo",R.lastCategory,mode~=nil
end
local function channel()
  local mode,cat,known=R.groupMode()
  if not known or mode=="solo" then return nil end
  if LE_PARTY_CATEGORY_INSTANCE and cat==LE_PARTY_CATEGORY_INSTANCE then return "INSTANCE_CHAT" end
  return mode=="raid" and "RAID" or "PARTY"
end
R.channel=channel
-- Runtime context epoch changes on solo/party/raid transitions, on confirmed
-- group identity changes and active category changes, never ordinary additions
-- or removals of members. Coordination/session state changes only with a true
-- group boundary (party->raid conversion preserves tasks).
R.groupTokens={}
local function resetGroup()
  R.model=M.new();R.names=nil;R.aliases=nil;R.localAura={};R.queue={};R.trade=nil
  R.helloSeen=nil;R.lastFingerprint=nil;R.lastSentState=nil;R.lastChannel=nil
  if R.db then R.db.receipts={} end
  if R.Coord then
    -- At ADDON_LOADED the group APIs may initially say solo before the first
    -- PLAYER_ENTERING_WORLD. Preserve only a pending reload candidate until
    -- that event identifies a real UI reload; restore still checks the roster.
    local pending=R.coordRestoreAllowed~=false and R.Coord.resume or nil
    R.Coord.reset();R.Coord.resume=pending
  end
  if R.Session then R.Session.reset() end
  R.portalCache=nil;R.rosterPending=true
end
function R.visibilityContext()
  local mode,category,known=R.groupMode()
  if not R.contextMode then
    R.contextMode=mode;R.contextCategory=category;R.contextEpoch=1
    R.contextToken=category and R.groupTokens[category] or nil
    return mode,R.contextEpoch
  end
  if not known then return R.contextMode,R.contextEpoch end
  local token=category and R.groupTokens[category] or nil
  local boundary=(mode=="solo")~=(R.contextMode=="solo")
    or mode~="solo" and R.contextCategory~=category
    or mode~="solo" and R.contextToken and token and R.contextToken~=token
    or R.contextForceReset==true
  if boundary or mode~=R.contextMode then
    R.contextEpoch=R.contextEpoch+1
    if boundary then resetGroup() end
  end
  R.contextForceReset=false
  R.contextMode,R.contextCategory,R.contextToken=mode,category,token
  return mode,R.contextEpoch
end
function R.groupEvent(event,category,guid)
  if R.clean(category) and type(category)=="number" and (category==1 or category==2)
      and R.clean(guid) and type(guid)=="string" and #guid>0 and #guid<=80 then
    local old=R.groupTokens[category]
    if event=="GROUP_LEFT" then
      if old==guid or not old then
        R.groupTokens[category]=nil
        if R.contextCategory==category and R.contextMode~="solo" then R.contextForceReset=true end
      end
    elseif event=="GROUP_JOINED" or event=="GROUP_FORMED" then
      R.groupTokens[category]=guid
      if old~=guid and R.contextCategory==category and (old or event=="GROUP_JOINED") then R.contextForceReset=true end
    end
  end
  return R.visibilityContext()
end
function R.initDB()
  if type(RaidLockDB)~="table" then RaidLockDB={} end
  R.db=RaidLockDB
  if R.db.schema~=3 and R.db.schema~=4 then
    -- Older builds had one group rule and a persistent hide flag without a minimap launcher.
    -- Preserve the old group choice, but recover a previously hidden HUD once on upgrade.
    if type(R.db.showParty)=="boolean" and type(R.db.showRaid)~="boolean" then R.db.showRaid=R.db.showParty end
    R.db.hidden=nil
    R.db.schema=3
  end
  if R.db.schema~=4 then
    R.db.hudCollapsed=false;R.db.missingExpanded=false;R.db.ssExpanded=false;R.db.ssCDExpanded=false;R.db.stockExpanded=false;R.db.curseExpanded=false;R.db.summonExpanded=false
    R.db.showSSCD=true;R.db.showHSAssignments=false;R.db.parseHSChat=false;R.db.compactCombat=false;R.db.showMyTasks=false;R.db.stockHS=false;R.db.stockSS=false
    R.db.schema=4
  end
  -- Version 0.3.1 stored a row limit, not the actual height. Adopt a
  -- manually changed legacy limit; default profiles retain compact auto-fit.
  if type(R.db.hudHeight)~="number" then
    local rows=R.db.hudRows
    R.db.hudHeight=type(rows)=="number" and rows==rows and rows~=R.defaults.hudRows
      and 38+21*math.max(5,math.min(25,math.floor(rows))) or 0
  end
  for k,v in pairs(R.defaults) do
    if type(R.db[k])~=type(v) then R.db[k]=v end
  end
  R.db.hidden=nil -- manual override is runtime-only
  R.db.showUnknown=nil;R.db.unknownExpanded=nil -- retired tooltip settings
  if R.db.scale~=R.db.scale then R.db.scale=R.defaults.scale end
  R.db.scale=math.max(.65,math.min(1.6,R.db.scale))
  if R.db.hudWidth~=R.db.hudWidth then R.db.hudWidth=R.defaults.hudWidth end
  if R.db.hudRows~=R.db.hudRows then R.db.hudRows=R.defaults.hudRows end
  R.db.hudWidth=math.floor(math.max(270,math.min(480,R.db.hudWidth)))
  R.db.hudRows=math.floor(math.max(5,math.min(25,R.db.hudRows)))
  if R.db.hudHeight~=R.db.hudHeight or R.db.hudHeight<=0 then R.db.hudHeight=0
  else R.db.hudHeight=math.floor(math.max(38+5*21,math.min(38+25*21,R.db.hudHeight))+.5) end
  -- Portal/utility declarations are retired from the UI; keep the wire
  -- fields for older peers but don't restore stale local assignments.
  R.db.showPortal=false;R.db.showUtility=false
  if type(R.db.coordResume)=="table" then
    R.db.coordResume.portal=false;R.db.coordResume.utility="none";R.db.coordResume.mark=0
  end
  if #R.db.summonKeywords>512 or not R.db.summonKeywords:find("[^%s;]") then R.db.summonKeywords=R.defaults.summonKeywords end
  if R.db.summonPatternVersion~=2 and R.Coord and R.Coord.migrateSummonPatterns then
    R.db.summonKeywords=R.Coord.migrateSummonPatterns(R.db.summonKeywords);R.db.summonPatternVersion=2
  end
  -- Retired UI features; no old profile can re-enable them.
  for _,k in ipairs({"showNonWarlock","showReadiness","readyExpand","afterWipe","showBudget","shardReserve","showPet","expectPet","expectSacrifice","expectImbue","showSessionStats","requireElements","requireRecklessness","requireWeakness","requireTongues","requireExhaustion"}) do R.db[k]=nil end
  if R.db.minimapAngle~=R.db.minimapAngle or math.abs(R.db.minimapAngle)>36000 then R.db.minimapAngle=R.defaults.minimapAngle end
  R.db.minimapAngle=R.db.minimapAngle%360
  if not R.curseByID[R.db.curse] then R.db.curse="none" end
  if R.db.point~="TOPLEFT" then R.db.point="TOPLEFT" end
  if type(R.db.receipts)~="table" then R.db.receipts={} end
  if type(R.db.cooldowns)~="table" then R.db.cooldowns={} end
end
function R.refreshRoster()
  local mode=R.visibilityContext()
  -- Avoid destroying the roster during restricted contexts where GUIDs can disappear.
  if R.inCombat() then R.rosterPending=true; return false end
  local roster, names, aliases={}, {}, {}
  local function add(unit,index)
    local id=R.playerGUID(unit); local n,full=fullName(unit)
    local _,class=R.safe(UnitClass,unit)
    local online=R.safe(UnitIsConnected,unit)
    local role=R.safe(UnitGroupRolesAssigned,unit)
    if not ({TANK=true,HEALER=true,DAMAGER=true,NONE=true})[role] then role="NONE" end
    local subgroup=mode~="raid" and 1 or nil
    if index and type(GetRaidRosterInfo)=="function" then
      local ok,rn,_,sg,_,_,rc,_,ro=pcall(GetRaidRosterInfo,index)
      if ok then
        if R.clean(sg) and type(sg)=="number" and sg>=1 and sg<=8 and sg==math.floor(sg) then subgroup=sg end
        if R.clean(rn) and R.clean(rc) and type(rn)=="string" and type(rc)=="string" then
          n=n or rn;full=full or rn;class=class or rc
          if R.clean(ro) and type(ro)=="boolean" then online=ro end
        end
      end
    end
    if not n or type(class)~="string" then return false end
    if not id then
      -- Offline/unavailable GUID: a name-only placeholder is never used for comms.
      id="offline:"..key(full or n)
    end
    roster[id]={id=id,name=n,full=full,class=class,unit=unit,connected=online~=false and M.guid(id),subgroup=subgroup,role=role}
    if M.guid(id) then
      names[key(full or n)]=id
      local nk=key(n); if aliases[nk] and aliases[nk]~=id then aliases[nk]=false elseif aliases[nk]==nil then aliases[nk]=id end
    end
    return true
  end
  local good=true
  if mode=="raid" then
    local count=R.safe(GetNumGroupMembers,R.contextCategory) or R.safe(GetNumGroupMembers)
    if type(count)~="number" or count<1 or count>40 then good=false
    else for i=1,count do if not add("raid"..i,i) then good=false end end end
  else
    good=add("player")
    local count=mode=="solo" and 0 or R.safe(GetNumSubgroupMembers,R.contextCategory) or R.safe(GetNumSubgroupMembers)
    if type(count)~="number" or count<0 or count>4 then good=false
    else for i=1,count do if not add("party"..i) then good=false end end end
  end
  if not good then R.rosterPending=true; return false end
  R.me=R.playerGUID("player")
  if not R.me or not roster[R.me] then R.rosterPending=true; return false end
  roster[R.me].unit="player"
  R.isLock=roster[R.me].class=="WARLOCK"; R.rosterPending=false
  R.names,R.aliases=names,aliases
  -- Outgoing group data belongs to the current membership; never send stale queued observations to a new group.
  for id in pairs(R.localAura) do if not roster[id] then R.localAura[id]=nil end end
  M.setRoster(R.model,roster)
  for k in pairs(R.queue) do
    local target=k:match("^g:(.+)$") or k:match("^a:(.+)$") or k:match("^coord:[qj]:(.-):[rcd]$") or k:match("^coord:y:[QJ]:(.-):[rcd]$")
    if target and not roster[target] then R.queue[k]=nil end
  end
  if R.Coord then if R.coordRestoreAllowed and mode~="solo" then R.Coord.restore() end;R.Coord.prune(R.now()) end
  R.lastChannel=channel()
  return true
end
function R.senderID(sender)
  local k=key(sender)
  if not k or not R.names then return end
  return R.names[k] or R.aliases[k] or nil
end
function R.queueMessage(k,msg)
  if not R.db or not R.db.share or not R.channel() or type(msg)~="string" or #msg>255 then return end
  -- Bounded latest-value queue. The key stays stable for state and each target.
  if not R.queue[k] then
    local n=0; for _ in pairs(R.queue) do n=n+1 end
    if n>=160 then return end
  end
  R.queue[k]={msg=msg,added=R.now()}
end
function R.flush()
  R.visibilityContext()
  if not R.registered or not R.channel() or not C_ChatInfo or R.chatLocked() then return end
  local now=R.now(); local selected,entry
  -- Prioritize own state and greetings, then oldest target observations.
  for _,k in ipairs({"hello","state","coord:p","coord:x","coord:n"}) do if R.queue[k] then selected=k;entry=R.queue[k];break end end
  if not entry then
    for k,item in pairs(R.queue) do if not entry or item.added<entry.added then selected=k;entry=item end end
  end
  if not entry then return end
  if now-entry.added>R.tradeTTL then R.queue[selected]=nil;return end
  local result=R.safe(C_ChatInfo.SendAddonMessage,R.prefix,entry.msg,R.channel())
  if result==0 then R.queue[selected]=nil; R.stats.sent=R.stats.sent+1
  elseif result==3 or result==8 or result==11 or result==nil then R.stats.blocked=R.stats.blocked+1
  else R.queue[selected]=nil; R.stats.blocked=R.stats.blocked+1 end
end
function R.lastBagIndex()
  -- Forever soul shards are reagents and can live in equipped bag 5.
  -- Never scan bank or reagent-bank containers.
  local equipped=number(NUM_TOTAL_EQUIPPED_BAG_SLOTS)
  local reagent=Enum and Enum.BagIndex and number(Enum.BagIndex.ReagentBag)
  local normal=number(NUM_BAG_SLOTS) or 4
  local last=math.max(equipped or normal,reagent or 5,normal)
  return math.min(5,math.max(4,math.floor(last)))
end
function R.scanBags()
  if not C_Container then return nil end
  local count={hs=0,ss=0,shards=0,items={}}
  for bag=0,R.lastBagIndex() do
    local slots=R.safe(C_Container.GetContainerNumSlots,bag)
    if type(slots)~="number" or slots<0 or slots>200 or (bag==0 and slots==0) then return nil end
    for slot=1,slots do
      local ok,info=pcall(C_Container.GetContainerItemInfo,bag,slot)
      if not ok or not R.clean(info) then return nil end
      if info~=nil then
        local itemID=number(field(info,"itemID"))
        if not itemID then return nil end
        local group=R.HSSet[itemID] and "hs" or R.SSSet[itemID] and "ss" or itemID==R.shard and "shards" or nil
        if group then
          local n=number(field(info,"stackCount"))
          if not n or n<1 then return nil end
          count[group]=count[group]+n
          count.items[itemID]=true
        end
      end
    end
  end
  return count
end
-- Independent owner-inventory reports: unreadable slots in an unrelated bag must not
-- wipe every count. The official count API includes the equipped reagent bag, excludes
-- bank (including reagent/account banks) and counts items rather than charges.
function R.itemCount(id)
  local n=C_Item and number(R.safe(C_Item.GetItemCount,id,false,false,false,false))
  if n and n>=0 and n<=1000 and n==math.floor(n) then return n end
end
function R.readSupplies(isLock)
  local scan=R.scanBags()
  local supplies={hs=-1,ss=-1,shards=-1,items={},sources={hs="unknown",ss="unknown",shards="unknown"}}
  if scan then
    supplies.items=scan.items
    for _,k in ipairs({"hs","ss","shards"}) do
      if scan[k]<=1000 then supplies[k]=scan[k];supplies.sources[k]="bags" end
    end
  end
  local function group(list,k)
    local total,complete=0,true
    for _,id in ipairs(list) do
      local n=R.itemCount(id)
      if n==nil then complete=false
      else total=total+n;if n>0 then supplies.items[id]=true end end
    end
    if complete and total<=1000 then
      -- A complete scanned bag proves a positive count even if item count is
      -- briefly stale. A complete item report may include newly equipped bags.
      if supplies[k]<0 or total>=supplies[k] then
        supplies[k]=total;supplies.sources[k]="itemCount"
      end
    end
  end
  group(R.HS,"hs")
  if isLock then
    group(R.SS,"ss")
    group({R.shard},"shards")
  end
  return supplies
end
-- Returns observed end time or unknown (-1). No other player's item API is used.
function R.cooldown(list,bag,kind,now)
  local saved=R.db.cooldowns[kind]
  if type(saved)=="number" and saved>now and saved<=now+(kind=="hs" and 125 or 1805) then return saved end
  local best,read=0,false
  if C_Item and C_Item.GetItemCooldown and bag then
    local localTime=R.safe(GetTime)
    if type(localTime)=="number" then
      for _,id in ipairs(list) do
        if bag.items[id] then
          local start,dur,enabled=R.safe(C_Item.GetItemCooldown,id)
          if type(start)=="number" and type(dur)=="number" and enabled==true then
            read=true
            if dur>=10 and dur<=(kind=="hs" and 125 or 1805) and start+dur>localTime then
              best=math.max(best,now+math.ceil(start+dur-localTime))
            end
          end
        end
      end
    end
  end
  if best>now then R.db.cooldowns[kind]=best;return best end
  if read then return 0 end
  return -1
end
function R.curseLearned(id)
  local c=R.curseByID[id]
  if not c or not c.exclusive or R.inCombat() or not C_SpellBook then return nil end
  local known=C_SpellBook.IsSpellKnown or C_SpellBook.IsSpellInSpellBook
  if type(known)~="function" then return nil end
  local unknown=false
  for _,spell in ipairs(c.ranks or {c.spell}) do
    local v=R.safe(known,spell);if v==true then return true elseif v~=false then unknown=true end
  end
  if not unknown then return false end
end
function R.portalStatus(now)
  now=now or R.now()
  if not R.isLock or R.inCombat() then return -1,0 end
  local cache=R.portalCache
  if cache and now-cache.at>=0 and now-cache.at<5 then return cache.cd,cache.cost end
  local function result(cd,cost)
    R.portalCache={at=now,cd=cd,cost=cost};return cd,cost
  end
  if not C_SpellBook or not C_Spell or not C_Spell.GetSpellCooldown then return result(-1,0) end
  local known=C_SpellBook.IsSpellKnown or C_SpellBook.IsSpellInSpellBook
  local spell,cost,uncertain
  for _,entry in ipairs({{437169,5},{437311,1}}) do
    local k=R.safe(known,entry[1])
    if k==true then spell,cost=entry[1],entry[2];break
    elseif k~=false then uncertain=true end
  end
  if not spell then return result(uncertain and -1 or -2,0) end
  local info=R.safe(C_Spell.GetSpellCooldown,spell)
  local start,dur,enabled=number(field(info,"startTime")),number(field(info,"duration")),bool(field(info,"isEnabled"))
  local t=number(R.safe(GetTime))
  if not start or not dur or not t or enabled~=true or start<0 or dur<0 or dur>7200 then return result(-1,cost) end
  if dur<=2 or start+dur<=t then return result(0,cost) end
  local rate=number(field(info,"modRate"))
  if rate and rate~=1 then return result(-1,cost) end
  return result(now+math.ceil(start+dur-t),cost)
end
function R.learnItemSpells(bag)
  if not C_Item or not C_Item.GetItemSpell then return end
  for id in pairs(bag.items) do
    local kind=R.HSSet[id] and "hs" or R.SSSet[id] and "ss"
    if kind then
      local _,spell=R.safe(C_Item.GetItemSpell,id)
      if type(spell)=="number" then R.itemSpells[spell]=kind end
    end
  end
end
function R.sample(force)
  if not R.me or not R.model.members[R.me] then return end
  local now=R.now()
  local bag=R.readSupplies(R.isLock)
  R.lastSupplies=bag
  if R.Session and R.isLock then R.Session.sample(bag) end
  R.learnItemSpells(bag)
  local s={t=now,hs=bag.hs,ss=R.isLock and bag.ss or -1,
    shards=R.isLock and bag.shards or -1,hcd=R.cooldown(R.HS,bag,"hs",now),
    scd=R.isLock and R.cooldown(R.SS,bag,"ss",now) or -1,curse=R.isLock and R.db.curse or "none"}
  M.state(R.model,R.me,s,now)
  local fingerprint=table.concat({s.hs,s.ss,s.shards,s.hcd,s.scd,s.curse},"|")
  if force or fingerprint~=R.lastFingerprint or not R.lastSentState or now-R.lastSentState>=25 then
    R.lastFingerprint=fingerprint;R.lastSentState=now
    R.queueMessage("state",M.encodeState(s))
  end
  if R.Coord then R.Coord.sampleIncoming(now) end
end
function R.castSucceeded(unit,spell,castGUID)
  if not R.clean(unit) or unit~="player" or not R.clean(spell) or type(spell)~="number" then return end
  if R.Session and R.isLock then R.Session.spell(spell,castGUID) end
  if R.isLock and (spell==437169 or spell==437311) then
    R.portalCache=nil
    if C_Timer and C_Timer.After and R.Coord then C_Timer.After(.3,function() R.portalCache=nil;R.Coord.resync(true) end) end
  end
  local kind=R.itemSpells[spell] or (R.SSAuraSet[spell] and "ss")
  if kind then
    R.db.cooldowns[kind]=R.now()+(kind=="hs" and 120 or 1800)
    R.scheduleSample(.2)
  end
end
-- UNIT_AURA payload is deliberately ignored; queries run only while readable and visible.
function R.readSS(unit)
  if R.auraRestricted() then return nil end
  if R.safe(UnitIsVisible,unit)~=true and unit~="player" then return nil end
  if not C_UnitAuras or not C_UnitAuras.GetUnitAuraBySpellID then return nil end
  local now,gtime=R.now(),R.safe(GetTime)
  if type(gtime)~="number" then return nil end
  local uncertain=false
  for _,id in ipairs(R.SSAuras) do
    -- Do not call a spell-specific query when the API declares the aura secret.
    if C_Secrets and C_Secrets.ShouldSpellAuraBeSecret and R.safe(C_Secrets.ShouldSpellAuraBeSecret,id)~=false then
      uncertain=true
    else
      local ok,a=pcall(C_UnitAuras.GetUnitAuraBySpellID,unit,id)
      if not ok or not R.clean(a) then uncertain=true
      elseif a~=nil then
        local expiry=number(field(a,"expirationTime")); local source=stringValue(field(a,"sourceUnit"))
        if expiry and expiry>gtime and expiry-gtime<=1805 then
          return now+math.ceil(expiry-gtime),source and R.playerGUID(source) or nil
        end
        uncertain=true
      end
    end
  end
  if uncertain then return nil end
  return 0
end
function R.scanAuras(sendAll)
  if not R.db or R.auraRestricted() then return end
  local now=R.now()
  for id,m in pairs(R.model.members) do
    if m.connected~=false and R.playerGUID(m.unit)==id then
      local expires,source=R.readSS(m.unit)
      if expires~=nil then
        local old=R.localAura[id]
        local a={t=now,expires=expires,source=source}
        R.localAura[id]=a
        M.aura(R.model,id,expires,source,now,now,true)
        -- Only active or removed previously observed SS are broadcast. No 40-player negative flood.
        if (expires>now or old and old.expires>0) and
           (sendAll or not old or math.abs(expires-old.expires)>2 or old.source~=source
             or (expires>now and now-(old.sent or 0)>=25)) then
          R.queueMessage("a:"..id,M.encodeAura(id,a)); a.sent=now
        else a.sent=old and old.sent or 0 end
      end
    end
  end
end
function R.replayReceipts()
  local now=R.now()
  for id,t in pairs(R.db.receipts) do
    if not M.guid(id) or not M.timeValid(t,now,R.tradeTTL) then R.db.receipts[id]=nil
    elseif R.isLock and R.me and R.model.members[id] then
      M.trade(R.model,R.me,id,t,now)
      R.queueMessage("g:"..id,M.encodeTrade(id,t))
    end
  end
end
function R.resync()
  if not R.db then return end
  R.refreshRoster();R.sample(true);R.replayReceipts();R.scanAuras(true)
  R.queueMessage("hello",M.hello())
  if R.Coord then R.Coord.resync(true) end
end
local function tradePartner()
  local id=R.playerGUID("npc")
  if id and R.model.members[id] then return id end
  local n,full=fullName("npc")
  return full and R.senderID(full) or n and R.senderID(n) or nil
end
function R.tradeOpen()
  R.trade={target=tradePartner(),opened=R.now(),offered=false,closed=false}
  R.tradeSnapshot()
end
function R.tradeSnapshot(change)
  local tr=R.trade
  if not tr or tr.closed or not tr.target or not R.isLock then return end
  local offered=false
  for i=1,6 do
    local link=R.safe(GetTradePlayerItemLink,i)
    if type(link)=="string" then
      local id=tonumber(link:match("item:(%d+)"))
      if R.HSSet[id] then offered=true end
    end
  end
  if change and tr.offered~=offered then tr.acceptedOffered=nil end
  tr.offered=offered
end
function R.tradeAccept(playerAccepted,targetAccepted)
  R.tradeSnapshot()
  local tr=R.trade
  if tr and R.clean(playerAccepted) and R.clean(targetAccepted) then
    if playerAccepted==1 or playerAccepted==true then tr.acceptedOffered=tr.offered end
  end
end
function R.tradeClosed()
  local tr=R.trade
  if tr and not tr.closed then tr.closed=true;tr.closedAt=R.now() end
end
function R.tradeResult(message)
  if not R.clean(message) or type(message)~="string" then return end
  local tr=R.trade
  if not tr then return end
  if message==ERR_TRADE_COMPLETE then
    R.trade=nil
    local now=R.now()
    if R.isLock and tr.target and (tr.offered or tr.acceptedOffered) and (not tr.closed or now-(tr.closedAt or 0)<=5) then
      if M.trade(R.model,R.me,tr.target,now,now) then
        R.db.receipts[tr.target]=now; R.stats.trades=R.stats.trades+1
        if R.Session then R.Session.trade() end
        if R.Coord then R.Coord.hsDelivered(tr.target) end
        R.queueMessage("g:"..tr.target,M.encodeTrade(tr.target,now))
      end
    end
    R.scheduleSample(.3)
  elseif message==ERR_TRADE_CANCELLED or message==ERR_TRADE_BAG_FULL or message==ERR_TRADE_TARGET_BAG_FULL
    or message==ERR_TRADE_MAX_COUNT_EXCEEDED or message==ERR_TRADE_TARGET_MAX_COUNT_EXCEEDED then
    R.trade=nil
  end
end
function R.receive(prefix,msg,chan,sender)
  if not R.db.share or not R.clean(prefix) or not R.clean(msg) or not R.clean(chan) or not R.clean(sender)
      or prefix~=R.prefix or chan~=R.channel() then return end
  local id=R.senderID(sender); if not id or id==R.me then return end
  local verb,p=M.decode(msg); local now=R.now();local ok=false
  if not verb then
    if R.Coord and R.Coord.receive(id,msg,now) then R.stats.received=R.stats.received+1 end
    return
  end
  if verb=="S" then ok=M.state(R.model,id,p,now)
  elseif verb=="G" then ok=M.trade(R.model,id,p.target,p.t,now)
  elseif verb=="A" and R.model.members[id] then
    ok=M.aura(R.model,p.target,p.expires,p.source,p.t,now,false)
  elseif verb=="H" then
    R.helloSeen=R.helloSeen or {}
    if now-(R.helloSeen[id] or 0)>5 then
      R.helloSeen[id]=now;R.sample(true);R.replayReceipts();R.scanAuras(true)
      if R.Coord then R.Coord.resync(true) end
    end
    ok=true
  end
  if ok then R.stats.received=R.stats.received+1 end
end
function R.scheduleSample(delay)
  if R.sampleScheduled then return end
  R.sampleScheduled=true
  C_Timer.After(delay or .25,function() R.sampleScheduled=false;R.sample() end)
end
function R.scheduleAura()
  if R.auraScheduled or R.auraRestricted() then return end
  R.auraScheduled=true
  C_Timer.After(.4,function() R.auraScheduled=false;R.scanAuras() end)
end
function R.print(s) if DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage("|cffc5a5f5Raid Lock:|r "..s) end end
function R.debug()
  local _,build,_,iface=R.safe(GetBuildInfo)
  local v=M.view(R.model,R.now())
  R.print(("v%s build=%s interface=%s group=%s auraRestricted=%s chatLocked=%s prefix=%s peers=%d/%d sent=%d recv=%d trades=%d blocked=%d errors=%d")
    :format(R.version,tostring(build),tostring(iface),tostring(R.channel()),tostring(R.auraRestricted()),tostring(R.chatLocked()),
      tostring(R.registered),v.lockReports,v.lockCount,R.stats.sent,R.stats.received,R.stats.trades,R.stats.blocked,R.stats.errors))
  local s=R.readSupplies(R.isLock)
  R.print(("inventory bags=0-%d HS=%d (%s) SS=%d (%s) shards=%d (%s) mode=%s hidden=%s"):format(
    R.lastBagIndex(),s.hs,s.sources.hs,s.ss,s.sources.ss,s.shards,s.sources.shards,R.groupMode(),tostring(R.manualHUD==false)))
  local mode,epoch=R.visibilityContext()
  R.print(("visibility mode=%s epoch=%s autoSolo=%s autoParty=%s autoRaid=%s manual=%s visible=%s"):format(mode,tostring(epoch),tostring(R.db.showSolo),tostring(R.db.showParty),tostring(R.db.showRaid),tostring(R.manualHUD),tostring(R.hudAllowed and R.hudAllowed())))
end
