-- New 0.3.0 behavior tested with separate simulated clients and readable inputs.
local n=0
local function eq(a,b,label) n=n+1;if a~=b then error(("FAIL %s: expected %s got %s"):format(label,tostring(b),tostring(a)),2) end end
local function check(x,label) eq(not not x,true,label) end
local function id(i)return "Player-1-"..string.format("%08X",i) end
local now=100000
local function makeRoster()
  local roster={}
  for i=1,40 do
    local g=math.floor((i-1)/5)+1
    roster[id(i)]={name=("P%02d"):format(i),class=i<=4 and "WARLOCK" or "PRIEST",subgroup=g,
      connected=true,role=i%5==1 and "TANK" or i%5==2 and "HEALER" or "DAMAGER"}
  end
  return roster
end
local clients={}
local function client(i,roster)
  local R={}
  for _,f in ipairs({"Data","Model","Coordination","Readiness"}) do assert(loadfile("RaidLock/"..f..".lua"))("RaidLock",R) end
  R.me=id(i);R.isLock=i<=4;R.db={};for k,v in pairs(R.defaults)do R.db[k]=v end
  R.model=R.Model.new();R.Model.setRoster(R.model,roster or makeRoster())
  R.now=function()return now end;R.channel=function()return "RAID" end;R.groupMode=function()return "raid" end
  R.contextCategory=1;R.contextToken="Party-A"
  local secret={};R.clean=function(v)return v~=secret end
  R.safe=function(fn,...) if type(fn)~="function" then return end;local ok,v=pcall(fn,...);if ok and R.clean(v) then return v end end
  R.auraRestricted=function()return false end;R.inCombat=function()return false end
  R.senderID=function(sender)for guid,m in pairs(R.model.members)do if sender==m.name then return guid end end end
  R.queue={};R.queueMessage=function(key,msg) R.queue[key]=msg end
  R.portalStatus=function()return 0,5 end
  R.Coord.init();R.Ready.init()
  function R.fill()
    for guid,m in pairs(R.model.members) do
      local lock=m.class=="WARLOCK";local i=tonumber(guid:sub(-8),16)
      assert(R.Model.state(R.model,guid,{t=now,hs=lock and 1 or 0,ss=lock and 1 or -1,
        shards=lock and (i==1 and 2 or 30) or -1,hcd=0,scd=lock and (i==1 and now+900 or 0) or -1,
        curse=lock and "weakness" or "none"},now))
      assert(R.Model.aura(R.model,guid,0,nil,now,now,true))
    end
  end
  function R.view() return R.Coord.view(R.model,now) end
  function R.ready() return R.Ready.view(R.model,now,R.view()) end
  R.secret=secret
  return R
end
local function deliver(from,to)
  local items={};for _,msg in pairs(from.queue) do items[#items+1]=msg end
  -- P precedes compatibility X: old mirror must not overwrite extended plan.
  table.sort(items)
  for _,msg in ipairs(items) do to.Coord.receive(from.me,msg,now);to.Coord.receive(from.me,msg,now) end
end
for i=1,4 do clients[i]=client(i);clients[i].fill() end
local A,B,C,D=table.unpack(clients)
for i,r in ipairs(clients) do
  r.db.shardReserve=i
  check(r.Coord.toggleHSGroup(i*2-1),"first subgroup")
  check(r.Coord.toggleHSGroup(i*2),"second subgroup")
  eq(#r.Coord.groups(r.Coord.myHSMask),2,"two subgroups per lock")
  check(r.queue["coord:p"]~=nil,"extended plan queued")
end
for _,sender in ipairs(clients) do for _,recv in ipairs(clients) do if sender~=recv then deliver(sender,recv) end end end
local va=A.view()
eq(#va.hsMissingGroups,0,"all eight raid subgroups explicitly covered")
eq(#va.hsClaims,4,"four synchronized plans")
eq(va.hsOwner[id(40)],D.me,"group eight assigned to D")
eq(va.hsOwner[id(12)],B.me,"group three assigned to B")
eq(va.hsOwner[id(6)],A.me,"group two assigned to A")
eq(va.hsMine[1].role,"TANK","tanks prioritized")
for guid,owner in pairs(va.hsOwner) do for _,r in ipairs(clients) do eq(r.view().hsOwner[guid],owner,"identical allocation with same observations") end end
check(not A.Coord.receive(B.me,"RL1|P|100000|1|256|-|3|0|5|0|none|0|0",now),"reject invalid mask")
check(not A.Coord.receive(B.me,"RL1|P|100000|1|1|-|3|0|5|0|none|0|bad",now),"reject invalid no-duty bit")
-- Unknown bag state and explicit requests stay separate. Cross-group claim wins.
local target=id(12)
A.model.peers[target]=nil;B.model.peers[target]=nil
A.db.parseHSChat=true -- legacy wire behavior remains opt-in in this test
for _,r in ipairs(clients) do r.db.showHSAssignments=true end
check(A.Coord.chat(" НУЖЕН ХС! ","P12"),"Cyrillic exact HS request")
check(not A.Coord.chat("hs for the tank","P12"),"incidental chat ignored")
check(not A.Coord.chat(A.secret,"P12"),"secret message ignored")
deliver(A,B)
eq(#A.view().hsRequests,1,"request separate from inventory")
eq(A.Model.hs(A.model,target,now),"unknown","request is not confirmed empty")
check(A.Coord.claimHS(target),"claim HS across groups")
deliver(A,B)
eq(B.view().hsOwner[target],A.me,"explicit claim takes precedence")
check(not B.Coord.claimHS(target),"second worker cannot claim")
check(A.Coord.hsDelivered(target),"observed trade closes explicit request")
deliver(A,B)
eq(#B.view().hsRequests,0,"delivery closes remote request")
eq(B.Model.hs(B.model,target,now),"unknown","declaration doesn't fake item report")
-- Assigned SS on CD, separate active source and backup. No double-count.
check(A.Coord.setSSTarget(id(7)),"plan SS")
local p=A.view().ssPlans[1]
eq(p.status,"missing","planned aura absent")
eq(p.cd,now+900,"assigned caster cooldown")
check(p.backup and p.backup.id~=A.me,"fresh alternate caster with ready stone")
local ready=A.ready()
eq(ready.budget.ssBlocked,1,"planned SS blocked even with prepared SS item")
check(ready.budget.personalNeeded>ready.budget.personalAvailable,"personal deficit despite abundant group shards")
eq(ready.budget.perLock[B.me].reserve,2,"peer reserve reported")
check(ready.budget.short==0,"group stock alone masks personal shortage")
A.Model.aura(A.model,id(7),now+900,B.me,now,now,true)
eq(A.view().ssPlans[1].status,"other","different caster covers planned target")
eq(A.ready().budget.ssBlocked,0,"covered SS does not create blocked task")
local found=false;for _,r in ipairs(A.ready().issues) do if r.key=="readyRequiredCurse" and r.detail=="Elements" then found=true end end
check(found,"required Elements absent even when other curses assigned")
A.db.requireElements=false
found=false;for _,r in ipairs(A.ready().issues) do if r.key=="readyRequiredCurse" then found=true end end
check(not found,"local required curse checklist configurable")
-- Portal and utility declarations, explicit no-curse duty.
check(B.Coord.togglePortal(),"portal provider declaration")
check(B.Coord.cycleUtility(),"optional utility duty")
check(B.Coord.cycleMark(),"utility group/mark")
B.db.noCurseDuty=true;B.Coord.resync(true);deliver(B,A)
local portal,util
for _,v in ipairs(A.view().portals) do if v.id==B.me then portal=v end end
for _,v in ipairs(A.view().utilities) do if v.id==B.me then util=v end end
check(portal and portal.assigned and portal.cost==5,"portal provider cost synced")
check(util and util.utility=="imp" and util.mark==1,"utility declaration sync")
check(A.view().plans[B.me].noCurse,"explicit no duty synced")
eq(A.ready().budget.perLock[B.me].portal,0,"retired portal provider excluded from current UI budget")
A.db.showPortal=true -- exercise the retained legacy compatibility path explicitly
eq(A.ready().budget.perLock[B.me].portal,5,"legacy conservative portal reagent estimate")
A.db.showPortal=false
-- Request and invitation remain declarations, target's report separate.
check(A.Coord.request(id(10)),"summon request")
check(A.Coord.claim(id(10)),"summon claim")
local original=A.Coord.queue[id(10)].claims[A.me].t
now=now+1;check(A.Coord.invite(id(10)),"mark invite")
eq(A.Coord.queue[id(10)].claims[A.me].t,original,"invitation doesn't lose original claim ordering")
deliver(A,B);eq(B.view().summons[1].invited,true,"manual invitation propagated")
check(B.Coord.receive(id(10),"RL1|N|"..now.."|"..(now+60).."|"..A.me,now),"recipient pending confirmation")
eq(B.view().summons[1].evidence,"pending","observed confirmation separate")
now=now+1
check(B.Coord.receive(id(10),"RL1|N|"..now.."|0|-",now),"recipient dialog ended")
eq(B.view().summons[1].evidence,"ended","dialog end not arrival")
eq(#B.view().summons,1,"no automatic completion")
check(A.Coord.release(id(10)),"retry can release invitation")
deliver(A,B);eq(B.view().summons[1].claimedBy,nil,"release propagated")
-- Recipient only reports readable confirmation data; no report means unknown.
now=now+1;local recipient=client(10)
C_SummonInfo={GetSummonConfirmTimeLeft=function()return 45 end,GetSummonConfirmSummoner=function()return "P01" end}
recipient.Coord.sampleIncoming(now)
check(recipient.queue["coord:n"]~=nil,"recipient sends own prompt report")
deliver(recipient,B);eq(B.view().summons[1].evidence,"pending","owner report visible to warlock")
now=now+1;C_SummonInfo.GetSummonConfirmTimeLeft=function()return 0 end
recipient.Coord.sampleIncoming(now);deliver(recipient,B)
eq(B.view().summons[1].evidence,"ended","owner prompt ended")
local before=recipient.Coord.incoming[recipient.me].t
now=now+1;recipient.Coord.sampleIncoming(now)
eq(recipient.Coord.incoming[recipient.me].t,before,"closed prompt is not refreshed indefinitely")
recipient.db.share=false;recipient.queue={};C_SummonInfo.GetSummonConfirmTimeLeft=function()return 45 end
recipient.Coord.sampleIncoming(now);eq(next(recipient.queue),nil,"recipient privacy stops prompt report")
C_SummonInfo=nil
-- Reload matching group restores own work and claims. Changed group never restores.
check(A.Coord.claim(id(10)),"reclaim")
A.Coord.save();local snapshot=A.db.coordResume;check(snapshot~=nil,"bounded resume snapshot")
local reloaded=client(1);reloaded.db.coordResume=snapshot;reloaded.Coord.init()
check(reloaded.Coord.restore(),"same roster, token restores")
eq(reloaded.Coord.myHSMask,3,"multi-group assignment restored")
eq(reloaded.Coord.mySSTarget,id(7),"SS plan restored")
eq(reloaded.view().summons[1].claimedBy,A.me,"claim restored")
local wrong=client(1);wrong.db.coordResume=snapshot;wrong.Coord.init();wrong.contextToken="Party-B"
check(not wrong.Coord.restore(),"different group token rejects previous snapshot")
eq(#wrong.view().summons,0,"no stale tasks in new group")
local changed=client(1);changed.db.coordResume=snapshot;changed.Coord.init();changed.model.members[id(40)]=nil
check(not changed.Coord.restore(),"different roster rejects snapshot without guessing")
-- Request survives origin departure and is relayed to a newly installed peer.
B.model.members[A.me]=nil;B.Coord.prune(now)
eq(#B.view().summons,1,"request survives declaring warlock leaving")
eq(B.view().summons[1].claimedBy,nil,"departed worker no longer owns task")
local newcomer=client(3);newcomer.model.members[A.me]=nil
B.queue={};B.Coord.lastReplay=nil;B.Coord.resync(true);deliver(B,newcomer)
eq(#newcomer.view().summons,1,"late join receives witness request")
check(not newcomer.Coord.receive(id(5),"RL1|Y|"..now.."|1|"..id(10).."|R|Q|"..A.me,now),"nonwarlock cannot relay")
check(not newcomer.Coord.receive(B.me,"RL1|Y|"..now.."|1|"..id(10).."|C|Q|"..A.me,now),"claims cannot be relayed")
check(B.Coord.complete(id(10)),"remaining warlock can finish orphan request")
deliver(B,newcomer);eq(#newcomer.view().summons,0,"completion tombstone converges")
check(not newcomer.Coord.receive(B.me,"RL1|Y|"..(now-2).."|1|"..id(10).."|R|Q|"..A.me,now),"old witness blocked by tombstone")
-- Disabling synchronization discards remote tasks; restoring doesn't persist them.
newcomer.db.share=false;newcomer.Coord.clearRemote()
check(not newcomer.Coord.receive(B.me,"RL1|J|"..now.."|1|"..id(11).."|R",now),"privacy disables new messages")
-- API-specific portal spell detection and fail-closed behavior.
local P={}
for _,f in ipairs({"Data","Model","Core"}) do assert(loadfile("RaidLock/"..f..".lua"))("RaidLock",P) end
P.isLock=true;P.inCombat=function()return false end
GetTime=function()return 100 end
C_SpellBook={IsSpellKnown=function(i)return i==437169 end}
C_Spell={GetSpellCooldown=function()return {startTime=80,duration=3600,isEnabled=true,modRate=1} end}
local cd,cost=P.portalStatus(now);eq(cd,now+3580,"portal actual cooldown");eq(cost,5,"level-60 portal estimate")
P.portalCache=nil;C_SpellBook.IsSpellKnown=function(i)return i==437311 end
C_Spell.GetSpellCooldown=function()return {startTime=100,duration=1.5,isEnabled=true} end
cd,cost=P.portalStatus(now);eq(cd,0,"GCD doesn't become long portal cooldown");eq(cost,1,"alternate portal estimate")
P.portalCache=nil;C_SpellBook.IsSpellKnown=function()return false end
eq(P.portalStatus(now),-2,"unlearned distinguished")
P.portalCache=nil;C_SpellBook.IsSpellKnown=function()return nil end
eq(P.portalStatus(now),-1,"unreadable not unlearned")
P.portalCache=nil;C_SpellBook.IsSpellKnown=function()return true end
C_Spell.GetSpellCooldown=function()return {startTime=80,duration=3600,isEnabled=false} end
eq(P.portalStatus(now),-1,"disabled cooldown not falsely ready")
P.inCombat=function()return true end;eq(P.portalStatus(now),-1,"combat API skipped")
print("Raid Lock 0.3: "..n.." additional checks passed")
