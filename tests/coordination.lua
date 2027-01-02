-- Deterministic local checks; no game client or external services.
local R={};local n=0
local function check(x,label) n=n+1;if not x then error("FAIL: "..label,2) end end
local function eq(a,b,label) check(a==b,label.." expected "..tostring(b).." got "..tostring(a)) end
for _,file in ipairs({"Data","Model","Coordination"}) do assert(loadfile("RaidLock/"..file..".lua"))("RaidLock",R) end
local M,C=R.Model,R.Coord
local a,b,c,d="Player-1-00000001","Player-1-00000002","Player-1-00000003","Player-1-00000004"
local now=100000
local function member(name,class,sub) return {name=name,class=class,subgroup=sub,connected=true} end
local members={[a]=member("LockA","WARLOCK",1),[b]=member("LockB","WARLOCK",2),[c]=member("Priest","PRIEST",2),[d]=member("Rogue","ROGUE",3)}
R.model=M.new();M.setRoster(R.model,members)
R.db={share=true,parseSummonChat=true};R.me=a;R.isLock=true
R.now=function()return now end
R.channel=function()return "RAID" end
local secret={}; R.clean=function(v)return v~=secret end
R.senderID=function(sender)for id,m in pairs(members)do if sender==m.name then return id end end end
local wire={};R.queueMessage=function(key,msg)wire[key]=msg end
local completed=0;R.Session={summon=function()completed=completed+1 end}
R.auraRestricted=function()return false end
C.init()
local function view()return C.view(R.model,now) end
local function q(op,who,time,seq) return table.concat({R.protocol,"Q",time,seq,who,op},"|") end
local function x(g,who,time,seq) return table.concat({R.protocol,"X",time,seq,g,who or "-"},"|") end
eq(#view().summons,0,"empty queue")
R.db.parseSummonChat=false
check(not C.chat("123","Priest"),"chat preference enforced")
R.db.parseSummonChat=true
check(not C.chat(secret,"Priest"),"secret chat ignored")
check(not C.chat("summary of the boss","Priest"),"incidental chat ignored")
check(not C.chat("123","Outsider"),"outsider ignored")
check(C.chat(" СУММОН ПЛИЗ! ","Priest"),"cyrillic exact request")
eq(#view().summons,1,"one chat request")
check(not C.chat("123","Priest"),"duplicate request ignored")
check(C.claim(c),"claim existing request")
eq(view().summons[1].claimedBy,a,"local claim")
check(C.receive(b,q("C",c,now,1),now),"concurrent remote claim")
eq(view().summons[1].claimedBy,a,"same-second stable GUID ordering")
check(C.release(c),"release claim")
eq(view().summons[1].claimedBy,b,"next claim wins")
check(not C.complete(c),"another worker owns the task")
check(not C.cancel(c),"cannot cancel another worker's claim")
eq(completed,0,"cannot claim completion stat for another worker")
check(C.receive(b,q("D",c,now,2),now),"remote declared close")
eq(#view().summons,0,"closed request hidden")
check(not C.receive(b,q("R",c,now,1),now),"tombstone blocks same-second request replay")
check(not C.chat("summ","Priest"),"chat suppression after close")
now=now+11
check(C.request(c),"new request after close")
check(C.claim(c),"own task claim")
check(C.complete(c),"complete own declared request")
eq(completed,1,"completion stat")
check(not C.complete(c),"duplicate complete blocked")
eq(completed,1,"duplicate stat blocked")
now=now+11
check(C.request(c),"new request again")
check(C.cancel(c),"manual cancel")
eq(completed,1,"cancel not a completion")
check(C.receive(c,q("R",c,now+1,1),now),"member may request self")
check(not C.receive(c,q("R",d,now,1),now),"nonwarlock cannot request another")
check(not C.receive(c,q("C",c,now+1,2),now),"nonwarlock cannot claim")
check(not C.receive("Player-1-FFFFFFFF",q("R",c,now,1),now),"unknown sender ignored")
check(not C.receive(b,"RL1|Q|oops",now),"malformed ignored")
check(not C.receive(b,q("R",d,now+100,1),now),"future timestamp ignored")
check(not C.receive(b,q("R",d,now,0),now),"bad sequence ignored")
check(not C.receive(b,q("R","notguid",now,1),now),"bad guid ignored")
check(not M.decode(q("R",d,now,1)),"old decoder ignores extension")
-- Out-of-order remote claim before request.
check(C.receive(b,q("C",d,now,2),now),"claim precedes request")
eq(#view().summons,1,"no invented request from claim")
check(C.receive(b,q("R",d,now,3),now),"request delivered after claim")
eq(#view().summons,2,"both requests visible")
eq(view().summons[1].claimedBy,b,"claim preserved when request arrives")
-- Assignments and subgroup conflict; 0 means unreserved.
check(C.setHSGroup(2),"set subgroup")
check(C.setSSTarget(c),"set SS plan")
check(C.receive(b,x(2,c,now,1),now),"remote plan")
local v=view()
eq(v.myHSGroup,2,"selected subgroup")
eq(v.mySSTarget,c,"selected ss target")
eq(v.hsConflict,true,"subgroup conflict")
eq(#v.hsMissingGroups,2,"unclaimed subgroups")
eq(v.hsMissingGroups[1],1,"missing group one")
eq(v.hsMissingGroups[2],3,"missing group three")
eq(#v.ssPlans,2,"two plans")
check(v.ssPlans[1].conflict and v.ssPlans[2].conflict,"duplicate SS planned")
eq(v.ssPlans[1].observed,nil,"unknown SS not treated as missing")
check(M.aura(R.model,c,now+100,a,now,now,true),"active aura")
eq(view().ssPlans[1].observed,true,"observed SS attributed to assigned lock")
check(M.state(R.model,c,{t=now,hs=0,ss=-1,shards=-1,hcd=-1,scd=-1,curse="none"},now),"confirmed shortage")
check(M.state(R.model,d,{t=now,hs=0,ss=-1,shards=-1,hcd=-1,scd=-1,curse="none"},now),"other subgroup shortage")
eq(#view().hsMine,1,"mine only")
check(C.setHSGroup(0),"general support")
eq(#view().hsMine,1,"unrestricted supports groups not reserved by another lock")
check(not C.setHSGroup(9),"invalid group")
check(not C.setSSTarget("Player-1-FFFFFFFF"),"invalid target")
check(not C.receive(b,x(9,c,now,2),now),"invalid wire group")
check(not C.receive(c,x(2,c,now,2),now),"nonlock no assignment")
check(C.receive(b,x(3,nil,now,2),now),"new plan same second")
eq(#view().ssPlans,1,"newer remote clear")
now=now+101
C.prune(now)
eq(#view().hsClaims,1,"stale remote plan pruned")
check(C.setSSTarget(nil),"clear own SS")
eq(#view().ssPlans,0,"no target plan")
-- Privacy, expiry, roster transition.
R.db.share=false
C.clearRemote()
eq(#view().summons,0,"remote-only summons gone")
check(C.request(c),"local request while sharing disabled")
check(not C.receive(b,q("R",d,now,1),now),"share off blocks receipt")
eq(#view().summons,1,"local queue still available")
now=now+901;C.prune(now);eq(#view().summons,0,"expired queue")
R.db.share=true;C.resync(true);check(wire["coord:x"]~=nil,"assignment heartbeat queued")
C.reset()
eq(view().myHSGroup,0,"group reset subgroup")
eq(view().mySSTarget,nil,"group reset target")
eq(#view().summons,0,"group reset queue")
-- A valid remote request can be a few seconds ahead. Completion must actually
-- close it, rather than counting a still-active task.
check(C.receive(c,q("R",c,now+3,1),now),"slightly future request")
check(C.complete(c),"unclaimed future request may be closed")
eq(#view().summons,0,"future request actually closed")
eq(completed,2,"one more explicit completion")
check(not C.complete(c),"future request cannot be counted twice")
eq(completed,2,"future completion dedup")
-- Configurable word-boundary patterns anywhere in the message.
check(C.summonMatch("123 sum please",R.defaults.summonKeywords),"default 123 with words")
check(C.summonMatch(" САММОН ПЛИЗ! ",R.defaults.summonKeywords),"RU exact phrase")
check(not C.summonMatch("1234",R.defaults.summonKeywords),"prefix word boundary")
check(C.summonMatch("can someone summon me please",R.defaults.summonKeywords),"keyword anywhere in message")
check(C.summonMatch("777 please","777 *; special summon"),"custom prefix")
check(C.summonMatch("special summon","777 *; special summon"),"custom exact")
check(not C.summonMatch("123","777 *; special summon"),"custom config not additive")
check(not C.summonMatch("all text",".*"),"Lua patterns not executed")
for _,msg in ipairs({"anyone SUM?", "here is 123 thanks", "1, 2,  3", "need SUMON!", "можно САММОН сюда?", "«суммон» мне"}) do check(C.summonMatch(msg,R.defaults.summonKeywords),"embedded pattern: "..msg) end
for _,msg in ipairs({"port please","порт плиз","please","pls","summary","consume","assume","1234","0123","12345","135"}) do check(not C.summonMatch(msg,R.defaults.summonKeywords),"no false trigger: "..msg) end
eq(C.migrateSummonPatterns(R.legacySummonKeywords),R.defaults.summonKeywords,"legacy defaults upgraded")
eq(C.migrateSummonPatterns("port; please; special summon please; 777 *"),"special summon; 777","custom keywords migrated without retired words")

-- Range is local, positive and checked. A near request from another warlock
-- is not globally discarded unless our own invited target arrives.
C.reset();now=now+11
R.model.members[c].unit="party2";R.model.members[d].unit="party3"
local ranges={party2=false,party3=true};local checked=true;local combat=false
R.inCombat=function()return combat end
R.playerGUID=function(unit)return unit=="party2" and c or unit=="party3" and d end
R.safe=function(fn,...) if type(fn)=="function" then return fn(...) end end
UnitInRange=function(unit)return ranges[unit],checked end
CheckInteractDistance=function()return false end
eq(C.summonRange(c),"far","verified false range")
eq(C.summonRange(d),"near","verified positive range")
check(not C.chat("123","Rogue"),"near chat request ignored")
checked=false;eq(C.summonRange(c),"unknown","unchecked range unknown")
CheckInteractDistance=function(unit)return unit=="party3" and 1 or nil end
eq(C.summonRange(d),"near","positive legacy interact distance")
combat=true;eq(C.summonRange(d),"unknown","combat range suppressed");combat=false;checked=true
check(C.chat("123 sum please","Priest"),"far request added")
check(C.claim(c),"far target claimed")
check(C.invite(c),"invitation declared")
check(C.receive(b,q("R",d,now,1),now),"near remote request retained")
check(not C.claim(d),"near target cannot be claimed locally")
ranges.party2=true;C.checkArrivals(now);eq(#view().summons,2,"first positive sample insufficient")
now=now+3;C.checkArrivals(now);eq(#view().summons,1,"two samples close claimed invited request")
eq(view().summons[1].id,d,"near remote request not globally closed")
eq(completed,3,"arrival counted once")
now=now+3;C.checkArrivals(now);eq(completed,3,"no duplicate arrival completion")
print("OK coordination: "..n.." checks")
