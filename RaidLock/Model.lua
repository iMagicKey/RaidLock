local _, R = ...
-- Pure state model; no game API. All times are server seconds, not GetTime().
local M = {}; R.Model=M
function M.new()
  return {members={}, peers={}, lastBag={}, trades={}, auras={}}
end
local function int(n,lo,hi) return type(n)=="number" and n==math.floor(n) and n>=lo and n<=hi end
local function guid(s) return type(s)=="string" and #s<=64 and s:match("^Player%-%d+%-%x+$")~=nil end
M.guid=guid
function M.timeValid(t,now,age) return int(t,1,now+5) and t>=now-age end
function M.setRoster(m, roster)
  m.members=roster
  for _,bucket in ipairs({m.peers,m.lastBag,m.trades,m.auras}) do
    for id in pairs(bucket) do if not roster[id] then bucket[id]=nil end end
  end
end
function M.state(m,id,s,now)
  if not m.members[id] or not M.timeValid(s.t,now,R.peerTTL) then return false end
  if not int(s.hs,-1,1000) or not int(s.ss,-1,1000) or not int(s.shards,-1,1000)
    or not int(s.hcd,-1,now+125) or not int(s.scd,-1,now+1805) or not R.curseByID[s.curse] then return false end
  if m.members[id].class~="WARLOCK" then s.ss=-1; s.shards=-1; s.scd=-1; s.curse="none" end
  if m.peers[id] and m.peers[id].t>s.t then return false end
  m.peers[id]=s; if s.hs>=0 then m.lastBag[id]={t=s.t,hs=s.hs} end; return true
end
function M.trade(m,from,target,t,now)
  if not m.members[from] or m.members[from].class~="WARLOCK" or not m.members[target] or from==target
      or not M.timeValid(t,now,R.tradeTTL) then return false end
  local prev=m.trades[target]
  if prev and (prev.t>t or prev.t==t and prev.from==from) then return false end
  m.trades[target]={t=t,from=from}; return true
end
function M.aura(m,target,expires,source,t,now,direct)
  if not m.members[target] or not M.timeValid(t,now,R.tradeTTL) or not int(expires,0,now+1805) then return false end
  if source and not m.members[source] then source=nil end
  local old=m.auras[target]
  if old and (old.t>t or old.t==t and old.direct and not direct) then return false end
  m.auras[target]={expires=expires,source=source,t=t,direct=direct or false}; return true
end
function M.fresh(m,id,now)
  local p=m.peers[id]; local member=m.members[id]
  if p and member and member.connected~=false and M.timeValid(p.t,now,R.peerTTL) then return p end
end
function M.hs(m,id,now)
  local p=M.fresh(m,id,now); local trade=m.trades[id]
  if m.members[id] and m.members[id].connected==false then return "unknown",p end
  if p and p.hs>=0 and (not trade or p.t>=trade.t or p.hs>0) then
    return p.hs>0 and "held" or "missing",p
  end
  -- A current report (including a negative one) takes precedence. Old owner data
  -- must not resurrect an earlier trade estimate after a confirmed consumption.
  if trade and M.timeValid(trade.t,now,R.tradeTTL) then
    local last=m.lastBag[id]
    if not last or trade.t>last.t then return "given",p,trade end
  end
  return "unknown",p
end
function M.encodeState(s)
  return table.concat({R.protocol,"S",s.t,s.hs,s.ss,s.shards,s.hcd,s.scd,s.curse},"|")
end
function M.encodeTrade(id,t) return table.concat({R.protocol,"G",t,id},"|") end
function M.encodeAura(id,a) return table.concat({R.protocol,"A",a.t,id,a.expires,a.source or "-"},"|") end
function M.hello() return R.protocol.."|H" end
function M.decode(msg)
  if type(msg)~="string" or #msg>255 or #msg<5 then return end
  local f={}; for s in (msg.."|"):gmatch("(.-)|") do f[#f+1]=s end
  if f[1]~=R.protocol then return end
  if f[2]=="H" and #f==2 then return "H" end
  local function num(i) if f[i] and f[i]:match("^%-?%d+$") and #f[i]<12 then return tonumber(f[i]) end end
  if f[2]=="S" and #f==9 then
    local s={t=num(3),hs=num(4),ss=num(5),shards=num(6),hcd=num(7),scd=num(8),curse=f[9]}
    if s.t and s.hs and s.ss and s.shards and s.hcd and s.scd and R.curseByID[s.curse] then return "S",s end
  elseif f[2]=="G" and #f==4 and guid(f[4]) and num(3) then return "G",{t=num(3),target=f[4]}
  elseif f[2]=="A" and #f==6 and guid(f[4]) and num(3) and num(5) and (f[6]=="-" or guid(f[6])) then
    return "A",{t=num(3),target=f[4],expires=num(5),source=f[6]~="-" and f[6] or nil}
  end
end
function M.view(m,now)
  local v={missing={},unknown={},held={},given={},cooldowns={},ss={},locks={},totals={hs=0,ss=0,shards=0},stockReports=0,lockReports=0,lockCount=0,count=0,conflicts={}}
  for id,member in pairs(m.members) do
    v.count=v.count+1
    local status,p,trade=M.hs(m,id,now)
    local row={id=id,name=member.name,class=member.class,status=status,p=p,trade=trade,connected=member.connected}
    v[status][#v[status]+1]=row
    if p and p.hcd>now then v.cooldowns[#v.cooldowns+1]=row end
    local a=m.auras[id]
    if a and a.expires>now and member.connected~=false then
      v.ss[#v.ss+1]={id=id,name=member.name,class=member.class,aura=a,stale=(now-a.t>R.auraFresh)}
    end
    if member.class=="WARLOCK" then
      v.lockCount=v.lockCount+1
      v.locks[#v.locks+1]=row
      if p then
        v.lockReports=v.lockReports+1
        if p.hs>=0 or p.ss>=0 or p.shards>=0 then v.stockReports=v.stockReports+1 end
        for _,k in ipairs({"hs","ss","shards"}) do if p[k]>=0 then v.totals[k]=v.totals[k]+p[k] end end
        if R.curseByID[p.curse].exclusive then v.conflicts[p.curse]=(v.conflicts[p.curse] or 0)+1 end
      end
    end
  end
  local function sort(a,b) if a.name==b.name then return a.id<b.id end; return a.name<b.name end
  for _,k in ipairs({"missing","unknown","held","given","cooldowns","locks"}) do table.sort(v[k],sort) end
  table.sort(v.ss,function(a,b) if a.aura.expires==b.aura.expires then return sort(a,b) end; return a.aura.expires<b.aura.expires end)
  return v
end
