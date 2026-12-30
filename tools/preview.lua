-- Illustrative renders of the actual default preview model, not game screenshots.
local R={}
function loadpart(p) assert(loadfile('RaidLock/'..p..'.lua'))('RaidLock',R) end
loadpart('Data'); loadpart('Model'); loadpart('UI')
R.db={};for k,v in pairs(R.defaults) do R.db[k]=v end;R.db.language='en'
R.now=function() return 100000 end;R.demo=true;R.isLock=true
RAID_CLASS_COLORS={WARLOCK={r=.53,g=.53,b=.93},WARRIOR={r=.78,g=.61,b=.43},ROGUE={r=1,g=.96,b=.41},PRIEST={r=1,g=1,b=1},MAGE={r=.41,g=.80,b=.94}}
local rows=R.makeRows(R.previewModel(),R.now())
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
 txt(f,30,40,title,22,'#c4a0f7','start','bold')
 txt(f,30,64,sub,12,'#b3aabb')
 txt(f,w-30,40,'RAID LOCK  /  '..R.version,10,'#b3aabb','end')
end
local f=begin('media/preview-hud.svg',640,590)
label(f,'Compact raid HUD','Interface preview • sample data, not an in-game screenshot',640)
f:write('<g transform="translate(50,90) scale(2)">')
rect(f,0,0,270,35+#rows*19,'#100d19','#47375f',1)
txt(f,7,18,'Raid Lock',13,'#c2a0f7','start','bold')
txt(f,212,17,'PREVIEW',11,'#69d587','end')
btn(f,221,4,23,20,'...');btn(f,246,4,20,20,'X')
rect(f,5,27,260,1,'#47375f')
local iconColors={'#77e4a4','#c587f6','#b58cf3','#e5bc7b'}
local n=0
for i,r in ipairs(rows) do
 local y=30+(i-1)*19
 if r.ico then
  n=n+1;rect(f,8,y+2,15,15,'#20162e','#554071',2)
  f:write(('<path d="M 15.5 %s l 6 6 -6 6 -6 -6 z" fill="%s"/>'):format(y+3,iconColors[n]))
 end
 txt(f,27,y+13,r.left,10.5,hex(r.color or {.92,.91,.96}))
 txt(f,261,y+13,r.right,10.5,hex(r.rightColor or {.92,.91,.96}),'end')
end
f:write('</g>');txt(f,30,570,'Illustrative icons and fonts; layout and rows derived from the addon preview model.',11,'#b3aabb');f:write('</svg>');f:close()
f=begin('media/preview-settings.svg',840,640)
label(f,'Settings and curse assignments','Interface preview • sample data, not an in-game screenshot',840)
f:write('<g transform="translate(30,85) scale(1.2)">')
rect(f,0,0,650,430,'#100d19','#47375f',1)
txt(f,11,23,'Raid Lock · Settings',16,'#c2a0f7','start','bold');btn(f,616,7,26,22,'X')
txt(f,13,48,R.L('settingsHint'),11,'#9695a9')
local columns={{'showMissing','showUnknown','unknownExpanded','showReady','showHSCD','showSS','showSSCD','showStock','stockExpanded','stockShards','stockHS','stockSS'}, {'showCurses','curseExpanded','showNonWarlock','showSolo','showParty','share','locked','hidden'}}
for col,keys in ipairs(columns) do for i,k in ipairs(keys) do
 local flag=R.db[k];btn(f,13+(col-1)*318,61+(i-1)*23,295,22,(flag and '[x]  ' or '[ ]  ')..R.L(k=='hidden' and 'hide' or k),'start',flag and '#69d587' or '#9695a9',10.7)
end end
btn(f,331,251,295,23,'Language: Game language')
btn(f,331,279,30,23,'-');txt(f,369,294,'HUD scale: 1.00',11);btn(f,596,279,30,23,'+')
btn(f,331,318,136,24,'Preview [x]');btn(f,474,318,136,24,'Reset HUD position')
txt(f,15,354,'My curse / bane',12,'#c2a0f7');btn(f,13,362,26,24,'<');btn(f,42,362,237,24,'Unassigned');btn(f,282,362,26,24,'>');btn(f,331,362,279,24,'Resync')
txt(f,15,413,R.version..' · '..R.L('beta'),11,'#9695a9')
f:write('</g></svg>');f:close()
