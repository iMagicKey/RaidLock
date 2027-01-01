local _, R = ...
-- Raid-scoped planning and declared summon tasks. No target selection, spell casting,
-- public chat messages, protected actions, or attempts to access restricted chat.
local C = {}
R.Coord = C
local M = R.Model
local TTL, DONE_GRACE, HEARTBEAT, REPLAY = 900, 10, 25, 10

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
local function qwire(target,e)
  return table.concat({R.protocol,"Q",e.t,e.seq,target,e.op},"|")
end
local function xwire(e)
  return table.concat({R.protocol,"X",e.t,e.seq,e.group,e.target or "-"},"|")
end
local function qsend(target,e)
  if sharing() and e.actor==R.me then
    local suffix=e.op=="R" and "r" or (e.op=="C" or e.op=="U") and "c" or "d"
    R.queueMessage("coord:q:"..target..":"..suffix,qwire(target,e))
  end
end
local function xsend(e)
  if sharing() and e.actor==R.me then R.queueMessage("coord:x",xwire(e)) end
end

function C.reset()
  C.queue,C.plans={},{}
  C.myHSGroup,C.mySSTarget=0,nil
  C.lastHeartbeat,C.lastReplay=nil,nil
  -- Keep the local sequence across transitions so a newer local change in the
  -- same second retains its order.
end
function C.init() C.reset() end
local function ensure()
  if not C.queue then C.reset() end
end
local function slot(target)
  local s=C.queue[target]
  if not s then s={requests={},claims={},done=nil};C.queue[target]=s end
  return s
end
local function liveEntry(s,now,model)
  if not s then return end
  local t
  for actor,e in pairs(s.requests) do
    if activeMember(actor,model) and M.timeValid(e.t,now,TTL) and later(e,s.done) then
      if not t or t>e.t then t=e.t end
    end
  end
  if not t then return end
  local winner
  for actor,e in pairs(s.claims) do
    -- Claims may reach another member a moment before their request. A claim
    -- older than the active request by >5 seconds cannot own the new request.
    if e.op=="C" and isWarlock(actor,model) and M.timeValid(e.t,now,TTL)
        and e.t>=t-5 and later(e,s.done) then
      if not winner or e.t<winner.t or e.t==winner.t and e.actor<winner.actor then winner=e end
    end
  end
  return t,winner and winner.actor or nil
end
local function applyQ(id,target,e,now)
  if not activeMember(id) or not activeMember(target) or not M.timeValid(e.t,now,TTL)
      or not integer(e.seq,1,1000000) then return false end
  if e.op=="R" or e.op=="D" then
    if id~=target and not isWarlock(id) then return false end
  elseif e.op=="C" or e.op=="U" then
    if not isWarlock(id) then return false end
  else return false end
  ensure()
  local s=slot(target)
  e.actor=id
  if e.op=="R" then
    if not later(e,s.done) or not newer(e,s.requests[id]) then return false end
    s.requests[id]=e
  elseif e.op=="C" or e.op=="U" then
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
      or not integer(e.seq,1,1000000) or not integer(e.group,0,8)
      or e.target and not activeMember(e.target) then return false end
  ensure();e.actor=id
  if not newer(e,C.plans[id]) then return false end
  C.plans[id]=e
  return true
end

function C.receive(id,msg,now)
  if not sharing() or not R.clean(id) or not R.clean(msg) or type(msg)~="string" or #msg>255 then return false end
  if not activeMember(id) or id==R.me then return false end
  now=now or R.now()
  local f={}
  for s in (msg.."|"):gmatch("(.-)|") do f[#f+1]=s;if #f>6 then return false end end
  if f[1]~=R.protocol or #f~=6 then return false end
  local function num(s)
    if type(s)=="string" and #s<=11 and s:match("^%d+$") then return tonumber(s) end
  end
  local t,seq=num(f[3]),num(f[4])
  if not t or not seq then return false end
  if f[2]=="Q" and M.guid(f[5]) then
    return applyQ(id,f[5],{t=t,seq=seq,op=f[6]},now)
  elseif f[2]=="X" then
    local g=num(f[5])
    if not g or (f[6]~="-" and not M.guid(f[6])) then return false end
    return applyX(id,{t=t,seq=seq,group=g,target=f[6]~="-" and f[6] or nil},now)
  end
  return false
end

function C.prune(now)
  ensure();now=now or R.now()
  for target,s in pairs(C.queue) do
    if not member(target) then C.queue[target]=nil
    else
      for _,bucket in ipairs({s.requests,s.claims}) do
        for actor,e in pairs(bucket) do
          if not member(actor) or not M.timeValid(e.t,now,TTL) then bucket[actor]=nil end
        end
      end
      -- Keep the completion tombstone even if its author leaves, until TTL.
      if s.done and not M.timeValid(s.done.t,now,TTL) then s.done=nil end
      if not next(s.requests) and not next(s.claims) and not s.done then C.queue[target]=nil end
    end
  end
  for actor,e in pairs(C.plans) do
    if not isWarlock(actor) or (actor~=R.me and not M.timeValid(e.t,now,R.peerTTL)) or e.target and not member(e.target) then
      C.plans[actor]=nil
    end
  end
  if C.mySSTarget and not member(C.mySSTarget) then C.mySSTarget=nil;C.lastHeartbeat=nil end
end
function C.clearRemote()
  ensure()
  for target,s in pairs(C.queue) do
    for _,bucket in ipairs({s.requests,s.claims}) do
      for actor in pairs(bucket) do if actor~=R.me then bucket[actor]=nil end end
    end
    if s.done and s.done.actor~=R.me then
      -- Do not let formerly closed local requests reappear on privacy toggle.
      for actor,e in pairs(s.requests) do if not later(e,s.done) then s.requests[actor]=nil end end
      for actor,e in pairs(s.claims) do if not later(e,s.done) then s.claims[actor]=nil end end
      s.done=nil
    end
    if not next(s.requests) and not next(s.claims) and not s.done then C.queue[target]=nil end
  end
  for actor in pairs(C.plans) do if actor~=R.me then C.plans[actor]=nil end end
  C.lastHeartbeat,C.lastReplay=nil,nil
end
function C.resync(force)
  ensure();if not sharing() or not activeMember(R.me) then return end
  local now=R.now();C.prune(now)
  if isWarlock(R.me) and (force or not C.lastHeartbeat or now-C.lastHeartbeat>=HEARTBEAT) then
    local e=stamp(now);e.group,e.target=C.myHSGroup,C.mySSTarget
    applyX(R.me,e,now);xsend(e);C.lastHeartbeat=now
  end
  if force and (not C.lastReplay or now-C.lastReplay>=REPLAY) then
    C.lastReplay=now
    -- Replay only our own original observations/decisions with original times.
    -- Do not relay third-party claims; the sender must be their true owner.
    for target,s in pairs(C.queue) do
      local t=liveEntry(s,now)
      local r,c,d=s.requests[R.me],s.claims[R.me],s.done
      if t and r and later(r,d) then qsend(target,r) end
      if t and c and later(c,d) then qsend(target,c) end
      if d and d.actor==R.me then qsend(target,d) end
    end
  end
end
local function localQ(target,op,now,eventTime)
  if not grouped() or not activeMember(R.me) then return false end
  local e=stamp(eventTime or now);e.op=op
  if applyQ(R.me,target,e,now) then qsend(target,e);return true end
  return false
end
function C.request(target)
  ensure();if not R.clean(target) or not activeMember(target) then return false end
  local now=R.now()
  if liveEntry(C.queue[target],now) then return false end
  return localQ(target,"R",now)
end
function C.claim(target)
  ensure();if not R.clean(target) or not activeMember(target) or not isWarlock(R.me) then return false end
  local now=R.now();local t,owner=liveEntry(C.queue[target],now)
  if not t or owner then return false end
  return localQ(target,"C",now)
end
function C.release(target)
  ensure();if not R.clean(target) or not activeMember(target) then return false end
  local now=R.now();local t,owner=liveEntry(C.queue[target],now)
  local own=C.queue[target] and C.queue[target].claims[R.me]
  if not t or not own or own.op~="C" or not later(own,C.queue[target].done) then return false end
  return localQ(target,"U",now)
end
local function close(target,completed)
  ensure();if not R.clean(target) or not activeMember(target) then return false end
  local now=R.now();local s=C.queue[target];local t,owner=liveEntry(s,now)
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
    if activeMember(actor) and later(e,s.done) and M.timeValid(e.t,now,TTL) then closeTime=math.max(closeTime,e.t) end
  end
  if not localQ(target,"D",now,closeTime) or liveEntry(s,now) then return false end
  if completed and R.Ready and R.Ready.summon then
    R.Ready.summon()
  end
  return true
end
function C.complete(target) return close(target,true) end
function C.cancel(target) return close(target,false) end

-- Exact requests, including common polite forms. Never interpret incidental
-- conversation containing "summon", and never scan secret/restricted messages.
local requests={}
for _,s in ipairs({
  "123","summ","sum","summon","port","summon me","summon please","summon pls",
  "summ pls","123 pls","port pls","port please","сум","суммон","саммон","сумон",
  "призыв","призови","суммон плиз","саммон плиз","суммон пожалуйста","123 плиз",
  "суммон меня","саммон меня","порт","порт плиз","сумон плиз","сум плиз",
}) do requests[s]=true end
local upper="АБВГДЕЁЖЗИЙКЛМНОПРСТУФХЦЧШЩЪЫЬЭЮЯ"
local lower="абвгдеёжзийклмнопрстуфхцчшщъыьэюя"
local Cyrillic={}
for i=1,#upper,2 do Cyrillic[upper:sub(i,i+1)]=lower:sub(i,i+1) end
local function normalized(s)
  -- Lua's byte-oriented lower() does not fold Cyrillic.
  return (s:lower():gsub("[\208\209][\128-\191]",function(c) return Cyrillic[c] or c end)
    :gsub("^%s+",""):gsub("[%s!?.]+$",""):gsub("%s+"," "))
end
function C.chat(text,sender)
  if not R.db or R.db.parseSummonChat~=true or not grouped() or not isWarlock(R.me)
      or not R.clean(text) or not R.clean(sender)
      or type(text)~="string" or #text>100 or type(sender)~="string" or #sender>100 then return false end
  if not requests[normalized(text)] then return false end
  local target=R.senderID and R.senderID(sender)
  if not target or not activeMember(target) then return false end
  ensure();local s=C.queue[target];local now=R.now()
  if s and s.done and now-s.done.t<=DONE_GRACE then return false end
  return C.request(target)
end

local function setPlan(group,target)
  ensure();if not grouped() or not isWarlock(R.me) or not integer(group,0,8)
      or target and not activeMember(target) then return false end
  local now=R.now();local e=stamp(now);e.group,e.target=group,target
  if not applyX(R.me,e,now) then return false end
  C.myHSGroup,C.mySSTarget=group,target
  xsend(e);C.lastHeartbeat=now;return true
end
function C.setHSGroup(group)
  ensure();if not R.clean(group) then return false end
  return setPlan(group,C.mySSTarget)
end
function C.setSSTarget(target)
  ensure();if not R.clean(target) then return false end
  if target=="" then target=nil end
  return setPlan(C.myHSGroup,target)
end

local function sortName(a,b)
  if a.name==b.name then return a.id<b.id end
  return a.name<b.name
end
function C.view(model,now)
  ensure();model=model or R.model;now=now or R.now()
  local v={summons={},hsClaims={},ssPlans={},hsMissingGroups={},hsMine={},hsConflict=false,
    myHSGroup=C.myHSGroup,mySSTarget=C.mySSTarget}
  if not model or not model.members then return v end
  local hsCount,ssCount,groups={}, {}, {}
  for _,m in pairs(model.members) do
    if m.connected~=false and integer(m.subgroup,1,8) then groups[m.subgroup]=true end
  end
  for target,s in pairs(C.queue) do
    local m=activeMember(target,model)
    local t,actor=liveEntry(s,now,model)
    if m and t then
      local claim=actor and activeMember(actor,model)
      v.summons[#v.summons+1]={id=target,name=m.name,class=m.class,t=t,claimedBy=actor,claimName=claim and claim.name}
    end
  end
  local plans={}
  for id,e in pairs(C.plans) do
    -- Only fresh assignments from warlocks currently in this raid. A fresh
    -- plan is also evidence that the sender has the updated module.
    if isWarlock(id,model) and (id==R.me or M.timeValid(e.t,now,R.peerTTL)) then plans[id]=e end
  end
  if isWarlock(R.me,model) then plans[R.me]={group=C.myHSGroup,target=C.mySSTarget,t=now,actor=R.me} end
  for id,e in pairs(plans) do
    if e.group>0 then hsCount[e.group]=(hsCount[e.group] or 0)+1 end
    if e.target and activeMember(e.target,model) then ssCount[e.target]=(ssCount[e.target] or 0)+1 end
  end
  for id,e in pairs(plans) do
    local m=activeMember(id,model)
    local conflict=e.group>0 and hsCount[e.group]>1 or false
    v.hsClaims[#v.hsClaims+1]={id=id,name=m.name,group=e.group,conflict=conflict}
    if conflict and id==R.me then v.hsConflict=true end
    local target=e.target and activeMember(e.target,model)
    if target then
      local a=model.auras and model.auras[e.target]
      local observed,stale
      if a then
        stale=now-a.t>R.auraFresh or (R.auraRestricted and R.auraRestricted()) or false
        if a.expires>now and a.source==id then observed=true
        elseif not stale and a.direct and a.expires==0 then observed=false end
      end
      v.ssPlans[#v.ssPlans+1]={id=id,name=m.name,target=e.target,targetName=target.name,
        conflict=ssCount[e.target]>1,observed=observed,observedStale=stale}
    end
  end
  for n=1,8 do if groups[n] and not hsCount[n] then v.hsMissingGroups[#v.hsMissingGroups+1]=n end end
  -- Subgroup 0 is unrestricted, not an exclusive reservation of every group.
  for _,row in ipairs(M.view(model,now).missing) do
    local m=model.members[row.id]
    if C.myHSGroup==0 or m and m.subgroup==C.myHSGroup then v.hsMine[#v.hsMine+1]=row end
  end
  table.sort(v.summons,function(a,b) if a.t==b.t then return sortName(a,b) end;return a.t<b.t end)
  table.sort(v.hsClaims,sortName);table.sort(v.ssPlans,sortName)
  return v
end
