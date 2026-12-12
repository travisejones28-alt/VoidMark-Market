return function(M,check,jobs,advance,emit)
-- 1.26.19: the price store is saved as rows + one-line history. Same data
-- back, far smaller file (the 100+ MB file froze every reload).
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
local function copy(v) if type(v)~='table' then return v end local o={} for k,x in pairs(v) do o[k]=copy(x) end return o end
-- an item shaped like a real Market item after 30 Auctionator scans
local function item(i)
 local h={}
 for j=1,30 do h[j]={at=1765000000+j*3600*7+i,median=1000+i*13+j,depthValue=990+i*13+j*0.5,quantity=(i+j)%80+1,floor=950+i*12,listings=(i*j)%40+1} end
 return {itemID=i,marketKey=i,name='Item '..i,quality=2,level=40+i%20,texture=133000+i,vendorPrice=i*3,
  itemLink='|cff1eff00|Hitem:'..i..'::::::::60:::::|h[Item '..i..']|h|r',itemLevel=0,battlePetSpeciesID=0,
  firstSeen=1765000000,lastSeen=1765700000+i,history=h,totalObservations=45,observations=30,
  latest={at=1765700000+i,median=1100+i,depthValue=1090.25+i,quantity=i%80+1,floor=1000+i,listings=i%40+1,q25=1010+i,q75=1200+i,
   ceiling=1500+i,cheapQuantity=4,cheapCost=4000+i,floorQuantity=2,meaningfulFloor=1001+i,spreadRatio=1.21+i/1e5,scanID=77},
  fairValue=1080+i,historicalFair=1070+i,historyWeight=0.55,freshLaunchWeight=0.45,volatility=0.0731+i/1e6,
  confidenceScore=88,confidence='High',historySpan=600000,developingMarket=false,activityScore=61,activity='Active',
  supplyChange=3,supplyChangePct=0.0412+i/1e7,medianMovePct=-0.012+i/1e8,floorMovePct=0.004,priceAdvantage=0.12+i/1e6,
  estimatedNetUnit=40+i%9,estimatedNetPct=0.0391+i/1e7,estimatedCheapNet=120,estimatedCheapROI=0.07,opportunityScore=12,
  modelReason='Current depth = 45% lower quartile + 55% median; historical weight 55% (30 recent samples, 166 hours)',
  risks={'thin'},reasons={'below fair'},depth={[1]=4,[2]=9},recordedSaleSamples=0,minBuyObservations=3,absoluteProfitGate=10000,vendorArbitrage=false}
end
check('1.26.19 price store saved as rows: same data, much smaller, loads fast',function()
 local market={}
 for i=1,20000 do market[i]=item(i) end
 market[999999]={itemID=999999,history={{at=5,median=1,odd='kept'}},weird={[1]='x'},[true]='t'} -- odd history stays a table
 market[888888]={itemID=888888,history={}}
 market[777777]='not a table'
 local expected=copy(market)
 local c1,c2=copy(market),copy(market)
 local t=os.clock();local old=M.PackTable(c1);local oldPack=os.clock()-t
 t=os.clock();local new=M.PackTable(c2,true);local newPack=os.clock()-t
 t=os.clock();M.UnpackTable(old);local oldLoad=os.clock()-t
 print(('TIME save old %.2f s / new %.2f s; load old %.2f s'):format(oldPack,newPack,oldLoad))
 local function size(p) local n=0 for i=1,#p do n=n+#p[i] end return n end
 local oldSize,newSize=size(old),size(new)
 print(('SIZE 20,000 items x 30 scans: old %.1f MB -> new %.1f MB (%d%%)'):format(oldSize/1048576,newSize/1048576,math.floor(newSize*100/oldSize+0.5)))
 assert(newSize<oldSize*0.6,'rows should save 40%+: '..newSize..' vs '..oldSize)
 for _,block in ipairs(new) do assert(#block<200000,'blocks stay small') end
 local t0=os.clock()
 local back=M.UnpackTable(new)
 local secs=os.clock()-t0
 print(('LOAD 20,000 items x 30 scans: %.2f s'):format(secs))
 same(expected,back,'market')
 assert(back[999999].history[1].odd=='kept' and back[777777]=='not a table','odd entries survive')
 -- old saved files still load, and a full save/load round trip through the addon keeps everything
 same(expected,M.UnpackTable(old),'old format')
 eq=eq or function(a,b) assert(a==b) end
 assert(M.HistoryFlat({{at=1,median=0/0}})==nil,'NaN history stays a table')
 local h=M.HistoryParse(M.HistoryText(market[5].history));same(market[5].history,h,'history text')
end)
check('1.26.19 logout packs the market as rows and the next login reads it back',function()
 VoidMarkMarketDB={};TaliaaTradeBetaDB=nil;VoidMarkMarketFeedOut=nil;M.jobs={};M:InitializeDatabase();jobs()
 local id=M.economyID
 M.db.market={};for i=1,300 do M.db.market[i]=item(i) end
 local expected=copy(M.db.market)
 emit('PLAYER_LOGOUT')
 local arc=VoidMarkMarketDB.economies[id].marketArchive
 local t=arc[7]
 assert(type(t)=='string' and t:sub(1,3)=='A2\3' and t:find('__r=',1,true) and t:find('"H2",',1,true),'saved as archive rows with flat history')
 local h=M.ArchiveHeader(t);assert(h.itemID==7 and h.names[1]=='Item 7' and h.feedRow==nil or h.feedRow:find('^P,7,'),'archive header')
 M.db=nil;M:InitializeDatabase();jobs()
 for k,v in pairs(expected) do same(v,VoidMarkMarketDB.economies[id].market[k],'market after reload '..k) end
 assert(M.db.market[7].history[30].median==expected[7].history[30].median)
end)
check('1.26.22 logout reuses saved texts of unchanged items, rewrites changed ones exactly',function()
 VoidMarkMarketDB={};TaliaaTradeBetaDB=nil;VoidMarkMarketFeedOut=nil;M.jobs={};M:InitializeDatabase();jobs()
 local id=M.economyID
 M.db.market={};for i=1,6000 do M.db.market[i]=item(i) end
 local market=M.db.market
 for _,m in pairs(market) do m.lastSeen=time() end -- recently scanned: stays live
 local c=os.clock();local cold=M:PackMarketCached(market);local coldT=os.clock()-c
 eq=eq or function(a,b) assert(a==b) end
 assert(M.lastPackStats.fresh==6000,'first pack writes all')
 M.jobs={};M:WarmPackCache();jobs() -- background job keeps the texts
 -- background job fills texts (already filled here); change a few items in every way
 market[1].fairValue=market[1].fairValue+1                       -- number
 market[2].name='Renamed'                                         -- text, same length class
 market[3].itemLink=market[3].itemLink:gsub(':60:',':59:')        -- text, same length
 table.insert(market[4].history,{at=1767000000,median=5,depthValue=5,quantity=1,floor=5,listings=1}) -- history append
 market[5].history[10].median=market[5].history[10].median+0.25  -- history edit in place
 market[6].latest.floor=market[6].latest.floor+1                   -- nested table
 market[7].newField=true                                           -- added field
 market[8].risks=nil                                               -- removed field
 market[9].volatility=market[9].volatility+1e-12                   -- tiny float change
 market[6001]=item(6001);market[6001].lastSeen=time()             -- new item
 market[10]=nil                                                    -- removed item
 local expected=copy(market)
 c=os.clock();local warm=M:PackMarketCached(market);local warmT=os.clock()-c
 print(('CACHE 6,000 items: first save %.2f s, next save %.2f s (%d rewritten, %d kept)'):format(coldT,warmT,M.lastPackStats.fresh,M.lastPackStats.reused))
 assert(M.lastPackStats.fresh==10,'only changed/new items rewritten: '..M.lastPackStats.fresh)
 assert(warmT<coldT*0.5,'kept texts should make the save much faster')
 for _,b in ipairs(warm) do assert(#b<200000,'blocks stay small') end
 same(expected,M.UnpackTable(warm),'cached save reads back exactly')
 -- the real logout path uses it, and the next login reads everything back
 local exp2=copy(market)
 M.jobs={};M:WarmPackCache();jobs()
 emit('PLAYER_LOGOUT')
 assert(VoidMarkMarketDB.lastLogoutTimes and VoidMarkMarketDB.lastLogoutTimes.reused>=5990,'logout reused kept texts: '..tostring(VoidMarkMarketDB.lastLogoutTimes and VoidMarkMarketDB.lastLogoutTimes.reused))
 M.db=nil;M:InitializeDatabase();jobs()
 for k,v in pairs(exp2) do same(v,VoidMarkMarketDB.economies[id].market[k],'market after reload '..tostring(k)) end
end)
check('1.26.24 every item is saved as archive text; reload only converts what the session read',function()
 VoidMarkMarketDB={};TaliaaTradeBetaDB=nil;VoidMarkMarketFeedOut=nil;M.jobs={};M:InitializeDatabase();jobs()
 local id=M.economyID
 local now=time()
 M.db.market={}
 for i=1,8000 do local it=item(i); it.lastSeen=now-3600; M.db.market[i]=it end
 local expected=copy(M.db.market)
 local c=os.clock();emit('PLAYER_LOGOUT');local firstT=os.clock()-c
 local e=VoidMarkMarketDB.economies[id]
 assert(M.lastArchived==8000,'all items archived: '..tostring(M.lastArchived))
 local n=0;for _,v in pairs(e.marketArchive) do n=n+1;assert(type(v)=='string') end
 assert(n==8000 and not M.IsPacked(e.marketArchive),'archive saved as plain text')
 -- next login: nothing converted, items found by name and item ID without reading them
 M.db=nil;M:InitializeDatabase();jobs()
 assert(next(M.db.market)==nil,'no live items until read')
 assert(M.nameIndex['Item 4321']==4321 and M.itemIndex[4321] and M.itemIndex[4321][1]==4321,'archived items indexed')
 local key,name=M:FindPriceCheckItem('item 4321');assert(key==4321 and name=='Item 4321','typed price check finds an archived item: '..tostring(key)..' '..tostring(name))
 assert(rawget(M.db.market,4321),'chosen item read back')
 local sk=M:ShopFindItemByName('Item 77');assert(sk==77,'shop name search finds archived')
 -- a reload where the session read only a few items is quick
 c=os.clock();emit('PLAYER_LOGOUT');local quickT=os.clock()-c
 print(('ARCHIVE 8,000 items: first logout %.2f s, logout after reading 1 item %.2f s'):format(firstT,quickT))
 assert(quickT<firstT*0.3,'quick reload')
 -- the Warpath feed still lists archived items' prices
 local fe=type(VoidMarkMarketFeedOut)=='table' and VoidMarkMarketFeedOut.economies and VoidMarkMarketFeedOut.economies[id]
 assert(fe and #fe.rows>=7900,'feed lists archived prices: '..tostring(fe and #fe.rows))
 M.db=nil;M:InitializeDatabase();jobs()
 -- reading every item gives back exactly what was saved
 for k,v in pairs(expected) do same(v,M.db.market[k],'item '..tostring(k)) end
 emit('PLAYER_LOGOUT');M.db=nil;M:InitializeDatabase();jobs()
 for k,v in pairs(expected) do same(v,M.db.market[k],'item after another reload '..tostring(k)) end
 -- an archived item updated by a scan keeps its history and is not duplicated
 emit('PLAYER_LOGOUT');M.db=nil;M:InitializeDatabase();jobs()
 local m=M.db.market[5000];assert(m and #m.history==30,'archived item read back with history')
 m.lastSeen=now;table.insert(m.history,{at=now,median=1,depthValue=1,quantity=1,floor=1,listings=1})
 emit('PLAYER_LOGOUT');M.db=nil;M:InitializeDatabase();jobs()
 assert(#M.db.market[5000].history==31 and rawget(M.db.market,5000) and not M.db.marketArchive[5000],'updated once, no duplicate')
 -- damaged archive text: kept, item reads as missing, no error
 M.db.marketArchive[424242]='A2\3' .. '9\3\3\3\3x\1{broken'
 assert(M.db.market[424242]==nil and M.db.marketArchive[424242],'damaged text kept')
 M.db.marketArchive[424242]=nil
 -- 1.26.23 texts (no header) are upgraded when read in
 local legacy={market={},marketArchive={},marketArchiveSchemas=M.db.marketArchiveSchemas}
 local K=M.db.marketArchiveSchemas[1]
 local _,row=M.db.marketArchive[1]:match('^A2\3(%d+)\3.-\1(.*)$')
 legacy.marketArchive[1]='1|'..row
 M:AttachArchive(legacy)
 assert(type(rawget(legacy.market,1))=='table' and legacy.market[1].itemID==1,'legacy archive text read back')
 -- merging a split realm copy brings archives along
 local other={market={},marketArchive={[2]=M.db.marketArchive[2]},marketArchiveSchemas=M.db.marketArchiveSchemas}
 assert(M:RestoreAllArchived(other)==1 and type(other.market[2])=='table','split copy archive restored for merging')
end)
end
