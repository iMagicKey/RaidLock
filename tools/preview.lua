-- Illustrative renders of the actual default preview model, not game screenshots.
local R={}
function loadpart(p) assert(loadfile('RaidLock/'..p..'.lua'))('RaidLock',R) end
loadpart('Data'); loadpart('Model'); loadpart('Core'); loadpart('Coordination'); loadpart('Readiness'); loadpart('UI')
R.db={};for k,v in pairs(R.defaults) do R.db[k]=v end;R.db.language='en'
R.now=function() return 100000 end;R.demo=true;R.isLock=true
RAID_CLASS_COLORS={WARLOCK={r=.53,g=.53,b=.93},WARRIOR={r=.78,g=.61,b=.43},ROGUE={r=1,g=.96,b=.41},PRIEST={r=1,g=1,b=1},MAGE={r=.41,g=.80,b=.94}}
local model=R.previewModel(); local rows=R.makeRows(model,R.now())
local function escape(s) return (tostring(s):gsub('&','&amp;'):gsub('<','&lt;'):gsub('>','&gt;')) end
local function hex(c) return string.format('#%02x%02x%02x',math.floor(c[1]*255+.5),math.floor(c[2]*255+.5),math.floor(c[3]*255+.5)) end
local function begin(path,w,h)
 local f=assert(io.open(path,'w'));f:write(('<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="0 0 %d %d">'):format(w,h,w,h))
 f:write('<rect width="100%" height="100%" fill="#090810"/>'); return f
end
local function txt(f,x,y,s,size,col,align,weight)
 f:write(('<text x="%s" y="%s" font-family="DejaVu Sans" font-size="%s" fill="%s" text-anchor="%s" font-weight="%s">%s</text>'):format(x,y,size,col or '#ebe8f1',align or 'start',weight or 'normal',escape(s)))
end
local function rect(f,x,y,w,h,fill,stroke,r)
 f:write(('<rect x="%s" y="%s" width="%s" height="%s" fill="%s" stroke="%s" rx="%s"/>'):format(x,y,w,h,fill,stroke or 'none',r or 0))
end
local function btn(f,x,y,w,h,label,align,col,size)
 rect(f,x,y,w,h,'#171222','#47375f',1)
 txt(f,align=='start' and x+8 or x+w/2,y+h/2+4,label,size or 11,col,align or 'middle')
end
local function label(f,title,sub,w)
 txt(f,30,38,title,20,'#c4a0f7','start','bold')
 txt(f,30,64,sub,12,'#b3aabb')
 txt(f,w-30,65,R.version,10,'#b3aabb','end')
end
local shown=math.min(12,#rows)
local h=math.floor(90+1.95*(35+shown*21)+48)
local f=begin('media/preview-hud.svg',640,h)
label(f,'Raid Lock HUD','Sample data, not an in-game screenshot',640)
f:write('<g transform="translate(50,90) scale(1.95)">')
rect(f,0,0,270,35+shown*21,'#100d19','#47375f',1)
txt(f,7,18,'Raid Lock',13,'#c2a0f7','start','bold')
txt(f,166,17,'PREVIEW',11,'#69d587','end')
btn(f,171,4,23,20,'>');btn(f,196,4,23,20,'...');btn(f,221,4,23,20,'');rect(f,226.5,9,12,4,'#aaa2bc');rect(f,230.5,13,4,6,'#aaa2bc');rect(f,231.5,19,2,4,'#aaa2bc');btn(f,246,4,20,20,'-')
rect(f,5,27,260,1,'#47375f')
local iconColors={'#77e4a4','#c587f6','#b58cf3','#e5bc7b'}
local n=0
for i,r in ipairs(rows) do
 if i>shown then break end
 local y=30+(i-1)*21
 if r.ico then
  n=n+1;rect(f,8,y+2,18,18,'#20162e','#554071',2)
  f:write(('<path d="M 15.5 %s l 6 6 -6 6 -6 -6 z" fill="%s"/>'):format(y+3,iconColors[(n-1)%#iconColors+1]))
 end
 txt(f,32,y+13,r.left,10.5,hex(r.color or {.92,.91,.96}))
 txt(f,261,y+13,r.right,10.5,hex(r.rightColor or {.92,.91,.96}),'end')
end
f:write('</g>');txt(f,30,h-18,'Illustrative icon placeholders; actual textures are resolved in-game.',11,'#b3aabb');f:write('</svg>');f:close()
-- New categorized settings, illustrated with the Curses page selected.
f=begin('media/preview-settings.svg',880,735)
label(f,'Categorized settings and curse assignments','Interface illustration - sample data, not an in-game screenshot',880)
f:write('<g transform="translate(30,85) scale(1.24)">')
rect(f,0,0,660,500,'#100d19','#47375f',1)
txt(f,12,23,'Raid Lock - Settings',16,'#c2a0f7','start','bold');btn(f,628,7,25,25,'X')
txt(f,14,47,R.L('hintTitle'),11,'#9695a9')
local selected="curses"
for i,s in ipairs(R.optionSections) do
 btn(f,14,64+(i-1)*34,162,32,R.L(s.key),'start',s.id==selected and '#69d587' or '#ebe8f1')
end
rect(f,186,64,460,380,'#100d19','#47375f',1)
txt(f,198,88,R.L('sectionCurses'),15,'#c2a0f7')
for _,s in ipairs(R.optionSections) do
 if s.id==selected then for i,k in ipairs(s.checks) do
  local flag=R.db[k];btn(f,198,106+(i-1)*30,436,27,(flag and '[x]  ' or '[ ]  ')..R.L(k),'start',flag and '#69d587' or '#9695a9',10.7)
 end end
end
txt(f,198,204,R.L('assign')..': '..R.curseName('elements'),12,'#c2a0f7')
local i=0
for _,c in ipairs(R.curses) do
 if c.id=='none' or c.exclusive then
  local x,y=198+(i%2)*222,217+math.floor(i/2)*39
  rect(f,x,y,214,35,'#171222',c.id=='elements' and '#69d587' or '#47375f',1)
  if c.id~='none' then rect(f,x+7,y+7,22,22,'#38294e','#554071',2);txt(f,x+18,y+22,'*',15,'#c2a0f7','middle') end
  txt(f,x+(c.id=='none' and 8 or 36),y+22,R.curseName(c.id),10.2,c.id=='elements' and '#69d587' or '#ebe8f1')
  i=i+1
 end
end
txt(f,198,346,R.L('requiredCurses'),11,'#c2a0f7')
local j=0;for _,c in ipairs(R.curses) do if c.exclusive then
 local x,y=198+(j%3)*148,358+math.floor(j/3)*31
 local active=R.db[R.requiredCurseKeys[c.id]];btn(f,x,y,140,26,R.curseShort(c.id),'middle',active and '#69d587' or '#9695a9');j=j+1
end end
btn(f,14,453,162,27,R.L('hudCollapse'));btn(f,186,453,130,27,R.L('demo')..' [x]')
txt(f,326,468,R.L('preview'),11,'#69d587')
txt(f,646,492,R.version..' - '..R.L('beta'),10,'#9695a9','end')
f:write('</g>');txt(f,30,718,'Illustrative icons; the client uses native spell textures.',11,'#b3aabb');f:write('</svg>');f:close()
