-- 1.26.27: bank sync works between accounts, not just between two characters,
-- and a scan can't be marked as received before all of it is there.
return function(M,check,jobs,advance)
local function world()
 local old={C_ChatInfo,GetNumGroupMembers,UnitName,NameUtil,UnitNameUnmodified}
 NameUtil,UnitNameUnmodified=nil,nil
 local acc,cur,packets={},nil,{}
 local w={acc=acc,sent=0}
 UnitName=function() return cur and acc[cur].who or 'Nobody' end
 GetNumGroupMembers=function() return 0 end
 local function use(a) cur=a;local e=acc[a]
  VoidMarkMarketDB=e.root;M.db=e.db;M.root=e.root;M.shareRun=e.run;M.jobs=e.jobs;M.marketIndex=e.index;M.shareRegistered=true end
 local function keep(a) local e=acc[a];e.run=M.shareRun;e.jobs=M.jobs;e.index=M.marketIndex;e.db=M.db end
 C_ChatInfo={RegisterAddonMessagePrefix=function() return 0 end,SendAddonMessage=function(p,m,ch,to)
  assert(#m<=240,'too long');w.sent=w.sent+1;packets[#packets+1]={p,m,ch,acc[cur].who,to};return 0 end}
 -- Log a character in on an account (its saved data carries over).
 function w.login(a,who)
  acc[a]=acc[a] or {root={}};local e=acc[a];e.who=who;cur=a
  VoidMarkMarketDB=e.root;TaliaaTradeBetaDB=nil;M.jobs={};M.shareRun={};M.shareRegistered=true
  M:InitializeDatabase();M:StartSharing();e.root=VoidMarkMarketDB;keep(a)
 end
 function w.logout(a) acc[a].who=nil end
 function w.on(a,fn) use(a);local r=fn(M.db);keep(a);return r end
 function w.jobs(a) use(a);jobs();keep(a) end
 -- One tick: everyone pumps, whispers reach whoever is online under that name.
 function w.step(n,nojobs)
  for _=1,n do advance(.6)
   for a,e in pairs(acc) do if e.who then use(a);M:PumpSharing();if not nojobs then jobs() end;keep(a) end end
   local out=packets;packets={}
   for _,p in ipairs(out) do local got=false
    for a,e in pairs(acc) do if e.who and M.SharingNameKey(p[5])==e.who:lower() then got=true;use(a);M:ReceiveSharing(p[1],p[2],p[3],p[4]);keep(a) end end
    if not got then for a,e in pairs(acc) do if e.who==p[4] then use(a);M:HandlePeerOfflineNotice(("No player named '%s' is currently playing."):format(p[5]));keep(a) end end end
   end
  end
 end
 function w.done() C_ChatInfo,GetNumGroupMembers,UnitName,NameUtil,UnitNameUnmodified=unpack(old,1,5)
  M.jobs={};VoidMarkMarketDB={};TaliaaTradeBetaDB=nil;M:InitializeDatabase();jobs() end
 return w
end
-- Pretend a scan finished: prices stored, not yet handed to the sync.
local function scan(d,prices)
 local at=time();M.marketIndex={}
 for id,floor in pairs(prices) do
  d.market[id]={itemID=id,marketKey=id,name='Item '..id,lastSeen=at,observations=4,confidenceScore=80,volatility=.1,fairValue=floor,latest={floor=floor,quantity=20},history={{at=at,median=floor}}}
 end
 for id in pairs(prices) do M.marketIndex[#M.marketIndex+1]=id end
 d.lastDepthSnapshotAt=at;return at
end
local function run(fn) return function() local w=world();local ok,err=pcall(fn,w);w.done();if not ok then error(err,0) end end end
check('1.26.27 a scan on Soulreaver reaches Voidmark Kitty (Bank offline)',run(function(w)
 w.login('B','Voidmark Bank');w.logout('B')
 w.login('A','Voidmark Soulreaver');w.jobs('A')
 advance(3*86400);w.login('B','Voidmark Kitty')
 w.on('A',function(d) M:QueueScanSharing(scan(d,{[3369]=1500,[3370]=2500})) end)
 w.step(250)
 w.on('B',function(d) local p=d.sharedPrices[3369];assert(p and p.floor==1500,'Kitty never got the price');assert(M:PriceObservation(3369).floor==1500);assert(M:PartnerOnline()) end)
 -- ...and the other way round.
 advance(7200);w.on('B',function(d) M:QueueScanSharing(scan(d,{[3369]=900})) end);w.step(250)
 w.on('A',function(d) assert(d.sharedPrices[3369] and d.sharedPrices[3369].floor==900,'Soulreaver never got the price') end)
end))
check('1.26.27 a character on neither account is still ignored',run(function(w)
 w.login('A','Voidmark Soulreaver');w.jobs('A')
 w.on('A',function() M:ReceiveSharing('VMMkt2',M.economyID..'\tH\t1-1','WHISPER','Voidmark Stranger');assert(not M.shareRun.lastContact and not M.shareRun.reply) end)
end))
check('1.26.27 a scan announced while still being prepared is not counted as received early',run(function(w)
 w.login('B','Voidmark Bank');w.login('A','Voidmark Soulreaver');w.step(120)
 advance(7200)
 local prices={};for i=1,300 do prices[5000+i]=100+i end
 -- Finished scan, only part of it queued so far; heartbeats go out meanwhile.
 local at=w.on('B',function(d) local at=scan(d,prices);for i=1,20 do M:PublishPrice(d.market[5000+i]) end;return at end)
 w.step(120,true)
 w.on('B',function() M:QueueScanSharing(at) end);w.step(300)
 w.on('A',function(d) local n=0;for i=1,300 do if d.sharedPrices[5000+i] then n=n+1 end end;assert(n==300,'got '..n..' of 300') end)
end))
check('1.26.27 a reload before the scan is handed over sends it after login',run(function(w)
 w.login('B','Voidmark Bank');w.login('A','Voidmark Soulreaver');w.step(120)
 advance(7200);w.on('B',function(d) scan(d,{[6001]=77}) end) -- no QueueScanSharing: reloaded first
 w.login('B','Voidmark Bank');w.step(250)
 w.on('A',function(d) assert(d.sharedPrices[6001] and d.sharedPrices[6001].floor==77,'scan lost by the reload') end)
end))
check('1.26.27 other players: accounts swap their character names once paired, then any of them connects',run(function(w)
 w.login('B','Mule Smith');w.on('B',function() M:PairPeer('Hero Jones') end);w.login('B','Alt Smith')
 w.login('B','Mule Smith');w.login('A','Hero Jones');w.on('A',function() M:PairPeer('Mule Smith') end);w.step(150)
 w.on('A',function() assert(M:PartnerFor('Alt Smith') and M:PartnerOnline() and not M:PartnerFor('Hero Jones')) end)
 w.logout('B');advance(7200);w.login('B','Alt Smith')
 w.on('A',function(d) M:QueueScanSharing(scan(d,{[7001]=55})) end);w.step(250)
 w.on('B',function(d) assert(d.sharedPrices[7001] and d.sharedPrices[7001].floor==55) end)
 w.on('A',function() M:PairPeer('off');assert(#M:SyncPartners()==0 and not M:PartnerFor('Alt Smith')) end)
end))
check('1.26.27 swapping Bank for Kitty mid-transfer continues where it stopped',run(function(w)
 w.login('B','Voidmark Bank');w.login('A','Voidmark Soulreaver');w.step(120);advance(7200)
 local prices={};for i=1,2500 do prices[20000+i]=100+i*7 end
 w.on('A',function(d) M:QueueScanSharing(scan(d,prices)) end)
 local function got() return w.on('B',function(d) local n=0;for i=1,2500 do if d.sharedPrices[20000+i] then n=n+1 end end;return n end) end
 for _=1,200 do w.step(1);if got()>200 then break end end
 local part=got();assert(part>200 and part<2500,'partial '..part)
 w.logout('B');w.login('B','Voidmark Kitty');w.step(400)
 assert(got()==2500,'got '..got());w.on('B',function(d) for i=1,2500 do assert(d.sharedPrices[20000+i].floor==100+i*7) end end)
end))
check('1.26.27 archived prices are handed over too, without unpacking them',run(function(w)
 w.login('B','Voidmark Bank');w.login('A','Voidmark Soulreaver');w.step(120);advance(7200)
 w.on('B',function(d) local at=time();d.lastDepthSnapshotAt=at
  local old=M.ArchiveMeta;M.ArchiveMeta=function() return {{key=8001,itemID=8001,lastSeen=at,feedRow='P,8001,'..at..',321,0,40,12',names={}},{key=8002,lastSeen=at,feedRow='garbage',names={}}} end
  M:QueueScanSharing(at,true);jobs();M.ArchiveMeta=old
  assert(rawget(d.market,8001)==nil,'still archived') end)
 w.step(250)
 w.on('A',function(d) local p=d.sharedPrices[8001];assert(p and p.floor==321 and p.quantity==12 and not d.sharedPrices[8002]) end)
end))
end
