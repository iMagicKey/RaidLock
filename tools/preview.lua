-- Illustrative renders of the actual default preview model, not game screenshots.
local R={}
function loadpart(p) assert(loadfile('RaidLock/'..p..'.lua'))('RaidLock',R) end
loadpart('Data'); loadpart('Model'); loadpart('Core'); loadpart('Coordination'); loadpart('Session'); loadpart('UI')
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
local h=math.floor(90+1.95*(38+shown*21)+48)
local f=begin('media/preview-hud.svg',640,h)
label(f,'Raid Lock HUD','Sample data, not an in-game screenshot',640)
f:write('<g transform="translate(50,90) scale(1.95)">')
rect(f,0,0,270,38+shown*21,'#100d19','#47375f',1)
txt(f,7,18,'Raid Lock',13,'#c2a0f7','start','bold')
txt(f,216,17,'PREVIEW',11,'#69d587','end')
for _,x in ipairs({227.5,232.5,237.5}) do rect(f,x-1,13,2,2,'#c2a0f7') end
rect(f,251,13.25,10,1.5,'#c2a0f7')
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
-- Consolidated visibility switches, illustrated with General selected.
f=begin('media/preview-settings.svg',880,735)
label(f,'General settings','Interface illustration - sample data, not an in-game screenshot',880)
f:write('<g transform="translate(30,85) scale(1.24)">')
rect(f,0,0,660,500,'#100d19','#47375f',1)
txt(f,12,23,'Raid Lock - Settings',16,'#c2a0f7','start','bold');btn(f,628,7,25,25,'X')
txt(f,14,47,R.L('hintTitle'),11,'#9695a9')
local selected="main"
rect(f,8,64,174,380,'#171221')
for i,s in ipairs(R.optionSections) do
 local y=68+(i-1)*34
 if s.id==selected then rect(f,14,y,162,32,'#48306b') end
 txt(f,24,y+20,R.L(s.key),12,s.id==selected and '#c2a0f7' or '#ebe8f1')
end
txt(f,24,419,R.L('sessionStats'),12,'#ebe8f1')
txt(f,198,88,R.L('sectionMain'),15,'#c2a0f7')
for _,s in ipairs(R.optionSections) do
 if s.id==selected then for i,k in ipairs(s.checks) do
  local flag=R.db[k];local y=106+(i-1)*30
  rect(f,201,y+3,18,18,'#18131e','#8b7959',2)
  if flag then f:write(('<path d="M205 %s l4 4 9 -10" fill="none" stroke="#efc95d" stroke-width="2.4" stroke-linecap="round"/>'):format(y+11)) end
  txt(f,228,y+16,R.L(k),12,'#ebe8f1')
 end end
end
rect(f,17,456,18,18,'#18131e','#8b7959',2)
f:write('<path d="M21 464 l4 4 9 -10" fill="none" stroke="#efc95d" stroke-width="2.4"/>')
txt(f,44,469,R.L('demo'),12)
txt(f,156,468,R.L('preview'),11,'#69d587')
txt(f,646,492,R.version..' - '..R.L('beta'),10,'#9695a9','end')
f:write('</g>');txt(f,30,718,'Illustrative icons; the client uses native spell textures.',11,'#b3aabb');f:write('</svg>');f:close()
