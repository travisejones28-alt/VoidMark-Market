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
 local packed=VoidMarkMarketDB.economies[id].market
 assert(M.IsPacked(packed) and packed[1]:find('__K=',1,true) and packed[1]:find('"H2",',1,true),'saved as rows with flat history')
 M.db=nil;M:InitializeDatabase();jobs()
 same(expected,VoidMarkMarketDB.economies[id].market,'market after reload')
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
 emit('PLAYER_LOGOUT')
 assert(VoidMarkMarketDB.lastLogoutTimes and VoidMarkMarketDB.lastLogoutTimes.reused>=5990,'logout reused kept texts')
 M.db=nil;M:InitializeDatabase();jobs()
 same(exp2,VoidMarkMarketDB.economies[id].market,'market after reload')
 -- background job fills texts in slices
 local m2=M.db.market
 M.jobs={};M:WarmPackCache();assert(M.jobs['pack-cache'],'warm job queued');jobs()
 M:PackMarketCached(m2);assert(M.lastPackStats.fresh==0,'warm job filled every text: '..M.lastPackStats.fresh)
end)
check('1.26.23 items not scanned for 3 days are saved as finished text and come back exactly when read',function()
 VoidMarkMarketDB={};TaliaaTradeBetaDB=nil;VoidMarkMarketFeedOut=nil;M.jobs={};M:InitializeDatabase();jobs()
 local id=M.economyID
 local now=time()
 M.db.market={}
 for i=1,8000 do local it=item(i); it.lastSeen=i<=1000 and now-3600 or now-30*86400; M.db.market[i]=it end
 local expected=copy(M.db.market)
 -- logout: 7,000 stale items archived, 1,000 recent stay live
 local c=os.clock();emit('PLAYER_LOGOUT');local firstT=os.clock()-c
 local e=VoidMarkMarketDB.economies[id]
 eq=eq or function(a,b) assert(a==b) end
 assert(M.lastArchived==7000,'stale items archived: '..tostring(M.lastArchived))
 local n=0;for k,v in pairs(e.marketArchive) do n=n+1;assert(type(v)=='string','archive holds text') end
 assert(n==7000 and not M.IsPacked(e.marketArchive),'archive saved as plain text, not repacked')
 -- next login: live items unpack, archive stays text
 M.db=nil;M:InitializeDatabase();jobs()
 local live=0;for _ in pairs(M.db.market) do live=live+1 end
 assert(live==1000,'only recent items live: '..live)
 -- reading any item gives the exact saved item (archived ones come back)
 for k,v in pairs(expected) do same(v,M.db.market[k],'item '..tostring(k)) end
 assert(next(M.db.marketArchive)==nil,'every read item left the archive')
 -- second logout: restored but stale items go back; nothing duplicated
 c=os.clock();emit('PLAYER_LOGOUT');local againT=os.clock()-c
 M.db=nil;M:InitializeDatabase();jobs()
 for k,v in pairs(expected) do same(v,M.db.market[k],'item after 2nd reload '..tostring(k)) end
 -- a reload with nothing read: the archive is not converted again
 emit('PLAYER_LOGOUT');M.db=nil;M:InitializeDatabase();jobs()
 c=os.clock();emit('PLAYER_LOGOUT');local quickT=os.clock()-c
 print(('ARCHIVE 8,000 items (1,000 recent): first logout %.2f s, logout with archive untouched %.2f s'):format(firstT,quickT))
 assert(quickT<firstT*0.4,'reload with an untouched archive should be much quicker')
 M.db=nil;M:InitializeDatabase();jobs()
 -- a scan of an archived item continues its history
 local k=5000
 local m=M.db.market[k];assert(m and #m.history==30,'archived item read back with its history')
 m.lastSeen=now;table.insert(m.history,{at=now,median=1,depthValue=1,quantity=1,floor=1,listings=1})
 emit('PLAYER_LOGOUT');M.db=nil;M:InitializeDatabase();jobs()
 assert(rawget(M.db.market,k) and #M.db.market[k].history==31 and not M.db.marketArchive[k],'updated item live, not duplicated')
 -- damaged archive text: kept, item reads as missing, no error
 M.db.marketArchive[424242]='9|{broken'
 assert(M.db.market[424242]==nil and M.db.marketArchive[424242]=='9|{broken','damaged text kept')
 M.db.marketArchive[424242]=nil
 -- merging a split realm copy brings archives along
 local other={market={},marketArchive={},marketArchiveSchemas=M.db.marketArchiveSchemas}
 for kk,v in pairs(M.db.marketArchive) do other.marketArchive[kk]=v;break end
 local mk=next(other.marketArchive)
 local restored=M:RestoreAllArchived(other)
 assert(restored==1 and type(other.market[mk])=='table','split copy archive restored for merging')
end)
end
