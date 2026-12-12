return function(M,check,jobs,advance,emit)
-- The saved file is one chunk: write it the way WoW does (all globals in one text).
local function savedFile()
 local parts={}
 for _,name in ipairs({'VoidMarkMarketDB','TaliaaTradeBetaDB','VoidMarkMarketFeedOut'}) do
  local v=_G[name]
  parts[#parts+1]=name..' = '..(v==nil and 'nil' or M.PackValueText(v))
 end
 return table.concat(parts,'\n')
end
local function loadSaved(text)
 local f,err=loadstring(text,'VoidMarkMarket.lua')
 if not f then return nil,err end
 local env={};setfenv(f,env);f();return env
end
local function same(a,b,path)
 path=path or 'root'
 if type(a)~=type(b) then error(path..': '..type(a)..' vs '..type(b)) end
 if type(a)~='table' then
  if a~=b and not (a~=a and b~=b) then error(path..': '..tostring(a)..' vs '..tostring(b)) end
  return
 end
 for k,v in pairs(a) do same(v,b[k],path..'.'..tostring(k)) end
 for k in pairs(b) do if a[k]==nil then error(path..'.'..tostring(k)..' extra') end end
end
local function bigMarket(n)
 local market={}
 for i=1,n do
  local key=i%3==0 and (i..':s0:l'..(i%60)..':p0') or i
  market[key]={itemID=i,marketKey=key,name='Item '..i,volatility=i/7,historyWeight=i/13,fairValue=i*3+0.5,
   lastSeen=1700000000+i,modelReason='Current depth '..i,confidence='Medium',latest={floor=i*11,quantity=i%50+1,at=1700000000+i},
   history={{at=1700000000+i,floor=i*11,median=i*12.25},{at=1700003600+i,floor=i*11+1,median=i*12.75}}}
 end
 return market
end

check('1.26.15 A price store past Lua\'s 262,143-value limit saves and loads again',function()
 VoidMarkMarketDB={};TaliaaTradeBetaDB=nil;VoidMarkMarketFeedOut=nil;M.jobs={};M:InitializeDatabase();jobs()
 local id=M.economyID
 M.db.market=bigMarket(60000)
 M.db.market[7909]={itemID=7909,marketKey=7909,name='Line\nbreak "quoted" \\ \0 end',nan=0/0,inf=1/0,ninf=-1/0,big=2^60,neg=-0.1,flag=true,[true]='t',[2.5]='half',latest={floor=1471,quantity=646},history={}}
 TaliaaTradeBetaDB={market={[1]={itemID=1,volatility=1/3}},scanSequence=4}
 local function copy(v) if type(v)~='table' then return v end local o={} for k,x in pairs(v) do o[k]=copy(x) end return o end
 local expected=copy(VoidMarkMarketDB.economies[id])
 -- Before: this is exactly the in-game error.
 local _,err=loadSaved(savedFile())
 assert(err and err:find('constant table overflow',1,true),'unpacked file should overflow: '..tostring(err))
 emit('PLAYER_LOGOUT')
 -- 1.26.24: every item is saved as archive text (plain strings WoW writes itself)
 local arc=VoidMarkMarketDB.economies[id].marketArchive
 local na=0;for _,t in pairs(arc) do na=na+1;assert(type(t)=='string','archive holds text') end
 assert(na==60000 and not M.IsPacked(arc),'all items archived as text: '..na)
 assert(VoidMarkMarketDB.economies[id].settings==VoidMarkMarketDB.settings and not M.IsPacked(VoidMarkMarketDB.settings),'settings stay readable')
 assert(type(VoidMarkMarketFeedOut)=='table' and not M.IsPacked(VoidMarkMarketFeedOut) and not M.IsPacked(VoidMarkMarketFeedOut.economies),'Warpath feed never packed')
 for _,block in ipairs(type(VoidMarkMarketDB.economies[id].market)=='table' and M.IsPacked(VoidMarkMarketDB.economies[id].market) and VoidMarkMarketDB.economies[id].market or {}) do assert(#block<200000,'blocks stay small: '..#block) end
 local text=savedFile()
 local env,err2=loadSaved(text);assert(env,'packed file loads: '..tostring(err2))
 -- Next login: WoW sets the globals from the file, Market opens them.
 VoidMarkMarketDB,TaliaaTradeBetaDB,VoidMarkMarketFeedOut=env.VoidMarkMarketDB,env.TaliaaTradeBetaDB,env.VoidMarkMarketFeedOut
 M.db=nil;M:InitializeDatabase();jobs()
 assert(M.economyID==id and not M.IsPacked(M.db.market),'market unpacked at load')
 assert(M.unpackFailures==0)
 local e=VoidMarkMarketDB.economies[id]
 for k,v in pairs(expected.market) do same(v,e.market[k],'market '..tostring(k)) end
 local w=M.db.market[7909];assert(w.nan~=w.nan and w.inf==1/0 and w.ninf==-1/0 and w.big==2^60 and w[true]=='t' and w[2.5]=='half','odd values survive')
 assert(M.db.market[59999].volatility==59999/7,'floats exact')
 same({[1]={itemID=1,volatility=1/3}},TaliaaTradeBetaDB.market,'legacy')
 local text2=M:PriceCheckReply('[Line]',7909,'Line',7909) -- still usable after a round trip
 assert(type(text2)=='string')
end)

check('1.26.15 A saved block that cannot be read is kept, not lost',function()
 VoidMarkMarketDB={economies={['TestRealm|Horde']={market={__vmmPacked=1,'return {[5]={itemID=5}}','return {broken'}}}}
 TaliaaTradeBetaDB=nil;M.db=nil;M.jobs={};M:InitializeDatabase();jobs()
 assert(M.unpackFailures==1,'one failure')
 local f=VoidMarkMarketDB.packFailed and VoidMarkMarketDB.packFailed[1]
 assert(f and f.field=='market' and f.blocks[2]=='return {broken','broken text kept in the saved file')
 assert(type(VoidMarkMarketDB.economies['TestRealm|Horde'].market)=='table' and not M.IsPacked(VoidMarkMarketDB.economies['TestRealm|Horde'].market))
end)
end
