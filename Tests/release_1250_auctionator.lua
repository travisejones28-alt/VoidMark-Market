return function(M,check,jobs,advance,emit)
check('1.25.0 Prices come from Auctionator scans: full and summary scans feed Market, price checks, auto scan per character',function()
 VoidMarkMarketDB={};TaliaaTradeBetaDB=nil;M.jobs={};M:InitializeDatabase();jobs()
 local reg,started=nil,0
 Auctionator={EventBus={Register=function(_,l,names) reg={l=l,names=names} end},
  FullScan={Events={ScanStart='rs',ScanComplete='rc',ScanFailed='rf'}},
  IncrementalScan={Events={ScanStart='is',ScanComplete='ic',ScanFailed='if'}},
  State={IncrementalScanFrameRef={InitiateScan=function() started=started+1 end}},
  Config={Options={REPLICATE_SCAN='r'},Get=function() return false end},
  API={v1={GetAuctionPriceByItemLink=function(_,l) if l:find('item:91599') then return 5000 end end,
   GetAuctionAgeByItemLink=function() return 0 end}}}
 M.auctionatorHooked=nil
 assert(M:HookAuctionator(),'hooked');assert(#reg.names==6,'six events')
 -- Scan starting pauses the sniper.
 M.ahOpen=true
 reg.l:ReceiveEvent('rs');assert(M:AuctionatorBusy() and not M:SnipeCanRun(),'sniper waits')
 -- Full scan rows (Auctionator's replicate rows).
 local function row(id,count,buyout,owner)
  return {replicateInfo={'Fish '..id,1,count,1,true,1,0,0,0,buyout,0,false,nil,owner or 'Other','Other-TestRealm',0,id,true},
   itemLink='|cffffffff|Hitem:'..id..'::::::::60:::::::|h[Fish '..id..']|h|r'}
 end
 reg.l:ReceiveEvent('rc',{row(91500,5,500),row(91500,2,240),row(91500,1,90,UnitName('player'))})
 assert(not M:AuctionatorBusy(),'scan done');jobs()
 local m=M.db.market[91500];assert(m and m.latest and m.latest.floor==90,'floor '..tostring(m and m.latest and m.latest.floor))
 assert(M.db.latestScan and M.db.latestScan.source=='Auctionator full scan','latest scan from Auctionator')
 local text=M:PriceCheckReply('|cffffffff|Hitem:91500::::::::60:::::::|h[Fish 91500]|h|r')
 assert(text:find('90c',1,true) and text:find('8 seen during last scan',1,true),text)
 -- Older-style Auctionator rows (auctionInfo) work the same; /vmm auctionator reports it.
 advance(1000)
 reg.l:ReceiveEvent('rc',{{auctionInfo={'Old Style',1,4,1,true,1,0,0,0,800,0,false,nil,'Other','Other-TestRealm',0,91502,true},
  itemLink='|cffffffff|Hitem:91502::::::::60:::::::|h[Old Style]|h|r'}});jobs()
 assert(M.db.market[91502] and M.db.market[91502].latest.floor==200,'auctionInfo rows read')
 local d=M:AuctionatorDiag();assert(d.hooked and d.lastItems==1 and d.lastKind=='full' and d.lastEvent=='rc',tostring(d.lastItems))
 M:AuctionatorStatus()
 -- Summary scan (Auctionator's default): lowest price and how many up.
 advance(1000)
 reg.l:ReceiveEvent('is');reg.l:ReceiveEvent('ic',{{itemKey={itemID=91501,itemLevel=0,itemSuffix=0,battlePetSpeciesID=0},minPrice=4899,totalQuantity=22}})
 jobs()
 text=M:PriceCheckReply('|cffffffff|Hitem:91501::::::::60:::::::|h[Redgill]|h|r')
 assert(text:find('48s 99c',1,true) and text:find('22 seen during last scan',1,true),text)
 -- Nothing in Market: Auctionator's own saved price answers.
 text=M:PriceCheckReply('|cffffffff|Hitem:91599::::::::60:::::::|h[Other Fish]|h|r')
 assert(text:find('50s',1,true) and text:find('Auctionator, seen today',1,true),text)
 -- Scan button starts Auctionator's scan.
 M.db.lastFreshScanRequestAt=0
 assert(M:RequestFreshScan()==true and started==1,'scan started')
 assert(M:RequestFreshScan()==false and started==1,'not twice while scanning')
 -- Auto scan is per character: off for an alt until turned on, on for Voidmark Bank.
 local oldName,nu,un=UnitName,NameUtil,UnitNameUnmodified;NameUtil=nil;UnitNameUnmodified=nil
 UnitName=function() return 'Some Alt' end
 assert(not M:IsAutoScanCharacter());M:SetAutoScanCharacter(true);assert(M:IsAutoScanCharacter())
 UnitName=function() return 'Voidmark Bank' end;assert(M:IsAutoScanCharacter())
 UnitName,NameUtil,UnitNameUnmodified=oldName,nu,un
 -- No Auctionator: says so, never scans by itself.
 Auctionator=nil;M.auctionatorHooked=nil;M.auctionatorScanning=nil
 local ok,why=M:StartAuctionatorScan(true);assert(not ok and why:find('Auctionator',1,true))
 M.ahOpen=false
end)
end
