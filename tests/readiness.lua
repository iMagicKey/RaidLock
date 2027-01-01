-- Deterministic readiness checks; no game client or permitted API access simulated beyond mocks.
local R={};local checks=0
local function eq(a,b,label) checks=checks+1;if a~=b then error("FAIL "..label..": expected "..tostring(b)..", got "..tostring(a),2) end end
local function check(x,label) eq(not not x,true,label) end
for _,file in ipairs({"Data.lua","Model.lua","Core.lua","Readiness.lua"}) do assert(loadfile("RaidLock/"..file))("RaidLock",R) end
local M,Q=R.Model,R.Ready
local now=100000
local combat,restricted=false,false
local mode="raid"
local secret={}
issecretvalue=function(v) return secret[v]==true end
canaccessvalue=function(v) return not secret[v] end
GetServerTime=function()return now end
GetLocale=function()return "enUS" end
InCombatLockdown=function()return combat end
C_Secrets={ShouldAurasBeSecret=function()return restricted end,ShouldSpellAuraBeSecret=function()return false end}
R.groupMode=function()return mode end
R.db={showReadiness=true,readyExpand=true,afterWipe=true,showBudget=true,shardReserve=4,showPet=true,expectPet="imp",expectSacrifice=true,expectImbue="spellstone",showSessionStats=true}
R.icon=function(k)return k end
R.isLock=true
local a,b,c,d,e="Player-1-00000001","Player-1-00000002","Player-1-00000003","Player-1-00000004","Player-1-00000005"
R.me=a
local m=M.new();R.model=m
M.setRoster(m,{[a]={name="A",class="WARLOCK",connected=true},[b]={name="B",class="WARLOCK",connected=true},[c]={name="C",class="PRIEST",connected=true},[d]={name="D",class="MAGE",connected=true},[e]={name="E",class="PALADIN",connected=false}})
local function state(id,hs,ss,shards,curse)
  assert(M.state(m,id,{t=now,hs=hs,ss=ss,shards=shards,hcd=0,scd=0,curse=curse or "none"},now))
end
state(a,2,1,6,"elements");state(b,1,0,2,"elements");state(c,0,-1,-1);state(d,0,-1,-1);state(e,0,-1,-1)
for id in pairs(m.members) do assert(M.aura(m,id,0,nil,now,now,true)) end
local plans={summons={{id=c,t=now},{id=c,t=now},{id=e,t=now}},ssPlans={{id=a,target=c},{id=b,target=c}},hsClaims={{id=a,conflict=true},{id=b,conflict=true}}}
local v=Q.view(m,now,plans)
eq(v.budget.available,8,"known group shard total")
eq(v.budget.missingHS,2,"confirmed online shortages only")
eq(v.budget.preparedHS,1,"only surplus above owner’s own stone")
eq(v.budget.reservedHS,1,"one extra prepared HS offsets one task")
eq(v.budget.preparedSS,1,"assigned warlock prepared SS counted once")
eq(v.budget.ss,0,"duplicate assignment doesn't double count")
eq(v.budget.ssPlanned,1,"distinct planned targets")
eq(v.budget.summons,1,"dedup and offline summons")
eq(v.budget.reserve,8,"configured reserve for each online warlock")
eq(v.budget.needed,10,"minimum known tasks plus group reserve")
eq(v.budget.short,2,"known shortfall")
eq(v.budget.unknown,false,"complete owner and aura data")
eq(v.budget.personalAvailable,6,"local stock separate")
eq(v.budget.personalShort,0,"local reserve met")
local function issue(key,view)
  for _,row in ipairs(view.issues) do if row.key==key then return row.status,row.detail end end
end
eq(issue("readyMissingHS",v),"missing","confirmed shortages")
eq(issue("readyNoSS",v),"missing","confirmed zero active SS")
eq(issue("readyPlannedSS",v),"missing","planned SS separately reported")
eq(issue("readyDuplicateCurse",v),"warning","duplicate utility declarations")
eq(issue("readyDuplicateHSGroup",v),"warning","HS assignment conflict")
for _,row in ipairs(v.issues) do
  check(row.icon and R.locales.en[row.key] and R.locales.ru[row.key],"localized issue + icon "..row.key)
end
for _,row in ipairs(v.personal) do
  check(row.icon and R.locales.en[row.key] and R.locales.ru[row.key],"localized personal + icon "..row.key)
end
state(b,-1,0,2,"elements")
v=Q.view(m,now,plans)
eq(v.budget.reported,2,"independent shard reports still readable")
eq(v.budget.hsStockUnknown,true,"unknown prepared HS inventory")
eq(v.budget.short,nil,"possible unknown surplus cannot become confirmed deficit")
state(b,1,-1,-1,"none");state(d,-1,-1,-1)
assert(M.aura(m,c,now+90,a,now,now,true))
v=Q.view(m,now,plans)
eq(v.budget.reported,1,"known owner reports count")
eq(v.budget.short,nil,"missing stock can't become known deficit")
eq(v.budget.unknown,true,"plan incomplete")
eq(v.budget.unknownHS,1,"unknown owner not missing")
eq(v.budget.ss,0,"verified active SS costs nothing")
eq(issue("readyExpiringSS",v),"warning","SS expiring soon")
eq(issue("readyUnknownHS",v),"unknown","unavailable owner inventory")
restricted=true
v=Q.view(m,now,plans)
eq(issue("readyUnknownSS",v),"unknown","restricted aura not known active")
eq(issue("readyPlanUnknownSS",v),"unknown","restricted plan is not absent")
eq(issue("readyPlannedSS",v),nil,"restriction cannot create false missing plan")
restricted=false
Q.init();eq(Q.isActive(now),false,"no ready check on login")
check(Q.startCheck(30),"READY_CHECK starts")
local active,why=Q.isActive(now);eq(active,true,"ready check active");eq(why,"readyCheck","reason")
combat=true;eq(Q.isActive(now),false,"automatic preparation suppressed during combat")
combat=false;Q.finishCheck();eq(Q.isActive(now),false,"ready-check completion clears")
Q.encounterEnd(0);active,why=Q.isActive(now);eq(active,true,"failed encounter opens prep");eq(why,"afterWipe","wipe reason")
Q.encounterEnd(1);eq(Q.isActive(now),false,"success clears wipe prep")
Q.encounterEnd(0);eq(Q.isActive(now+61),false,"wipe prep expires")
mode="solo";eq(Q.startCheck(30),false,"solo auto check disabled");check(Q.startCheck(30,true),"manual check solo")
active,why=Q.isActive(now);eq(active,true,"manual active");eq(why,"manualReady","manual reason")
Q.finishCheck();eq(Q.isActive(now),true,"other ready check cannot close manual")
Q.reset();mode="raid";local secretDuration={};secret[secretDuration]=true
check(Q.startCheck(secretDuration),"secret ready check duration defaults safely")
eq(Q.isActive(now+31),false,"fallback duration expires")
Q.encounterEnd(secretDuration);eq(Q.isActive(now),false,"secret encounter outcome ignored")
Q.reset();Q.sample({shards=20});Q.sample({shards=23});Q.sample({shards=20});Q.sample({shards=-1});Q.sample({shards=15});Q.sample({shards=16})
eq(Q.stats.gained,4,"observed increases only");eq(Q.stats.spent,3,"no inference over unavailable gap");eq(Q.stats.gaps,1,"gap tracked")
Q.trade();Q.summon();Q.spell(20707);Q.spell(20707);Q.spell(12345)
eq(Q.stats.hs,1,"confirmed trade counter");eq(Q.stats.summons,1,"declared summon counter");eq(Q.stats.ss,1,"dedup SS use; unrelated spell not counted")
R.itemSpells[98765]="ss";now=now+4;Q.spell(98765);eq(Q.stats.ss,2,"known item spell")
local secretSpell={};secret[secretSpell]=true;Q.spell(secretSpell);eq(Q.stats.ss,2,"secret spell skipped")
Q.reset();eq(Q.stats.gained,0,"new group resets counters");eq(Q.lastShards,nil,"new group reset baseline")
-- Forever-specific optional personal readiness: locale independent IDs and stacked coatings.
UnitExists=function()return true end;UnitIsDeadOrGhost=function()return false end;UnitCreatureFamily=function()return "Бес",23 end
eq(Q.petStatus("imp"),"ready","imp family ID")
eq(Q.petStatus("felhunter"),"missing","wrong demon")
eq(Q.petStatus("none"),nil,"optional demon check disabled")
UnitIsDeadOrGhost=function()return true end;eq(Q.petStatus("any"),"missing","dead pet missing")
UnitIsDeadOrGhost=function()return nil end;eq(Q.petStatus("any"),"unknown","dead state unavailable")
UnitExists=function()return false end;eq(Q.petStatus("any"),"missing","pet does not exist")
UnitExists=function()return nil end;eq(Q.petStatus("any"),"unknown","unit exists inaccessible")
C_UnitAuras={GetUnitAuraBySpellID=function(_,id) if id==18789 then return {spellId=18789} end end}
eq(Q.sacrificeStatus(),"ready","exact sacrifice aura")
C_UnitAuras.GetUnitAuraBySpellID=function()return nil end;eq(Q.sacrificeStatus(),"missing","readable absence")
C_Secrets.ShouldSpellAuraBeSecret=function(id)return id==18789 end;eq(Q.sacrificeStatus(),"unknown","secret aura not absence")
C_Secrets.ShouldSpellAuraBeSecret=function()return false end
C_Item={GetWeaponEnchantInfo=function(slot)eq(slot,0,"main hand");return {{hasEnchant=true,enchantID=1234},{hasEnchant=true,enchantID=8061}} end}
eq(Q.imbueStatus("spellstone"),"ready","stacked oil does not obscure Spellstone")
eq(Q.imbueStatus("firestone"),"missing","known wrong imbue")
C_Item.GetWeaponEnchantInfo=function()return {{hasEnchant=true,enchantID=1824}} end;eq(Q.imbueStatus("firestone"),"ready","Forever Firestone rank")
C_Item.GetWeaponEnchantInfo=function()return {{hasEnchant=true,enchantID=secretSpell}} end;eq(Q.imbueStatus("firestone"),"unknown","secret enchant ID")
C_Item.GetWeaponEnchantInfo=function()error("restricted")end;eq(Q.imbueStatus("firestone"),"unknown","protected read error")
combat=true;eq(Q.imbueStatus("spellstone"),"unknown","skip combat imbue read");eq(Q.sacrificeStatus(),"unknown","skip combat aura read")
print("Raid Lock readiness: "..checks.." local checks passed")
