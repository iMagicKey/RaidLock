local _, R = ...
-- Transient, local, read-only session counters. No raid preparation checks.
local Q={};R.Session=Q
local function clean(v) return R.clean(v) end
local function number(v) return clean(v) and type(v)=="number" and v==v and v~=math.huge and v~=-math.huge and v or nil end
local function get(t,k)
  if not clean(t) or type(t)~="table" then return nil end
  local ok,v=pcall(function() return t[k] end)
  if ok and clean(v) then return v end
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
function Q.view(preview)
  if preview then return {gained=19,spent=11,hs=4,summons=2,ss=1,samples=17,gaps=0} end
  return stats()
end
