local _, R = ...
-- Raid-scoped planning and declared summon tasks. No target selection, spell casting,
-- public chat messages, protected actions, or attempts to access restricted chat.
local C = {}
R.Coord = C
local M = R.Model
local TTL, DONE_GRACE, HEARTBEAT, REPLAY = 900, 10, 25, 10
local function hasGroup(mask,g) return type(mask)=="number" and type(g)=="number" and g>=1 and g<=8 and math.floor(mask/2^(g-1))%2==1 end
C.hasGroup=hasGroup
function C.groups(mask)
  local out={};for g=1,8 do if hasGroup(mask or 0,g) then out[#out+1]=g end end;return out
end
local function legacyGroup(mask) local gs=C.groups(mask);return #gs==1 and gs[1] or 0 end
local function groupMask(g) return g==0 and 0 or math.floor(2^(g-1)) end
local UTILITY={none=true,imp=true,banish=true,spelllock=true,devour=true,fear=true}
C.utilityChoices={"none","imp","banish","spelllock","devour","fear"}

local function roster() return R.model and R.model.members or {} end
local function member(id, model)
  return M.guid(id) and (model and model.members or roster())[id] or nil
end
local function activeMember(id, model)
  local m=member(id,model)
  return m and m.connected~=false and m or nil
end
local function isWarlock(id,model)
  local m=activeMember(id,model)
  return m and m.class=="WARLOCK"
end
local function grouped()
  return R.channel and R.channel()~=nil
end
local function sharing() return R.db and R.db.share==true and grouped() end
local function integer(x,lo,hi) return type(x)=="number" and x==math.floor(x) and x>=lo and x<=hi end
local function newer(a,b)
  return not b or a.t>b.t or (a.t==b.t and a.seq>b.seq)
end
local function later(a,b)
  return a and (not b or a.t>b.t or a.t==b.t and (a.actor==b.actor and a.seq>b.seq))
end
local function stamp(now)
  -- A local sequence disambiguates changes within the same server second.
  C.seq=(C.seq or 0)%1000000+1
  return {t=now,seq=C.seq,actor=R.me}
end
local function qwire(target,e,kind)
  return table.concat({R.protocol,kind or "Q",e.t,e.seq,target,e.op},"|")
end
local function xwire(e)
  return table.concat({R.protocol,"X",e.t,e.seq,e.group,e.target or "-"},"|")
end
local function qsend(target,e,kind,relay)
  kind=kind or "Q"
  if not sharing() then return end
  local suffix=e.op=="R" and "r" or (e.op=="C" or e.op=="U" or e.op=="I") and "c" or "d"
  if e.actor==R.me then
    R.queueMessage("coord:"..kind:lower()..":"..target..":"..suffix,qwire(target,e,kind))
  elseif relay and (e.op=="R" or e.op=="D") then
    -- Witness reports are explicitly distinct from an original sender's operation.
    R.queueMessage("coord:y:"..kind..":"..target..":"..suffix,
      table.concat({R.protocol,"Y",e.t,e.seq,target,e.op,kind,e.actor},"|"))
  end
end
local function xsend(e)
  if sharing() and e.actor==R.me then
    R.queueMessage("coord:x",xwire(e))
    R.queueMessage("coord:p",table.concat({R.protocol,"P",e.t,e.seq,e.mask,e.target or "-",e.reserve,
      e.portal,e.portalCost,e.portalPlan and 1 or 0,e.utility,e.mark,e.noCurse and 1 or 0},"|"))
  end
end

function C.reset()
  C.queue,C.hsQueue,C.plans,C.incoming={},{},{},{};C.nearChecks={}
  C.resume=nil
  C.myHSGroup,C.myHSMask,C.mySSTarget=0,0,nil
  C.myPortal,C.myUtility,C.myMark=false,"none",0
  if R.db then R.db.coordResume=nil end
  C.lastHeartbeat,C.lastReplay,C.lastIncoming=nil,nil,nil
  -- Keep the local sequence across transitions so a newer local change in the
  -- same second retains its order.
end
function C.init()
  local saved=R.db and R.db.coordResume
  C.reset();C.resume=saved
end
local function ensure()
  if not C.queue then C.reset() end
end
local function bucket(kind) return kind=="J" and C.hsQueue or C.queue end
local function slot(target,kind)
  local q=bucket(kind)
  local s=q[target]
  if not s then s={requests={},claims={},done=nil};q[target]=s end
  return s
end
local function liveEntry(s,now,model)
  if not s then return end
  local t
  for actor,e in pairs(s.requests) do
    if M.timeValid(e.t,now,TTL) and later(e,s.done) then
      if not t or t>e.t then t=e.t end
    end
  end
  if not t then return end
  local winner
  for actor,e in pairs(s.claims) do
    -- Claims may reach another member a moment before their request. A claim
    -- older than the active request by >5 seconds cannot own the new request.
    if (e.op=="C" or e.op=="I") and isWarlock(actor,model) and M.timeValid(e.t,now,TTL)
        and e.t>=t-5 and later(e,s.done) then
      if not winner or e.t<winner.t or e.t==winner.t and e.actor<winner.actor then winner=e end
    end
  end
  return t,winner and winner.actor or nil,winner and winner.op=="I" or false
end
local function applyQ(id,target,e,now,kind,witness)
  if (not witness and not activeMember(id) or witness and not M.guid(id)) or not activeMember(target) or not M.timeValid(e.t,now,TTL)
      or not integer(e.seq,1,1000000) then return false end
  if e.op=="R" or e.op=="D" then
    if id~=target and (not witness or activeMember(id)) and not isWarlock(id) then return false end
  elseif e.op=="C" or e.op=="U" or e.op=="I" and kind~="J" then
    if not isWarlock(id) then return false end
  else return false end
  ensure()
  local s=slot(target,kind)
  e.actor=id
  if e.op=="R" then
    if not later(e,s.done) or not newer(e,s.requests[id]) then return false end
    if not s.requests[id] then
      local count=0;for _ in pairs(s.requests) do count=count+1 end
      if count>=48 then return false end
    end
    s.requests[id]=e
  elseif e.op=="C" or e.op=="U" or e.op=="I" then
    if not later(e,s.done) or not newer(e,s.claims[id]) then return false end
    s.claims[id]=e
  else
    -- Close is a declaration by a current group warlock or the requester.
    -- Do not infer remote authorization from an incomplete/order-dependent
    -- local claim history. The local UI enforces worker/requester ownership.
    -- Concurrent closes choose a stable actor order; a same-second request
    -- from a different sender cannot undo it.
    if s.done and (e.t<s.done.t or e.t==s.done.t and
      (id==s.done.actor and e.seq<=s.done.seq or id~=s.done.actor and id>s.done.actor)) then return false end
    s.done=e
  end
  return true
end
local function applyX(id,e,now)
  if not isWarlock(id) or not M.timeValid(e.t,now,R.peerTTL)
      or not integer(e.seq,1,1000000) or not integer(e.mask,0,255)
      then return false end
  if e.target and not member(e.target) then e.target=nil end
  ensure();e.actor=id
  local old=C.plans[id]
  if not newer(e,old) and not (old and e.ext and not old.ext and e.t==old.t and e.seq==old.seq) then return false end
  e.group=legacyGroup(e.mask)
  C.plans[id]=e
  return true
end

function C.receive(id,msg,now)
  if not sharing() or not R.clean(id) or not R.clean(msg) or type(msg)~="string" or #msg>255 then return false end
  if not activeMember(id) or id==R.me then return false end
  now=now or R.now()
  local f={}
  for s in (msg.."|"):gmatch("(.-)|") do f[#f+1]=s;if #f>13 then return false end end
  if f[1]~=R.protocol then return false end
  local function num(s)
    if type(s)=="string" and #s<=11 and s:match("^%-?%d+$") then return tonumber(s) end
  end
  if f[2]=="N" and #f==5 then
    local t,expires=num(f[3]),num(f[4])
    if not M.timeValid(t,now,30) or not integer(expires,0,now+180) or expires~=0 and expires<t
        or f[5]~="-" and not M.guid(f[5]) then return false end
    ensure()
    local prev=C.incoming[id]
    if prev and (prev.t>t or prev.t==t and prev.expires==0 and expires>0) then return false end
    C.incoming[id]={t=t,expires=expires,source=f[5]~="-" and member(f[5]) and f[5] or nil,
      hadPending=expires>0 or prev and prev.hadPending or false}
    return true
  end
  local t,seq=num(f[3]),num(f[4])
  if not t or not seq then return false end
  if (f[2]=="Q" or f[2]=="J") and #f==6 and M.guid(f[5]) then
    return applyQ(id,f[5],{t=t,seq=seq,op=f[6]},now,f[2])
  elseif f[2]=="Y" and #f==8 and isWarlock(id) and M.guid(f[5]) and M.guid(f[8])
      and (f[6]=="R" or f[6]=="D") and (f[7]=="Q" or f[7]=="J") then
    -- A current warlock can relay a previously observed request or close only.
    -- Claims are never relayed and always belong to an authenticated sender.
    return applyQ(f[8],f[5],{t=t,seq=seq,op=f[6]},now,f[7],true)
  elseif f[2]=="X" and #f==6 then
    local g=num(f[5])
    if not integer(g,0,8) or (f[6]~="-" and not M.guid(f[6])) then return false end
    return applyX(id,{t=t,seq=seq,mask=groupMask(g),target=f[6]~="-" and f[6] or nil},now)
  elseif f[2]=="P" and (#f==12 or #f==13) then
    local mask,reserve,portal,cost,provider,mark=num(f[5]),num(f[7]),num(f[8]),num(f[9]),num(f[10]),num(f[12])
    local noCurse=0;if #f==13 then noCurse=num(f[13]) end
    if not integer(mask,0,255) or not integer(reserve,0,40) or not integer(portal,-2,now+7205)
        or not integer(cost,0,5) or not integer(provider,0,1) or not UTILITY[f[11]] or not integer(mark,0,8) or not integer(noCurse,0,1)
        or f[6]~="-" and not M.guid(f[6]) then return false end
    return applyX(id,{t=t,seq=seq,mask=mask,target=f[6]~="-" and f[6] or nil,ext=true,reserve=reserve,
      portal=portal,portalCost=cost,portalPlan=provider==1,utility=f[11],mark=mark,noCurse=noCurse==1},now)
  end
  return false
end

function C.prune(now)
  ensure();now=now or R.now()
  if C.resume and (type(C.resume)~="table" or not M.timeValid(C.resume.at,now,120)) then C.resume=nil end
  for _,q in ipairs({C.queue,C.hsQueue}) do for target,s in pairs(q) do
    if not member(target) then q[target]=nil
    else
      for _,bucket in ipairs({s.requests,s.claims}) do
        for actor,e in pairs(bucket) do
          if (bucket==s.claims and not member(actor)) or not M.timeValid(e.t,now,TTL) then bucket[actor]=nil end
        end
      end
      -- Keep the completion tombstone even if its author leaves, until TTL.
      if s.done and not M.timeValid(s.done.t,now,TTL) then s.done=nil end
      if not next(s.requests) and not next(s.claims) and not s.done then q[target]=nil end
    end
  end end
  for actor,e in pairs(C.plans) do
    if not isWarlock(actor) or (actor~=R.me and not M.timeValid(e.t,now,R.peerTTL)) then
      C.plans[actor]=nil
    elseif e.target and not member(e.target) then e.target=nil end
  end
  for id,e in pairs(C.incoming) do if not member(id) or not M.timeValid(e.t,now,30) then C.incoming[id]=nil end end
  if C.mySSTarget and not member(C.mySSTarget) then C.mySSTarget=nil;C.lastHeartbeat=nil end
end
function C.clearRemote()
  ensure()
  for _,q in ipairs({C.queue,C.hsQueue}) do for target,s in pairs(q) do
    for _,bucket in ipairs({s.requests,s.claims}) do
      for actor in pairs(bucket) do if actor~=R.me then bucket[actor]=nil end end
    end
    if s.done and s.done.actor~=R.me then
      -- Do not let formerly closed local requests reappear on privacy toggle.
      for actor,e in pairs(s.requests) do if not later(e,s.done) then s.requests[actor]=nil end end
      for actor,e in pairs(s.claims) do if not later(e,s.done) then s.claims[actor]=nil end end
      s.done=nil
    end
    if not next(s.requests) and not next(s.claims) and not s.done then q[target]=nil end
  end end
  for actor in pairs(C.plans) do if actor~=R.me then C.plans[actor]=nil end end
  C.incoming={};C.lastIncoming=nil
  C.lastHeartbeat,C.lastReplay=nil,nil
  if R.db then R.db.coordResume=nil end
end
-- The recipient's readable confirmation dialog is optional evidence only.
-- A closed dialog does not tell us whether the summon was accepted or declined.
function C.sampleIncoming(now)
  ensure();if not sharing() or not activeMember(R.me) or not R.safe or not C_SummonInfo or R.inCombat and R.inCombat() then return end
  local seconds=R.safe(C_SummonInfo.GetSummonConfirmTimeLeft)
  if type(seconds)~="number" or seconds~=seconds or seconds<0 or seconds>175 then return end
  now=now or R.now();local expires=seconds>0 and now+math.ceil(seconds) or 0
  local prev=C.incoming[R.me]
  if expires==0 and (not prev or prev.expires==0) then return end
  local name=seconds>0 and R.safe(C_SummonInfo.GetSummonConfirmSummoner) or nil
  local source=type(name)=="string" and R.senderID and R.senderID(name) or nil
  local changed=not prev or source~=prev.source or math.abs(expires-prev.expires)>2
  local had=expires>0 or prev and prev.hadPending
  C.incoming[R.me]={t=now,expires=expires,source=source,hadPending=had}
  if changed or expires>0 and (not C.lastIncoming or now-C.lastIncoming>=15) then
    R.queueMessage("coord:n",table.concat({R.protocol,"N",now,expires,source or "-"},"|"));C.lastIncoming=now
  end
end
local function ownPlan(now)
  local e=stamp(now);e.mask,e.target=C.myHSMask,C.mySSTarget;e.ext=true
  e.reserve=0 -- retired; retain neutral legacy wire field
  e.portal,e.portalCost=-1,0
  if R.portalStatus then e.portal,e.portalCost=R.portalStatus(now) end
  e.portalPlan,e.utility,e.mark=C.myPortal,C.myUtility,C.myMark
  e.noCurse=R.db.noCurseDuty==true
  return e
end
function C.resync(force)
  ensure();if C.resume or not activeMember(R.me) then return end
  local now=R.now();C.prune(now);if C.checkArrivals then C.checkArrivals(now) end
  if not sharing() then return end
  if isWarlock(R.me) and (force or not C.lastHeartbeat or now-C.lastHeartbeat>=HEARTBEAT) then
    local e=ownPlan(now)
    applyX(R.me,e,now);xsend(e);C.lastHeartbeat=now
  end
  if force and (not C.lastReplay or now-C.lastReplay>=REPLAY) then
    C.lastReplay=now
    -- Original operations retain their timestamps. A current warlock
    -- witness may relay a request/tombstone, but NEVER another actor's claim.
    local function backupWitness(origin)
      if not isWarlock(R.me) then return false end
      if not activeMember(origin) then return true end
      for id,e in pairs(C.plans) do
        if id~=origin and id<R.me and isWarlock(id) and e.ext and M.timeValid(e.t,now,R.peerTTL) then return false end
      end
      return true
    end
    for _,kind in ipairs({"Q","J"}) do for target,s in pairs(bucket(kind)) do
      local t=liveEntry(s,now)
      local r,c,d=s.requests[R.me],s.claims[R.me],s.done
      if t and r and later(r,d) then qsend(target,r,kind) end
      if t and c and later(c,d) then qsend(target,c,kind) end
      if d then qsend(target,d,kind,backupWitness(d.actor)) end
      if t and not r and isWarlock(R.me) then
        local oldest
        for actor,e in pairs(s.requests) do
          if backupWitness(actor) and later(e,d) and M.timeValid(e.t,now,TTL)
              and (not oldest or e.t<oldest.t or e.t==oldest.t and actor<oldest.actor) then oldest=e end
        end
        if oldest then qsend(target,oldest,kind,true) end
      end
    end end
  end
end
local function localQ(target,op,now,eventTime,kind)
  if not grouped() or not activeMember(R.me) then return false end
  local e=stamp(eventTime or now);e.op=op
  if applyQ(R.me,target,e,now,kind) then qsend(target,e,kind);return true end
  return false
end
function C.request(target,kind)
  ensure();if not R.clean(target) or not activeMember(target) then return false end
  local now=R.now()
  if liveEntry(bucket(kind)[target],now) then return false end
  return localQ(target,"R",now,nil,kind)
end
function C.claim(target,kind)
  ensure();if not R.clean(target) or not activeMember(target) or not isWarlock(R.me) then return false end
  local now=R.now();local t,owner=liveEntry(bucket(kind)[target],now)
  if not t or owner or (kind~="J" and C.summonRange and C.summonRange(target)=="near") then return false end
  return localQ(target,"C",now,nil,kind)
end
function C.release(target,kind)
  ensure();if not R.clean(target) or not activeMember(target) then return false end
  local now=R.now();local s=bucket(kind)[target];local t,owner=liveEntry(s,now)
  local own=s and s.claims[R.me]
  if not t or not own or (own.op~="C" and own.op~="I") or not later(own,s.done) then return false end
  return localQ(target,"U",now,nil,kind)
end
local function close(target,completed,kind)
  ensure();if not R.clean(target) or not activeMember(target) then return false end
  local now=R.now();local s=bucket(kind)[target];local t,owner=liveEntry(s,now)
  if not t then return false end
  -- Only finish an unclaimed task or the task we took. Its original requester
  -- may cancel their own request even if a different warlock claimed it.
  if completed then
    if not isWarlock(R.me) or owner and owner~=R.me then return false end
  elseif R.me~=target and (not isWarlock(R.me) or owner and owner~=R.me) then return false end
  -- Accepted observations may be at most five seconds ahead of our local
  -- clock. Close them at the latest observed request time to avoid counting a
  -- task that would remain active after closing.
  local closeTime=now
  for actor,e in pairs(s.requests) do
    if later(e,s.done) and M.timeValid(e.t,now,TTL) then closeTime=math.max(closeTime,e.t) end
  end
  if not localQ(target,"D",now,closeTime,kind) or liveEntry(s,now) then return false end
  if completed and kind~="J" and R.Session and R.Session.summon then
    R.Session.summon()
  end
  return true
end
function C.complete(target) return close(target,true) end
function C.cancel(target) return close(target,false) end
-- The claiming warlock may declare completion after two separated positive
-- observations after the invitation. Do not remove unclaimed tasks globally
-- merely because one of several warlocks happens to stand near the target.
function C.checkArrivals(now)
  ensure();now=now or R.now()
  if not R.isLock or not grouped() then return end
  C.nearChecks=C.nearChecks or {}
  for target,s in pairs(C.queue) do
    local t,owner,invited=liveEntry(s,now)
    local prior=C.nearChecks[target]
    if t and owner==R.me and invited and C.summonRange(target)=="near" then
      if prior and prior.request==t and now-prior.at>=2 then C.complete(target);C.nearChecks[target]=nil
      elseif not prior or prior.request~=t then C.nearChecks[target]={request=t,at=now} end
    else C.nearChecks[target]=nil end
  end
  for target in pairs(C.nearChecks) do if not C.queue[target] then C.nearChecks[target]=nil end end
end
function C.requestHS(target) return C.request(target,"J") end
function C.claimHS(target) return C.claim(target,"J") end
function C.releaseHS(target) return C.release(target,"J") end
function C.completeHS(target) return close(target,true,"J") end
function C.cancelHS(target) return close(target,false,"J") end
function C.invite(target)
  ensure();if not R.clean(target) or not isWarlock(R.me) then return false end
  local now=R.now();local t,owner=liveEntry(C.queue[target],now)
  if not t or owner~=R.me then return false end
  local own=C.queue[target].claims[R.me];if not own or own.op=="I" then return false end
  return localQ(target,"I",now,own.t)
end
function C.hsDelivered(target)
  -- A successful observed trade by ANY warlock closes the explicit request.
  -- Delivery is never a claim about continued remote inventory.
  ensure();local now=R.now();local s=C.hsQueue[target]
  if not liveEntry(s,now) then return false end
  for _,e in pairs(s.requests) do if M.timeValid(e.t,now,TTL) then now=math.max(now,e.t) end end
  return localQ(target,"D",R.now(),now,"J")
end

-- Match literal summon keywords within readable group chat, not Lua patterns.
-- The HS compatibility path remains exact.
local hsRequests={["hs"]=true,["hs pls"]=true,["hs please"]=true,["healthstone"]=true,["healthstone pls"]=true,["хс"]=true,["хс плиз"]=true,["нужен хс"]=true,["камень здоровья"]=true}
local upper="АБВГДЕЁЖЗИЙКЛМНОПРСТУФХЦЧШЩЪЫЬЭЮЯ"
local lower="абвгдеёжзийклмнопрстуфхцчшщъыьэюя"
local Cyrillic={}
for i=1,#upper,2 do Cyrillic[upper:sub(i,i+1)]=lower:sub(i,i+1) end
local function normalized(s)
  -- Lua's byte-oriented lower() does not fold Cyrillic.
  return (s:lower():gsub("[\208\209][\128-\191]",function(c) return Cyrillic[c] or c end)
    :gsub("^%s+",""):gsub("[%s!?.]+$",""):gsub("%s+"," "))
end
-- Treat Latin/Cyrillic text as words and common punctuation as separators.
local function words(s)
  return normalized(s):gsub("—"," "):gsub("–"," "):gsub("«"," "):gsub("»"," "):gsub("…"," ")
    :gsub("[^%w\128-\255]+"," "):gsub("^ +",""):gsub(" +$",""):gsub(" +"," ")
end
local ignored={port=true,["порт"]=true,please=true,pls=true,["плиз"]=true,["пожалуйста"]=true}
function C.migrateSummonPatterns(config)
  if type(config)~="string" or config==R.legacySummonKeywords then return R.defaults.summonKeywords end
  local list,seen={},{}
  for phrase in config:gmatch("[^;\n]+") do
    local entry=words(phrase)
    local keep,parts=true,{}
    for token in entry:gmatch("%S+") do
      if token=="port" or token=="порт" then keep=false
      elseif not ignored[token] then parts[#parts+1]=token end
    end
    entry=table.concat(parts," ")
    if keep and entry~="" and not seen[entry] then seen[entry]=true;list[#list+1]=entry end
  end
  return #list>0 and table.concat(list,"; ") or R.defaults.summonKeywords
end
function C.summonMatch(text,config)
  if not R.clean(text) or type(text)~="string" or #text>255 then return false end
  local norm=words(text)
  if norm=="" then return false end
  norm=" "..norm.." "
  config=R.clean(config) and type(config)=="string" and #config<=512 and config or R.defaults.summonKeywords
  for phrase in config:gmatch("[^;\n]+") do
    local entry=words(phrase)
    if entry~="" and not ignored[entry] and norm:find(" "..entry.." ",1,true) then return true end
  end
  return false
end
-- Range is local to this warlock, not a raid-wide position. Never interpret
-- an inaccessible result, missing token, or not-visible unit as proof of distance.
function C.summonRange(id,model)
  local m=activeMember(id,model)
  if not m or not R.isLock or (R.inCombat and R.inCombat()) or not m.unit or not R.playerGUID or not R.safe or R.playerGUID(m.unit)~=id then return "unknown" end
  if id==R.me then return "near" end
  local near,checked=R.safe(UnitInRange,m.unit)
  if checked==true and near==true then return "near" end
  if checked==true and near==false then return "far" end
  local interact=R.safe(CheckInteractDistance,m.unit,4)
  if interact==true or interact==1 then return "near" end
  return "unknown"
end
function C.chat(text,sender)
  if not R.db or not grouped() or not isWarlock(R.me)
      or not R.clean(text) or not R.clean(sender)
      or type(text)~="string" or #text>255 or type(sender)~="string" or #sender>100 then return false end
  local norm=normalized(text)
  local kind=R.db.parseHSChat and hsRequests[norm] and "J" or R.db.parseSummonChat and C.summonMatch(norm,R.db.summonKeywords) and "Q"
  if not kind then return false end
  local target=R.senderID and R.senderID(sender)
  if not target or not activeMember(target) then return false end
  if kind=="Q" and C.summonRange(target)=="near" then return false end
  ensure();local s=bucket(kind)[target];local now=R.now()
  if s and s.done and now-s.done.t<=DONE_GRACE then return false end
  return C.request(target,kind)
end

local function setPlan(mask,target)
  ensure();if not grouped() or not isWarlock(R.me) or not integer(mask,0,255)
      or target and not member(target) then return false end
  local now=R.now();local e=ownPlan(now);e.mask,e.target=mask,target
  if not applyX(R.me,e,now) then return false end
  C.myHSMask,C.myHSGroup,C.mySSTarget=mask,legacyGroup(mask),target
  xsend(e);C.lastHeartbeat=now;return true
end
function C.setHSGroup(group)
  ensure();if not R.clean(group) or not integer(group,0,8) then return false end
  return setPlan(groupMask(group),C.mySSTarget)
end
function C.setSSTarget(target)
  ensure();if not R.clean(target) then return false end
  if target=="" then target=nil end
  if target and not activeMember(target) then return false end
  return setPlan(C.myHSMask,target)
end

function C.toggleHSGroup(g)
  if not R.clean(g) or not integer(g,1,8) then return false end
  ensure();local bit=groupMask(g)
  return setPlan(C.myHSMask+(hasGroup(C.myHSMask,g) and -bit or bit),C.mySSTarget)
end
function C.togglePortal()
  ensure();if not grouped() or not isWarlock(R.me) then return false end
  C.myPortal=not C.myPortal;return setPlan(C.myHSMask,C.mySSTarget)
end
function C.cycleUtility()
  ensure();if not grouped() or not isWarlock(R.me) then return false end
  local i=1;for j,k in ipairs(C.utilityChoices) do if k==C.myUtility then i=j;break end end
  C.myUtility=C.utilityChoices[i%#C.utilityChoices+1]
  return setPlan(C.myHSMask,C.mySSTarget)
end
function C.cycleMark()
  ensure();if not grouped() or not isWarlock(R.me) then return false end
  C.myMark=(C.myMark+1)%9;return setPlan(C.myHSMask,C.mySSTarget)
end

-- Resume only after a short UI reload into the same known group (token
-- when available, otherwise exact roster + category). No persistent ledger.
local function signature()
  local ids={};for id in pairs(roster()) do if M.guid(id) then ids[#ids+1]=id else return end end
  table.sort(ids);return #ids>1 and table.concat(ids,",") or nil
end
function C.save()
  if not R.db or not grouped() or not C.queue then return end
  local sig=signature();if not sig then R.db.coordResume=nil;return end
  local queues={}
  for _,kind in ipairs({"Q","J"}) do
    queues[kind]={}
    for target,s in pairs(bucket(kind)) do
      local out={requests={},claims={}}
      for _,k in ipairs({"requests","claims"}) do for id,e in pairs(s[k]) do
        if R.db.share or id==R.me then out[k][id]=e end
      end end
      if s.done and (R.db.share or s.done.actor==R.me) then out.done=s.done end
      queues[kind][target]=out
    end
  end
  R.db.coordResume={at=R.now(),sig=sig,token=R.contextToken,category=R.contextCategory,
    mask=C.myHSMask,target=C.mySSTarget,portal=C.myPortal,utility=C.myUtility,mark=C.myMark,seq=C.seq,queues=queues}
end
function C.restore()
  local saved=C.resume;if not saved then return false end
  C.resume=nil
  local now=R.now();local sig=signature()
  if type(saved)~="table" or not grouped() or not sig or not M.timeValid(saved.at,now,120)
      or saved.category~=R.contextCategory or saved.sig~=sig
      or saved.token and R.contextToken and saved.token~=R.contextToken then return false end
  if not integer(saved.mask,0,255) or not integer(saved.mark,0,8) or not UTILITY[saved.utility] then return false end
  if isWarlock(R.me) then
    C.myHSMask,C.myHSGroup=saved.mask,legacyGroup(saved.mask)
    C.mySSTarget=activeMember(saved.target) and saved.target or nil
    C.myPortal,C.myUtility,C.myMark=saved.portal==true,saved.utility,saved.mark
  end
  if integer(saved.seq,0,1000000) then C.seq=math.max(C.seq or 0,saved.seq) end
  for _,kind in ipairs({"Q","J"}) do
    local q=type(saved.queues)=="table" and saved.queues[kind]
    if type(q)=="table" then for target,s in pairs(q) do
      if activeMember(target) and type(s)=="table" then
        for _,k in ipairs({"requests","claims"}) do
          if type(s[k])=="table" then for actor,e in pairs(s[k]) do
            if type(e)=="table" and M.guid(actor) and (R.db.share or actor==R.me)
                and (k=="requests" and e.op=="R" or k=="claims" and (e.op=="C" or e.op=="U" or e.op=="I"))
                and M.timeValid(e.t,now,TTL) and integer(e.seq,1,1000000) then
              applyQ(actor,target,{t=e.t,seq=e.seq,op=e.op},now,kind,k=="requests" and not activeMember(actor))
            end
          end end
        end
        local d=s.done
        if type(d)=="table" and M.guid(d.actor) and (R.db.share or d.actor==R.me) and M.timeValid(d.t,now,TTL) then
          applyQ(d.actor,target,{t=d.t,seq=d.seq,op="D"},now,kind,not activeMember(d.actor))
        end
      end
    end end
  end
  C.lastHeartbeat,C.lastReplay=nil,nil
  return true
end
local function sortName(a,b)
  if a.name==b.name then return a.id<b.id end
  return a.name<b.name
end
function C.view(model,now)
  ensure();model=model or R.model;now=now or R.now()
  local v={summons={},hsRequests={},hsClaims={},ssPlans={},hsMissingGroups={},hsMine={},hsConflict=false,portals={},utilities={},plans={},
    myHSGroup=C.myHSGroup,myHSMask=C.myHSMask,mySSTarget=C.mySSTarget,myPortal=C.myPortal,myUtility=C.myUtility,myMark=C.myMark}
  if not model or not model.members then return v end
  local hsCount,ssCount,groups={}, {}, {}
  for _,m in pairs(model.members) do
    if m.connected~=false and integer(m.subgroup,1,8) then groups[m.subgroup]=true end
  end
  for _,kind in ipairs({"Q","J"}) do for target,s in pairs(bucket(kind)) do
    local m=activeMember(target,model)
    local t,actor,invited=liveEntry(s,now,model)
    if m and t then
      local claim=actor and activeMember(actor,model)
      local out=kind=="J" and v.hsRequests or v.summons
      local incoming=kind=="Q" and C.incoming[target]
      local evidence=incoming and M.timeValid(incoming.t,now,30) and incoming.t>=t-5 and (incoming.expires>now and "pending" or incoming.hadPending and "ended") or nil
      out[#out+1]={id=target,name=m.name,class=m.class,role=m.role,t=t,claimedBy=actor,claimName=claim and claim.name,invited=invited,
        evidence=evidence,inviteExpires=evidence=="pending" and incoming.expires or nil,range=kind=="Q" and C.summonRange(target,model) or nil}
    end
  end end
  local plans={}
  for id,e in pairs(C.plans) do
    -- Only fresh assignments from warlocks currently in this raid. A fresh
    -- plan is also evidence that the sender has the updated module.
    if isWarlock(id,model) and (id==R.me or M.timeValid(e.t,now,R.peerTTL)) then plans[id]=e end
  end
  if isWarlock(R.me,model) then
    local localPlan=plans[R.me] or {}
    local portal,cost=localPlan.portal,localPlan.portalCost
    if R.portalStatus then portal,cost=R.portalStatus(now) end
    plans[R.me]={mask=C.myHSMask,group=C.myHSGroup,target=C.mySSTarget,t=now,actor=R.me,
      reserve=0,portal=portal,portalCost=cost,
      portalPlan=C.myPortal,utility=C.myUtility,mark=C.myMark,ext=true,noCurse=R.db and R.db.noCurseDuty==true}
  end
  v.plans=plans
  for id,e in pairs(plans) do
    for _,g in ipairs(C.groups(e.mask)) do hsCount[g]=(hsCount[g] or 0)+1 end
    if e.target and activeMember(e.target,model) then ssCount[e.target]=(ssCount[e.target] or 0)+1 end
  end
  for id,e in pairs(plans) do
    local m=activeMember(id,model)
    local gs=C.groups(e.mask);local conflict=false
    for _,g in ipairs(gs) do if hsCount[g]>1 then conflict=true end end
    v.hsClaims[#v.hsClaims+1]={id=id,name=m.name,group=e.group,mask=e.mask,groups=gs,conflict=conflict}
    if e.portal~=nil or e.portalPlan then v.portals[#v.portals+1]={id=id,name=m.name,cd=e.portal,cost=e.portalCost,assigned=e.portalPlan} end
    if e.utility and e.utility~="none" then v.utilities[#v.utilities+1]={id=id,name=m.name,utility=e.utility,mark=e.mark or 0} end
    if conflict and id==R.me then v.hsConflict=true end
    local target=e.target and activeMember(e.target,model)
    if target then
      local a=model.auras and model.auras[e.target]
      local observed,stale,status,source=nil,nil,"unknown",nil
      if a then
        stale=now-a.t>R.auraFresh or (R.auraRestricted and R.auraRestricted()) or false
        if a.expires>now then
          source=a.source
          if source==id then observed=true;status="own"
          elseif source then status="other" else status="activeUnknown" end
        elseif not stale and a.direct then observed=false;status="missing" end
      end
      if stale then status="unknown" end
      local p=M.fresh(model,id,now);local cd=p and p.scd or -1
      local backup
      if status=="missing" and cd>now then
        for wid,wm in pairs(model.members) do
          local wp=M.fresh(model,wid,now)
          if wid~=id and wm.class=="WARLOCK" and wp and wp.scd>=0 and wp.scd<=now and wp.ss>0
              and (not backup or wid<backup.id) then backup={id=wid,name=wm.name} end
        end
      end
      v.ssPlans[#v.ssPlans+1]={id=id,name=m.name,target=e.target,targetName=target.name,
        conflict=ssCount[e.target]>1,observed=observed,observedStale=stale,status=status,source=source,
        expires=a and a.expires,cd=cd,backup=backup}
    end
  end
  for n=1,8 do if groups[n] and not hsCount[n] then v.hsMissingGroups[#v.hsMissingGroups+1]=n end end
  -- Explicit claims override group routing; group 0 covers only unreserved
  -- subgroups when others have assignments. With no assignments it covers all.
  local function route(id)
    local m=model.members[id];local owners={}
    if not m then return owners end
    for wid,e in pairs(plans) do if hasGroup(e.mask or 0,m.subgroup) then owners[#owners+1]=wid end end
    if #owners==0 then for wid,e in pairs(plans) do if (e.mask or 0)==0 then owners[#owners+1]=wid end end end
    table.sort(owners);return owners
  end
  v.hsOwner={};v.hsWork={};v.hsUnallocated=0;local explicit={}
  for _,r in ipairs(v.hsRequests) do explicit[r.id]=r end
  local function allocate(row)
    local m=model.members[row.id];if not m or m.connected==false then return end
    local request=explicit[row.id];local owners=route(row.id)
    local owner=request and request.claimedBy
    if not owner then
      for _,wid in ipairs(owners) do if not owner or (v.hsWork[wid] or 0)<(v.hsWork[owner] or 0) then owner=wid end end
    end
    if owner then v.hsOwner[row.id]=owner;v.hsWork[owner]=(v.hsWork[owner] or 0)+1 else v.hsUnallocated=v.hsUnallocated+1 end
    if owner==R.me or not owner and C.myHSMask==0 then v.hsMine[#v.hsMine+1]=row end
  end
  local priority={TANK=1,HEALER=2,DAMAGER=3,NONE=4}
  local function byRole(a,b)
    local x,y=priority[a.role] or 4,priority[b.role] or 4
    if x~=y and (not R.db or R.db.prioritizeRoles~=false) then return x<y end
    return sortName(a,b)
  end
  local used,work={},{}
  for _,row in ipairs(M.view(model,now).missing) do
    row.role=model.members[row.id].role;used[row.id]=true;work[#work+1]=row
  end
  for _,row in ipairs(v.hsRequests) do if not used[row.id] then row.requestOnly=true;work[#work+1]=row end end
  table.sort(work,byRole)
  -- Explicit claims are allocated first, then deterministic load balancing.
  for _,row in ipairs(work) do if explicit[row.id] and explicit[row.id].claimedBy then allocate(row) end end
  for _,row in ipairs(work) do if not (explicit[row.id] and explicit[row.id].claimedBy) then allocate(row) end end
  table.sort(v.hsMine,byRole);table.sort(v.hsRequests,byRole)
  table.sort(v.summons,function(a,b) if a.t==b.t then return sortName(a,b) end;return a.t<b.t end)
  table.sort(v.hsClaims,sortName);table.sort(v.ssPlans,sortName);table.sort(v.portals,sortName);table.sort(v.utilities,sortName)
  return v
end
