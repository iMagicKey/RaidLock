-- Deterministic session statistics checks; no game client or permitted API access simulated beyond mocks.
local R={};local checks=0
local function eq(a,b,label) checks=checks+1;if a~=b then error("FAIL "..label..": expected "..tostring(b)..", got "..tostring(a),2) end end
local function check(x,label) eq(not not x,true,label) end
for _,file in ipairs({"Data.lua","Model.lua","Core.lua","Session.lua"}) do assert(loadfile("RaidLock/"..file))("RaidLock",R) end
local Q=R.Session
local now=100000
local secret={}
issecretvalue=function(v) return secret[v]==true end
canaccessvalue=function(v) return not secret[v] end
GetServerTime=function()return now end
R.isLock=true
Q.reset();Q.sample({shards=20});Q.sample({shards=23});Q.sample({shards=20});Q.sample({shards=-1});Q.sample({shards=15});Q.sample({shards=16})
eq(Q.stats.gained,4,"observed increases only");eq(Q.stats.spent,3,"no inference over unavailable gap");eq(Q.stats.gaps,1,"gap tracked")
Q.trade();Q.summon();Q.spell(20707);Q.spell(20707);Q.spell(12345)
eq(Q.stats.hs,1,"confirmed trade counter");eq(Q.stats.summons,1,"declared summon counter");eq(Q.stats.ss,1,"dedup SS use; unrelated spell not counted")
R.itemSpells[98765]="ss";now=now+4;Q.spell(98765);eq(Q.stats.ss,2,"known item spell")
local secretSpell={};secret[secretSpell]=true;Q.spell(secretSpell);eq(Q.stats.ss,2,"secret spell skipped")
Q.reset();eq(Q.stats.gained,0,"new group resets counters");eq(Q.lastShards,nil,"new group reset baseline")
Q.sample({shards=10});Q.sample({shards=12})
local snapshot=Q.view(true)
eq(snapshot.gained,19,"illustrative counters only")
eq(Q.view(false).gained,2,"preview does not mutate live counters")
R.isLock=false;Q.sample({shards=20});Q.trade();Q.summon();Q.spell(20707)
eq(Q.view(false).gained,2,"nonwarlock inventory not counted")
eq(Q.view(false).hs,0,"nonwarlock trades not counted")
eq(Q.lastShards,nil,"nonwarlock baseline cleared")
eq(Q.startCheck,nil,"no raid readiness feature")
print("Raid Lock session statistics: "..checks.." local checks passed")
