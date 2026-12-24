unpack=unpack or table.unpack
local clock=1000000; local ms=0; local calls={}; local money=100000000
function time() return math.floor(clock) end
function GetTime() return clock end
function debugprofilestop() ms=ms+0.02; return ms end
function GetBuildInfo() return '1.60.1','69913','',16001 end
function GetNormalizedRealmName() return 'TestRealm' end
function GetRealmName() return 'TestRealm' end
function UnitFactionGroup() return 'Horde' end
function UnitName() return 'Tester' end
function GetMoney() return money end
function date(fmt,v) return os.date(fmt,v) end
WOW_PROJECT_ID=1
DEFAULT_CHAT_FRAME={AddMessage=function() end}; SlashCmdList={}; Enum={ItemCommodityStatus={Commodity=2,Item=1},AuctionHouseSortOrder={Price=0}}
local frames={}; local methods={}
function methods:SetScript(k,v) self.scripts[k]=v end
function methods:RegisterEvent(k) self.events[k]=true end
function methods:GetWidth() return self.width or 1600 end
function methods:GetHeight() return self.height or 900 end
function methods:SetSize(w,h) self.width=w; self.height=h end
function methods:SetWidth(w) self.width=w end
function methods:SetHeight(h) self.height=h end
function methods:SetText(t) self.text=tostring(t) end
function methods:GetText() return self.text or '' end
function methods:GetStringHeight() return 450 end
function methods:Show() self.shown=true end
function methods:Hide() self.shown=false end
function methods:SetShown(v) self.shown=v end
function methods:IsShown() return self.shown~=false end
function methods:SetChecked(v) self.checked=v end
function methods:GetChecked() return self.checked end
function methods:SetEnabled(v) self.enabled=v end
local noop=function() end
setmetatable(methods,{__index=function() return noop end})
function CreateFrame(kind,name,parent,template)
  local f=setmetatable({scripts={},events={},shown=true},{__index=methods}); frames[#frames+1]=f; return f
end
function methods:CreateFontString() return CreateFrame('FontString') end
function methods:CreateTexture() return CreateFrame('Texture') end
function methods:SetScale(v) self.scale=v end
function methods:GetScale() return self.scale or 1 end
function methods:SetPoint(...) self.point={...} end
function methods:GetPoint() return unpack(self.point or {'CENTER',UIParent,'CENTER',0,0}) end
UIParent=CreateFrame('Frame'); UIParent:SetSize(1600,900)
local function spy(k) return function(...) calls[#calls+1]={k,...} end end
local ready=true; local commodity=false; local searchRows={}; local full=true; local has=false; local replicateRows=0
C_AuctionHouse={
 IsThrottledMessageSystemReady=function() return ready end,
 GetItemKeyInfo=function() return {isCommodity=commodity} end,
 GetItemCommodityStatus=function() return commodity and 2 or 1 end,
 HasSearchResults=function() return has end,
 ReplicateItems=spy('replicate'),SendSearchQuery=spy('search'),RefreshItemSearchResults=spy('refresh-item'),
 RefreshCommoditySearchResults=spy('refresh-commodity'),RequestMoreItemSearchResults=spy('more-item'),
 RequestMoreCommoditySearchResults=spy('more-commodity'),SendBrowseQuery=spy('browse'),QueryOwnedAuctions=spy('owned'),
 HasFullItemSearchResults=function() return full end,HasFullCommoditySearchResults=function() return full end,
 GetNumItemSearchResults=function() return #searchRows end,GetNumCommoditySearchResults=function() return #searchRows end,
 GetItemSearchResultInfo=function(_,i) return searchRows[i] end,GetCommoditySearchResultInfo=function(_,i) return searchRows[i] end,
 PlaceBid=spy('bid'),StartCommoditiesPurchase=spy('quote'),ConfirmCommoditiesPurchase=spy('confirm'),CancelCommoditiesPurchase=spy('cancel-quote'),
 GetNumReplicateItems=function() return replicateRows end,
 GetReplicateItemInfo=function(i)
   if i==12 then error('Bad row') end
   local id=i%1500+1
   return 'Item '..id,999,1,1,true,1,0,0,0,i%8==0 and 500 or 4500,0,false,nil,'Other','Other-TestRealm',0,id,true
 end,
 GetReplicateItemLink=function(i) return '|Hitem:'..(i%1500+1)..':0:0:0:0:0:0:0|h[Item]|h' end,
 GetNumOwnedAuctions=function() return 0 end,GetOwnedAuctionInfo=function() end,
}
function GetItemInfo(id) return 'Test item','link',1,1,1,'Armor','Cloth',1,'',999,100 end
local M={}; local addon=VMM_ADDON_PATH or './'
for line in io.lines(addon..'VoidMarkMarket.toc') do
  if line:match('%.lua$') then assert(loadfile(addon..line))('VoidMarkMarket',M) end
end
local total=0
local function check(name,fn)
  local ok,err=pcall(fn); if not ok then error('FAIL '..name..': '..tostring(err)) end
  total=total+1; print('PASS '..name)
end
local function emit(e,...) M.eventFrame.scripts.OnEvent(M.eventFrame,e,...) end
local function jobs(clockStep)
  local count=0; while next(M.jobs) do if clockStep then clock=clock+clockStep end; M:RunJobs(); count=count+1; assert(count<10000,'jobs stuck') end; return count
end
local function advance(s) clock=clock+s end
local function resetQueue()
 M.ahOpen=true
 M:CancelRequests('test reset'); M.queue.waiting={};M.queue.dedupe={};M.queue.active=nil; M.queue.nextSend=0
 M.execution={state='idle',message='idle'};M.db.pending={};M.db.settings.depositReserve=0;M.db.quoteGuardUntil=0
 calls={};ready=true;has=false;full=true;commodity=false
end
local market
local function mk()
 M.db.market[5001]=nil
 local g={itemID=5001,marketKey=5001,itemSuffix=0,name='Ritual Gloves',quantity=21,listings=21,floorUnitPrice=500,ceilingUnitPrice=5000,priceLevels={[500]=1,[4500]=10,[5000]=10}}
 for i=1,4 do advance(1000); market=M:UpdateMarketFromGroup(g,i,time()) end
 return market
end
local function selectReady(isCom,qty)
 resetQueue();commodity=isCom;market=mk();M:RebuildIndexes();jobs()
 market.vendorPrice=0; local o=M:MakeOpportunity(market);assert(o)
 M:SelectOpportunity(o);M:RevalidateSelected(qty or 1);M:PumpQueue()
 if isCom then searchRows={{unitPrice=500,quantity=10,numOwnerItems=0}}
 else searchRows={{auctionID=42,quantity=1,buyoutAmount=500,itemKey=M:ItemKey(market)}} end
 emit(isCom and 'COMMODITY_SEARCH_RESULTS_UPDATED' or 'ITEM_SEARCH_RESULTS_UPDATED',isCom and 5001 or M:ItemKey(market)); jobs()
 assert(M.execution.state=='ready',M.execution.message)
end
check('All TOC modules load',function() assert(M.ExecutionTick and M.RenderUI and M.Sync) end)
check('Idempotent legacy migration and startup safety',function()
 TaliaaTradeBetaDB={schemaVersion=3,market={[100]={itemID=100,marketKey=100,name='Legacy',history={},latest={floor=100},fairValue=200}},scanSequence=9}
 M:InitializeDatabase();jobs(); assert(M.db.market[100]==TaliaaTradeBetaDB.market[100]);assert(M.root.legacyImported);assert(M.db.scanSequence==9)
 local old=M.db.market[100];M:InitializeDatabase();jobs();assert(M.db.market[100]==old);assert(M.db.settings.safeMode==nil)
end)
check('Bait-resistant model, bounded history, vendor return index',function()
 mk();assert(market.fairValue>4000);assert(market.latest.meaningfulFloor==4500);assert(market.vendorPrice==100)
 assert(market.confidenceScore<=62,'within-day confidence cap');assert(market.observations==4)
 for i=1,40 do advance(1000);M:UpdateMarketFromGroup({itemID=5001,marketKey=5001,name='Ritual Gloves',quantity=2,listings=2,floorUnitPrice=500,ceilingUnitPrice=4500,priceLevels={[500]=1,[4500]=1}},i,time()) end
 assert(#market.history==30)
end)
check('Cached/repeated observations do not inflate confidence',function()
 local count=market.totalObservations
 M:UpdateMarketFromGroup({itemID=5001,marketKey=5001,quantity=1,listings=1,floorUnitPrice=1,ceilingUnitPrice=1,priceLevels={[1]=1}},99,time())
 assert(market.totalObservations==count)
end)
check('Random suffix identity is isolated',function()
 assert(M:Suffix('|Hitem:123:0:0:0:0:0:-18:0|h[Thing]|h')==-18)
 assert(M:Key(123,-18)~=M:Key(123,-19));assert(M:Key(123,-18,1)~=M:Key(123,-18,2)); assert(M:Suffix(nil)==nil)
end)
check('Money formatting handles negative profit',function() assert(M:Money(-101)=='-0g 1s 1c') end)
check('Risk caps and reserved money',function()
 mk();local e=M:Economics(market,500,1,'resale');local pass,why=M:CheckRisk(market,e);assert(pass,table.concat(why,';'))
 M.db.settings.maxTransaction=400;assert(not M:CheckRisk(market,e));M.db.settings.maxTransaction=100000
 M.db.pending[9]={cost=99999999,marketKey=5001,character=M.characterID,status='unknown'};M.exposureDirty=true
 assert(not M:CheckRisk(market,e));M.db.pending={}
end)
check('Request dedupe, throttle, priorities',function()
 resetQueue();ready=false
 assert(M:QueueRequest({id='low',kind='browse',query={},priority=1})); assert(not M:QueueRequest({id='low',kind='browse'}))
 M:QueueRequest({id='high',kind='owned',priority=100});M:PumpQueue();assert(#calls==0)
 ready=true;M:PumpQueue();assert(calls[1][1]=='owned');emit('OWNED_AUCTIONS_UPDATED');assert(not M.queue.active)
end)
check('Timeouts retry once then stop',function()
 resetQueue();local fail
 M:QueueRequest({id='test',kind='owned',fail=function(e)fail=e end});M:PumpQueue();advance(16);M:PumpQueue();advance(16);M:PumpQueue()
 assert(fail and not M.queue.active);assert(M.queue.stats.retries>=1)
end)
check('Existing searches use refresh; cached rows never unlock EXECUTE',function()
 resetQueue();mk();has=true;M:Search(market,100,function() end);M:PumpQueue();assert(calls[1][1]=='refresh-item')
 assert(M.execution.state=='idle');M:CancelRequests('end')
end)
check('Search pagination waits for complete results',function()
 resetQueue();mk();local done=false;M:Search(market,100,function()done=true end);M:PumpQueue();full=false
 emit('ITEM_SEARCH_RESULTS_UPDATED',M:ItemKey(market));assert(not done);M:PumpQueue();assert(calls[#calls][1]=='more-item')
 full=true;searchRows={};emit('ITEM_SEARCH_RESULTS_ADDED',M:ItemKey(market));jobs();assert(done)
end)
check('Mismatched suffix results ignored',function()
 resetQueue();mk();M:Search(market,100,function()error('wrong callback')end);M:PumpQueue()
 emit('ITEM_SEARCH_RESULTS_UPDATED',{itemID=5001,itemSuffix=-1});assert(M.queue.active)
 M:CancelRequests('end')
end)
check('Live regular auction revalidation, click-only buy',function()
 selectReady(false);assert(calls[#calls][1]=='search')
 M:ExecuteClicked();assert(calls[#calls][1]=='bid');assert(M.execution.state=='pending')
 assert(M:HasUnresolvedPurchase());emit('AUCTION_HOUSE_PURCHASE_COMPLETED',41);assert(M:HasUnresolvedPurchase())
 emit('AUCTION_HOUSE_PURCHASE_COMPLETED',42);assert(not M:HasUnresolvedPurchase());assert(M.execution.state=='complete')
 local lot=M.db.inventory[M:InventoryKey(5001)];assert(lot.quantity==1 and lot.cost==500)
 emit('AUCTION_HOUSE_PURCHASE_COMPLETED',42);assert(lot.quantity==1)
end)
check('Stale live results block purchase',function()
 selectReady(false);advance(11);local n=#calls;M:ExecuteClicked();assert(#calls==n);assert(M.execution.state=='stale')
end)
check('Commodity quote needs second click; event never purchases',function()
 selectReady(true,3);M:ExecuteClicked();assert(calls[#calls][1]=='quote')
 emit('COMMODITY_PRICE_UPDATED',500,1500);assert(M.execution.state=='quoted');assert(calls[#calls][1]=='quote')
 M:ConfirmClicked();assert(calls[#calls][1]=='confirm');assert(M.execution.state=='pending')
 emit('COMMODITY_PURCHASE_SUCCEEDED');assert(M.execution.state=='complete')
end)
check('Commodity price increase invalidates quote',function()
 selectReady(true,3);M:ExecuteClicked();emit('COMMODITY_PRICE_UPDATED',600,1800)
 assert(M.execution.state=='invalid');assert(calls[#calls][1]=='cancel-quote');assert(not M:HasUnresolvedPurchase())
end)
check('Late/duplicate quote cannot silently confirm',function()
 selectReady(true,3);M:ExecuteClicked();advance(4);emit('COMMODITY_PRICE_UPDATED',500,1500)
 M:ExecutionTick();assert(M.execution.state=='invalid');local n=#calls;emit('COMMODITY_PRICE_UPDATED',500,1500);assert(#calls==n)
end)
check('Unknown purchase reserves funds; late success resolves exactly once',function()
 selectReady(true,2);M:ExecuteClicked();emit('COMMODITY_PRICE_UPDATED',500,1000);M:ConfirmClicked()
 local p=M.execution.order;advance(16);M:ExecutionTick();assert(p.status=='unknown');assert(M:HasUnresolvedPurchase())
 emit('AUCTION_HOUSE_CLOSED');assert(M.db.pending[p.id]);emit('COMMODITY_PURCHASE_SUCCEEDED');assert(not M.db.pending[p.id]);assert(p.status=='confirmed')
 emit('AUCTION_HOUSE_SHOW')
end)
check('Owned listings excluded from execution',function()
 resetQueue();mk();local result;M:Search(market,100,function(r)result=r end);M:PumpQueue()
 searchRows={{auctionID=1,quantity=1,buyoutAmount=1,containsOwnerItem=true},{auctionID=2,quantity=1,buyoutAmount=3,isOwnerItem=true},{auctionID=3,quantity=1,buyoutAmount=500}}
 emit('ITEM_SEARCH_RESULTS_UPDATED',M:ItemKey(market));jobs();assert(#result.rows==1 and result.rows[1].auctionID==3)
end)
check('Commodity ownership reduces available quantity',function()
 resetQueue();mk();commodity=true;local result;M:Search(market,100,function(r)result=r end);M:PumpQueue()
 searchRows={{unitPrice=1,quantity=10,numOwnerItems=8,containsOwnerItem=true},{unitPrice=2,quantity=10,containsOwnerItem=true}}
 emit('COMMODITY_SEARCH_RESULTS_UPDATED',5001);jobs();assert(#result.rows==1 and result.rows[1].quantity==2)
end)
check('Moving-average accounting excludes unknown basis',function()
 M.db.inventory={};M.db.pending={};M.db.totals={}
 local lot={marketKey=5001,character=M.characterID,quantity=2,cost=1000,purchasedQty=2,purchasedCost=1000};M.db.inventory[M:InventoryKey(5001)]=lot
 local e=M:AddLedger('mail sale',{marketKey=5001,name='Ritual Gloves',quantity=3,gross=3000,fee=150,invoiceVerified=true,status='observed',depositRefund=1000})
 assert(M:BookSale(e));assert(not M:BookSale(e));assert(lot.quantity==0)
 local t=M:LedgerTotals();assert(t.realized==900);assert(t.uncostedRevenue==950);assert(t.revenue==2850);assert(t.fees==150)
end)
check('Invoices are observed, deduped and not auto-booked',function()
 function GetInboxNumItems() return 1 end
 function GetInboxHeaderInfo() return nil,nil,'Auction House','Auction successful: Ritual Gloves',960 end
 function GetInboxInvoiceInfo() return 'seller','Ritual Gloves','Buyer',0,1000,10,50,0,0,0,1 end
 M:RebuildIndexes();jobs();M.mailOpen=true;M:ObserveMail();jobs();local n=#M.db.ledger
 local e=M.db.ledger[n];assert(e.kind=='mail sale' and not e.booked and e.marketKey==5001)
 M:ObserveMail();jobs();assert(#M.db.ledger==n)
end)
check('90,000 rows process across frames; malformed row isolated',function()
 resetQueue();M.ahOpen=true;replicateRows=90000;M:StartSnapshotProcessing(90000,'fresh replicate request');local ticks=jobs()
 assert(ticks>100,'scan must still be spread across frames: '..ticks);assert(M.scanState.phase=='done');local s=M.db.latestScan
 assert(s.rawRows==90000 and s.auctionsProcessed==89999 and s.invalidRecords==1);assert(s.uniqueItems==1500)
 assert(M.db.market[5001],'absent market retained');assert(s.marketScanID and M.db.marketStats.storedMarkets>=1501)
 print('90k scan job ticks: '..ticks..'; synthetic-budget elapsed ms: '..s.processingMS)
end)
check('Oversized price distribution retains history and blocks trading',function()
 local old=M.db.market[5001];M:FinalizeMarketScan({[5001]={analysisIncomplete=true}},{skippedMarkets=0,modelErrors=0},function()end);jobs()
 assert(M.db.market[5001]==old and old.analysisIncomplete);assert(not M:MakeOpportunity(old));old.analysisIncomplete=nil
end)
check('UI builds and every terminal tab renders',function()
 M:InitializeUI()
 for _,v in ipairs({'market','browse','opportunities','shopping','selling','investments','banker','execution','my auctions','post review','ledger','settings','diagnostics'}) do M:SetView(v);jobs();M:RenderUI() end
 M:ShowReport();assert(M.reportEdit:GetText():find('VOIDMARK MARKET',1,true))
end)

check('Banker watch targets are fresh-only and remain economy-local',function()
  local m=mk();M.db.liveSeen={} -- earlier live searches would otherwise count as a fresh price
  local ok=M:SetWatch(m.marketKey,1000);assert(ok)
  local items=M:GetWatchRows();local seen
  for _,row in ipairs(items) do if row.marketKey==m.marketKey then seen=row end end
  assert(seen and seen.status=='TARGET')
  local last=m.lastSeen;m.lastSeen=1
  items=M:GetWatchRows()
  for _,row in ipairs(items) do if row.marketKey==m.marketKey then assert(row.status=='STALE') end end
  m.lastSeen=last
  assert(M:RemoveWatch(m.marketKey))
  assert(not M.db.watchlist[m.marketKey])
end)
check('Liquid reserve blocks spending without changing pending reservations',function()
  local m=mk();local e=M:Economics(m,500,1,'resale')
  local old=M.db.settings.minGoldReserve
  M.db.settings.minGoldReserve=GetMoney()
  local ok,why=M:CheckRisk(m,e)
  assert(not ok)
  assert(table.concat(why,' '):find('Liquid gold reserve',1,true))
  M.db.settings.minGoldReserve=old
end)
check('Portfolio never marks missing or stale pricing as earned profit',function()
  local m=mk();local key=M:InventoryKey(m.marketKey)
  local prior=M.db.inventory[key]
  M.db.inventory[key]={character=M.characterID,marketKey=m.marketKey,quantity=2,cost=1500}
  local rows,totals=M:GetPortfolioRows();local found
  for _,row in ipairs(rows) do if row.marketKey==m.marketKey then found=row end end
  assert(found and found.status=='ESTIMATE' and found.unrealized~=nil)
  m.lastSeen=1
  rows,totals=M:GetPortfolioRows()
  for _,row in ipairs(rows) do if row.marketKey==m.marketKey then assert(row.status=='UNPRICED' and row.unrealized==nil) end end
  M.db.inventory[key]=prior;M.exposureDirty=true
end)
check('Banker scan differences ignore blocked candidates',function()
  local previous=M.db.opportunities;local old=M.db.banker
  M.db.banker={}
  M.db.opportunities={{marketKey=1,name='One',score=50,floor=100,pass=true},
    {marketKey=2,name='Blocked',score=99,floor=100,pass=false}}
  M:RecordBankerScan({marketScanID=10})
  assert(#M.db.banker.new==1 and M.db.banker.new[1].key=='1')
  M:RecordBankerScan({marketScanID=11})
  assert(#M.db.banker.new==0)
  M.db.opportunities=previous;M.db.banker=old
end)
check('Protocol boundary rejects malformed or stale summaries',function()
 assert(not M.Sync:ValidateSummary({version=2,itemID=1,price=1,at=time(),economy='x'},time()))
 assert(M.Sync:ValidateSummary({version=1,itemID=1,price=1,at=time(),economy='x'},time()))
end)
check('Cached snapshot after cooldown cannot refresh model history',function()
 mk();local count=market.totalObservations;local seen=market.lastSeen;advance(2000)
 M:FinalizeMarketScan({[5001]={itemID=5001,marketKey=5001,quantity=1,listings=1,floorUnitPrice=1,ceilingUnitPrice=1,priceLevels={[1]=1}}},{source='cached snapshot',skippedMarkets=0,modelErrors=0},function()end);jobs()
 assert(market.totalObservations==count and market.lastSeen==seen)
end)
check('Bogus regular-auction quantities are capped to item stack size',function()
 resetQueue();mk();local result;M:Search(market,100,function(r)result=r end);M:PumpQueue()
 searchRows={{auctionID=77,quantity=100,buyoutAmount=500}}
 emit('ITEM_SEARCH_RESULTS_UPDATED',M:ItemKey(market));jobs();assert(result.rows[1].quantity==1 and result.rows[1].unit==500)
end)
check('Newer schemas remain untouched and cannot trade',function()
 local saved=VoidMarkMarketDB;VoidMarkMarketDB={schemaVersion=99,marker='keep'};M:InitializeDatabase();jobs()
 assert(VoidMarkMarketDB.schemaVersion==99 and VoidMarkMarketDB.marker=='keep');assert(M.persistenceBlocked)
 VoidMarkMarketDB=saved;M.persistenceBlocked=nil;M:InitializeDatabase();jobs()
end)
check('Unresolved orders survive reload and share ledger identity',function()
 resetQueue();local p={id=888,character=M.characterID,marketKey=5001,itemID=5001,name='Ritual Gloves',quantity=1,cost=500,status='pending'}
 M.db.pending[888]=p;M.db.ledger[#M.db.ledger+1]={id=888,status='pending',name='independent copy'}
 M:InitializeDatabase();jobs();assert(p.status=='unknown');assert(M.db.ledger[#M.db.ledger]==p)
 M:ReviewPending(p,false);assert(p.status=='failed' and not M.db.pending[888])
end)
check('AH close during processing cancels scan publication',function()
 resetQueue();M:StartSnapshotProcessing(50000,'fresh replicate request');M:RunJobs();emit('AUCTION_HOUSE_CLOSED')
 assert(not M.jobs.scan and not M.jobs.model and not M.jobs['scan-finish']);assert(M.scanState.phase=='aborted');jobs();emit('AUCTION_HOUSE_SHOW')
end)
check('Changed live prices must still pass economics',function()
 resetQueue();commodity=false;mk();M:RebuildIndexes();jobs();local o=M:MakeOpportunity(market);M:SelectOpportunity(o);M:RevalidateSelected(1);M:PumpQueue()
 searchRows={{auctionID=99,quantity=1,buyoutAmount=4600}}
 emit('ITEM_SEARCH_RESULTS_UPDATED',M:ItemKey(market));jobs();assert(M.execution.state=='invalid')
end)
check('Fresh-result completeness is mandatory',function()
 resetQueue();mk();local old=C_AuctionHouse.HasFullItemSearchResults;C_AuctionHouse.HasFullItemSearchResults=nil;local failed
 M:Search(market,100,function()error('unsafe')end,function(e)failed=e end);M:PumpQueue();emit('ITEM_SEARCH_RESULTS_UPDATED',M:ItemKey(market));assert(failed)
 C_AuctionHouse.HasFullItemSearchResults=old
end)
check('Aborted commodity quote enforces a stale-event guard',function()
 selectReady(true,1);M:ExecuteClicked();M:InvalidateQuote('discard');local untilTime=M.db.quoteGuardUntil;assert(untilTime>time())
 M:RevalidateSelected(1);M:PumpQueue();advance(0.4);M:PumpQueue();searchRows={{unitPrice=500,quantity=10}};emit('COMMODITY_SEARCH_RESULTS_UPDATED',5001);jobs()
 local n=#calls;M:ExecuteClicked();assert(#calls==n);assert(M.execution.state=='ready')
end)
check('Expired/cancelled mailbox subjects are observations, not sales',function()
 local oldInvoice=GetInboxInvoiceInfo;local oldHeader=GetInboxHeaderInfo
 GetInboxInvoiceInfo=function() return nil end
 GetInboxHeaderInfo=function() return nil,nil,'Auction House','Auction expired: Ritual Gloves',0 end
 M.mailOpen=true;M:ObserveMail();jobs();local e=M.db.ledger[#M.db.ledger];assert(e.kind=='mail expired' and not e.booked)
 local n=#M.db.ledger;M:ObserveMail();jobs();assert(#M.db.ledger==n)
 GetInboxInvoiceInfo=oldInvoice;GetInboxHeaderInfo=oldHeader
end)
check('Reviewed actual sales feed future fair value conservatively',function()
 mk();market.bookedSales={{at=time(),price=2000,quantity=1},{at=time(),price=2000,quantity=1},{at=time(),price=2000,quantity=1}}
 local before=market.fairValue;advance(1000)
 M:UpdateMarketFromGroup({itemID=5001,marketKey=5001,quantity=21,listings=21,floorUnitPrice=500,ceilingUnitPrice=5000,priceLevels={[500]=1,[4500]=10,[5000]=10}},99,time())
 assert(market.fairValue<before and market.recordedSaleSamples==3);assert(market.fairValue>3500)
end)
check('Winning bid is used instead of advertised buyout; payout checked',function()
 local oldInvoice=GetInboxInvoiceInfo;local oldHeader=GetInboxHeaderInfo
 GetInboxInvoiceInfo=function() return 'seller','Ritual Gloves','Bidder',1000,5000,10,50,0,0,0,1 end
 GetInboxHeaderInfo=function() return nil,nil,'Auction House','Auction successful: Ritual Gloves',960 end
 M.mailOpen=true;M:ObserveMail();jobs();local e=M.db.ledger[#M.db.ledger];assert(e.gross==1000 and e.invoiceVerified)
 GetInboxInvoiceInfo=function() return 'seller','Ritual Gloves','Other bidder',1000,5000,10,50,0,0,0,1 end
 GetInboxHeaderInfo=function() return nil,nil,'Auction House','Auction successful: Ritual Gloves',123 end
 M:ObserveMail();jobs();e=M.db.ledger[#M.db.ledger];assert(not e.invoiceVerified)
 GetInboxInvoiceInfo=oldInvoice;GetInboxHeaderInfo=oldHeader
end)
local function freshScan(rows)
 resetQueue();M.scanState.running=false;M.scanState.phase='idle';replicateRows=rows or 0
 M.db.lastFreshScanRequestAt=0;M:RequestMarketReplicateScan();M:PumpQueue()
 assert(M.queue.active and M.queue.active.kind=='replicate');return M.db.fullScanDiagnostic
end
check('Full scan survives old 25s limit and completes from replicate event',function()
 local d=freshScan(100);local old=M.db.latestScan
 advance(42);M:PumpQueue();assert(M.queue.active and #calls==1 and M.db.latestScan==old)
 emit('REPLICATE_ITEM_LIST_UPDATE');assert(not M.queue.active and M.scanState.phase=='processing');jobs()
 assert(d.phase=='done' and d.responseSeconds==42 and d.responseRows==100 and d.baselineRows==100)
 assert(d.parseStartedAt and d.parseFinishedAt and d.completedAt and M.db.latestScan.rawRows==100)
end)
check('Full scan 60s timeout retains request without retry; late event recovers',function()
 local d=freshScan();local before=M.queue.stats.timeouts
 advance(61);M:PumpQueue();assert(M.queue.active and M.scanState.running and d.phase=='waiting-late')
 assert(#calls==1 and M.queue.stats.timeouts==before+1);advance(10);M:PumpQueue();assert(M.queue.stats.timeouts==before+1)
 replicateRows=100;emit('REPLICATE_ITEM_LIST_UPDATE');jobs();assert(d.phase=='done' and d.responseSeconds==71)
end)
check('Empty response is diagnosed and never publishes empty market data',function()
 local d=freshScan();local old=M.db.latestScan;local lastSuccess=M.db.lastSuccessfulScanAt
 emit('REPLICATE_ITEM_LIST_UPDATE');assert(M.queue.active and d.lastReplicateRows==0 and not M.jobs.scan)
 advance(181);M:PumpQueue();assert(not M.queue.active and M.queue.lateReplicate and not M.scanState.running)
 assert(d.error:find('only empty results',1,true) and M.db.latestScan==old and M.db.lastSuccessfulScanAt==lastSuccess)
 replicateRows=100;emit('REPLICATE_ITEM_LIST_UPDATE');jobs();assert(d.phase=='done' and d.recoveredLate and not M.queue.lateReplicate)
end)
check('Invalid replicate counts wait for valid data and record count error',function()
 local d=freshScan();local saved=C_AuctionHouse.GetNumReplicateItems
 C_AuctionHouse.GetNumReplicateItems=function() error('not ready') end
 emit('REPLICATE_ITEM_LIST_UPDATE');assert(M.queue.active and d.lastCountError and not M.jobs.scan)
 C_AuctionHouse.GetNumReplicateItems=function() return -1 end
 emit('REPLICATE_ITEM_LIST_UPDATE');assert(M.queue.active and d.replicateEvents==2)
 C_AuctionHouse.GetNumReplicateItems=saved;replicateRows=100;emit('REPLICATE_ITEM_LIST_UPDATE');jobs();assert(d.phase=='done')
end)
check('Legacy list/page event is traced without satisfying replicate request',function()
 local d=freshScan(100);GetNumAuctionItems=function(kind) assert(kind=='list');return 50,1234 end
 advance(3);emit('AUCTION_ITEM_LIST_UPDATE');assert(M.queue.active and not M.jobs.scan)
 local e=d.events[1];assert(e.listRows==50 and e.listTotal==1234 and e.elapsed==3 and d.legacyEvents==1)
 advance(178);M:PumpQueue();assert(d.error:find('legacy list events only',1,true))
 GetNumAuctionItems=nil;M:CancelRequests('end')
end)
check('No-event timeout differs from empty response; duplicate events do not parse twice',function()
 local d=freshScan(100);advance(181);M:PumpQueue();assert(d.error:find('no replicate response',1,true))
 emit('REPLICATE_ITEM_LIST_UPDATE');local token=M.scanToken;emit('REPLICATE_ITEM_LIST_UPDATE');assert(M.scanToken==token)
 jobs();local seq=M.db.scanSequence;emit('REPLICATE_ITEM_LIST_UPDATE');assert(not M.jobs.scan and M.db.scanSequence==seq)
 assert(d.eventCount==3 and d.recoveredLate and #calls==1)
end)
check('Late replicate recovery preserves an unrelated active search request',function()
 local d=freshScan(100);advance(181);M:PumpQueue();advance(0.4)
 M:QueueRequest({id='other',kind='owned'});M:PumpQueue();local active=M.queue.active;assert(active.id=='other')
 emit('REPLICATE_ITEM_LIST_UPDATE');assert(M.queue.active==active and d.recoveredLate)
 jobs();emit('OWNED_AUCTIONS_UPDATED');assert(not M.queue.active and d.phase=='done')
end)
check('AH closure invalidates late recovery across reopen',function()
 local d=freshScan(100);advance(181);M:PumpQueue();emit('AUCTION_HOUSE_CLOSED')
 assert(not M.queue.lateReplicate and d.phase=='aborted' and M.scanState.phase=='aborted');emit('AUCTION_HOUSE_SHOW')
 emit('REPLICATE_ITEM_LIST_UPDATE');assert(not M.jobs.scan and d.phase=='aborted')
end)
check('AH close during full-scan parsing preserves diagnostic abort and cancels jobs',function()
 local d=freshScan(50000);emit('REPLICATE_ITEM_LIST_UPDATE');M:RunJobs();emit('AUCTION_HOUSE_CLOSED')
 assert(d.phase=='aborted' and not M.jobs.scan and not M.jobs.model and not d.completedAt)
 jobs();emit('AUCTION_HOUSE_SHOW')
end)
check('Closing the AH while prices are being saved still saves every price with the new time',function()
 local d=freshScan(3000);advance(20);emit('REPLICATE_ITEM_LIST_UPDATE')
 local guard=0;while M.scanState.phase~='model' or not M.jobs.model do M:RunJobs();guard=guard+1;assert(guard<5000,'never reached modeling') end
 M:RunJobs() -- part of the items saved
 local scanAt=time()
 emit('AUCTION_HOUSE_CLOSED');M.ahOpen=false
 assert(M.jobs.model or M.jobs['scan-finish'],'saving continues after close')
 jobs()
 assert(d.phase=='done' and M.scanState.phase=='done' and not M.scanState.running)
 local old=0;for k,m in pairs(M.db.market) do if type(m)=='table' and m.itemID and m.itemID<=1500 and (m.lastSeen or 0)<scanAt-5 then old=old+1 end end
 assert(old==0,old..' items kept an old time')
 emit('AUCTION_HOUSE_SHOW');M.ahOpen=true
end)
check('Cached analysis invalidates late full-scan recovery',function()
 local d=freshScan(100);advance(181);M:PumpQueue();M:AnalyzeCachedSnapshot();assert(not M.queue.lateReplicate)
 local token=M.scanToken;emit('REPLICATE_ITEM_LIST_UPDATE');assert(M.scanToken==token);jobs()
 assert(M.db.latestScan.source=='cached snapshot' and not d.recoveredLate)
end)
check('Full-scan send failure is visible without retry',function()
 resetQueue();M.scanState.running=false;M.db.lastFreshScanRequestAt=0
 local saved=C_AuctionHouse.ReplicateItems;C_AuctionHouse.ReplicateItems=function() error('server unavailable') end
 M:RequestMarketReplicateScan();M:PumpQueue();local d=M.db.fullScanDiagnostic
 assert(not M.queue.active and not M.scanState.running and d.phase=='error' and d.error:find('server unavailable',1,true))
 C_AuctionHouse.ReplicateItems=saved
end)
check('Full-scan event history is bounded, reports are persisted, unsolicited cache not consumed',function()
 local d=freshScan();for i=1,30 do emit('AUCTION_ITEM_LIST_UPDATE') end
 assert(#d.events==1 and d.events[1].repeats==30 and d.eventCount==30);M:CancelRequests('end')
 M.scanState.fullScanDiagnostic=nil;replicateRows=100;emit('REPLICATE_ITEM_LIST_UPDATE');assert(not M.jobs.scan)
 M:InitializeDatabase();jobs();assert(M.db.fullScanDiagnostic==d)
 local report=M:BuildTextReport();assert(report:find('FULL SCAN DIAGNOSTICS',1,true) and report:find('legacy list',1,true))
 M:SetView('market');M:RenderUI();assert(not M.content:GetText():find('FULL SCAN DIAGNOSTICS',1,true))
 M:SetView('diagnostics');M:RenderUI();assert(M.content:GetText():find('FULL SCAN DIAGNOSTICS',1,true))
end)
check('Full scan response deadline starts at send, not queue entry',function()
 resetQueue();M.scanState.running=false;M.db.lastFreshScanRequestAt=0;ready=false;replicateRows=100
 M:RequestMarketReplicateScan();advance(100);M:PumpQueue();assert(not M.queue.active and #calls==0)
 ready=true;M:PumpQueue();advance(42);M:PumpQueue();assert(M.queue.active and #calls==1)
 emit('REPLICATE_ITEM_LIST_UPDATE');jobs();assert(M.db.fullScanDiagnostic.responseSeconds==42)
end)
check('New queued full scan invalidates earlier late-response correlation',function()
 local d=freshScan(100);advance(901);M:PumpQueue();assert(M.queue.lateReplicate)
 ready=false;M:RequestMarketReplicateScan();local new=M.db.fullScanDiagnostic
 assert(not M.queue.lateReplicate and new~=d);emit('REPLICATE_ITEM_LIST_UPDATE');assert(not M.jobs.scan and new.eventCount==0)
 ready=true;advance(0.4);M:PumpQueue();emit('REPLICATE_ITEM_LIST_UPDATE');jobs();assert(new.phase=='done' and not d.recoveredLate)
end)
check('Delayed links recover once, preserve suffix identity and count incomplete rows once',function()
 local info=C_AuctionHouse.GetReplicateItemInfo;local link=C_AuctionHouse.GetReplicateItemLink
 local readyAt=GetTime()+2
 C_AuctionHouse.GetReplicateItemInfo=function(i)
   local v=table.pack(info(i));v[17]=90001+i;v[18]=false;return unpack(v,1,v.n)
 end
 C_AuctionHouse.GetReplicateItemLink=function(i)
   if i==0 and GetTime()>=readyAt then return '|Hitem:90001:0:0:0:0:0:-18:0|h[Gear]|h' end
 end
 local d=freshScan(2);emit('REPLICATE_ITEM_LIST_UPDATE');jobs(0.25)
 local scan=M.db.latestScan;assert(scan.deferredRows==2 and scan.recoveredRows==1 and scan.unresolvedRows==1)
 assert(scan.auctionsProcessed==1 and scan.invalidRecords==1 and scan.incompleteRecords==2 and scan.totalQuantity==1)
 assert(scan.variantRows==1 and M.db.market[M:Key(90001,-18)].latest.quantity==1)
 assert(scan.rejectedReasons.missingLink==1 and d.recoveredRows==1 and scan.retryPasses>1)
 C_AuctionHouse.GetReplicateItemInfo=info;C_AuctionHouse.GetReplicateItemLink=link
end)
check('Unresolved data retries are bounded; bid-only and unavailable rows have separate reasons',function()
 local info=C_AuctionHouse.GetReplicateItemInfo;local link=C_AuctionHouse.GetReplicateItemLink
 C_AuctionHouse.GetReplicateItemInfo=function(i)
   local v=table.pack(info(i))
   if i==1 then v[10]=0 elseif i==2 then v[16]=1 elseif i==3 then v[3]=nil end
   return unpack(v,1,v.n)
 end
 C_AuctionHouse.GetReplicateItemLink=function(i) if i~=0 then return link(i) end end
 local d=freshScan(4);emit('REPLICATE_ITEM_LIST_UPDATE');jobs(0.25)
 local scan=M.db.latestScan;assert(scan.auctionsProcessed==0 and scan.invalidRecords==4 and scan.incompleteRecords==2)
 assert(scan.deferredRows==2 and scan.unresolvedRows==2 and scan.retryPasses<=40 and scan.hydrationSeconds<=11)
 local reasons=scan.rejectedReasons
 assert(reasons.noBuyout==1 and reasons.unavailableSale==1 and reasons.missingLink==1 and reasons.missingFields==1)
 assert(M:BuildFullScanReport():find('Rejected noBuyout: 1',1,true) and d.phase=='done')
 C_AuctionHouse.GetReplicateItemInfo=info;C_AuctionHouse.GetReplicateItemLink=link
end)
check('3,500 update events are coalesced without log spam or parse restart',function()
 local d=freshScan(100);emit('REPLICATE_ITEM_LIST_UPDATE');local token=M.scanToken;local logCount=#M.runtimeLog
 for i=1,3500 do emit('REPLICATE_ITEM_LIST_UPDATE') end
 assert(d.eventCount==3501 and #d.events==2 and d.events[2].repeats==3500)
 assert(d.suppressedEventLogs==3500 and d.events[2].elapsed~=nil and M.scanToken==token and #M.runtimeLog==logCount)
 jobs();assert(d.phase=='done' and M.db.latestScan.auctionsProcessed==99)
 assert(not M:BuildFullScanReport():find('+nils',1,true))
end)
check('AH close during deferred-row retry cancels work and preserves last published scan',function()
 local link=C_AuctionHouse.GetReplicateItemLink;C_AuctionHouse.GetReplicateItemLink=function() end
 local old=M.db.latestScan;local d=freshScan(1);emit('REPLICATE_ITEM_LIST_UPDATE')
 for i=1,5 do if M.scanState.phase=='hydrating' then break end;M:RunJobs() end
 assert(M.scanState.phase=='hydrating');emit('AUCTION_HOUSE_CLOSED');jobs()
 assert(d.phase=='aborted' and not M.jobs.scan and M.db.latestScan==old and not d.completedAt)
 C_AuctionHouse.GetReplicateItemLink=link;emit('AUCTION_HOUSE_SHOW')
end)
check('Cached deferred-row recovery does not create fresh history or resend full scan',function()
 local info=C_AuctionHouse.GetReplicateItemInfo;local link=C_AuctionHouse.GetReplicateItemLink
 resetQueue();M.scanState.running=false;mk();local observed=market.totalObservations;local seen=market.lastSeen
 local readyAt=GetTime()+1;replicateRows=1
 C_AuctionHouse.GetReplicateItemInfo=function(i) local v=table.pack(info(i));v[17]=5001;return unpack(v,1,v.n) end
 C_AuctionHouse.GetReplicateItemLink=function(i) if GetTime()>=readyAt then return '|Hitem:5001:0:0:0:0:0:0:0|h[Gear]|h' end end
 local requestAt=M.db.lastFreshScanRequestAt;M:AnalyzeCachedSnapshot();jobs(0.25)
 assert(M.db.latestScan.source=='cached snapshot' and M.db.latestScan.recoveredRows==1)
 assert(market.totalObservations==observed and market.lastSeen==seen and #calls==0 and M.db.lastFreshScanRequestAt==requestAt)
 C_AuctionHouse.GetReplicateItemInfo=info;C_AuctionHouse.GetReplicateItemLink=link
end)
check('Changing row count aborts parsing; varying event bursts retain bounded diagnostics',function()
 local d=freshScan(1);emit('REPLICATE_ITEM_LIST_UPDATE')
 for i=1,60 do replicateRows=i;emit('REPLICATE_ITEM_LIST_UPDATE') end
 assert(#d.events==24 and d.eventCount==61 and d.lastReplicateRows==60 and d.responseRows==1)
 assert(d.suppressedEventLogs==60 and not M.jobs.scan and M.scanState.phase=='error' and d.error:find('row count changed',1,true))
end)
check('Synchronous row-count change stops parsing without overwriting failure or publishing',function()
 local info=C_AuctionHouse.GetReplicateItemInfo;local old=M.db.latestScan
 C_AuctionHouse.GetReplicateItemInfo=function(i) replicateRows=2;emit('REPLICATE_ITEM_LIST_UPDATE');return info(i) end
 local d=freshScan(1);emit('REPLICATE_ITEM_LIST_UPDATE');jobs()
 assert(M.scanState.phase=='error' and M.scanState.status:find('row count changed',1,true))
 assert(d.phase=='error' and not M.jobs.scan and M.db.latestScan==old)
 C_AuctionHouse.GetReplicateItemInfo=info
end)
assert(loadfile(addon..'Tests/hardening.lua'))(M,check,mk,jobs)
check('Independent 7 and 30 day median windows never manufacture sale evidence',function()
  local m=mk()
  local weekly=M:MarketWindow(m,7)
  assert(weekly and weekly.samples>=3 and weekly.median>0)
  local past=m.history[1].at;m.history[1].at=time()-40*86400
  local week=M:MarketWindow(m,7)
  assert(week.samples==weekly.samples-1)
  m.history[1].at=past
  local rows=M:GetSniperRows('ritual','confidence')
  assert(type(rows)=='table')
end)
check('Purchase review queue is advisory, persistent and cannot unlock stale execution',function()
  local m=mk()
  local op=M:MakeOpportunity(m);assert(op)
  local saved=M.db.reviewQueue;M.db.reviewQueue={}
  assert(M:QueuePurchaseReview(op))
  local rows=M:GetPurchaseReviewRows();assert(#rows==1 and rows[1].status=='REVALIDATE')
  local stamp=m.lastSeen;m.lastSeen=1
  rows=M:GetPurchaseReviewRows()
  assert(#rows==1 and rows[1].status=='RECHECK' and rows[1].opportunity==nil)
  m.lastSeen=stamp
  assert(M:RemovePurchaseReview(m.marketKey))
  assert(#M:GetPurchaseReviewRows()==0)
  M.db.reviewQueue=saved
end)
check('Manual cross-account transfer keeps history, orders and prices isolated',function()
  local m=mk();M:RebuildIndexes();jobs()
  local before=#m.history;local baseline=m.fairValue
  local original=M.db.sharedPrices;M.db.sharedPrices={}
  local txt=M:ExportMarketTransfer();assert(type(txt)=='string' and txt:find('VMMX2',1,true))
  local good,msg=M:ImportMarketTransfer(txt);assert(good,msg)
  assert(#m.history==before and m.fairValue==baseline)
  assert(next(M.db.sharedPrices)~=nil)
  local unchanged=M.db.sharedPrices
  assert(not M:ImportMarketTransfer(txt:gsub('TestRealm','OtherRealm')))
  assert(M.db.sharedPrices==unchanged)
  assert(not M:ImportMarketTransfer(txt:gsub('Horde','Alliance')))
  assert(not M:ImportMarketTransfer('VMMX1\tTestRealm\tHorde\t999999999999\t0'))
  M.db.sharedPrices=original
end)

check('Sell strategy and minimums are validated and persistent',function()
 local m=mk();local prev=M.db.settings.sellStrategy;local old=M.db.sellFloors
 M.db.sellFloors={}
 assert(not M:SetSellStrategy('unsafe'))
 assert(M:SetSellStrategy('median'))
 assert(M.db.settings.sellStrategy=='median')
 assert(M:SetSellFloor(m.marketKey,5500))
 assert(M.db.sellFloors[m.marketKey]==5500)
 assert(not M:SetSellFloor(m.marketKey,-1))
 assert(M:SetSellFloor(m.marketKey,nil) and not M.db.sellFloors[m.marketKey])
 M.db.sellFloors=old;M.db.settings.sellStrategy=prev
end)
check('Sell plan never undercuts fully known basis including modeled fees',function()
 local m=mk();local key=M:InventoryKey(m.marketKey)
 local previous=M.db.inventory[key];local old=M.db.settings.sellStrategy
 M.db.inventory[key]={character=M.characterID,marketKey=m.marketKey,quantity=10,cost=50000}
 M.db.settings.sellStrategy='quick'
 local p=M:BuildSellPlan(m.marketKey,4)
 assert(p.basisKnown and p.price>=p.minimumBreakEven and p.profit>=0)
 assert(p.estimatedCut and p.depositAllowance and p.depositEstimated)
 M.db.inventory[key]=previous;M.db.settings.sellStrategy=old
end)
check('Partially priced acquired stacks do not manufacture profit',function()
 local m=mk();local key=M:InventoryKey(m.marketKey);local old=M.db.inventory[key]
 M.db.inventory[key]={character=M.characterID,marketKey=m.marketKey,quantity=2,cost=5000}
 local p=M:BuildSellPlan(m.marketKey,7)
 assert(p.price and not p.basisKnown and p.profit==nil)
 assert(p.status=='REVIEW' or p.status=='HOLD')
 M.db.inventory[key]=old
end)
check('Stale or unavailable sell prices remain unquoted',function()
 local m=mk();local at=m.lastSeen;m.lastSeen=1
 local p=M:BuildSellPlan(m.marketKey,1)
 assert(p.status=='STALE' and p.price==nil)
 m.lastSeen=at
 local missing=M:BuildSellPlan(99999999,2)
 assert(missing.status=='NO DATA' and missing.price==nil)
end)
check('Sell inventory includes unpriced and priced items without unintended posting',function()
 local old=C_Container;local m=mk();local callsBefore=#calls
 C_Container={
   GetContainerNumSlots=function(bag) return bag==0 and 2 or 0 end,
   GetContainerItemInfo=function(bag,slot)
     if bag~=0 then return nil end
     return slot==1 and {itemID=5001,hyperlink='|Hitem:5001:0:0:0:0:0:0:0|h[Gloves]|h',stackCount=1}
       or {itemID=9999,hyperlink='|Hitem:9999:0:0:0:0:0:0:0|h[Unknown]|h',stackCount=2}
   end
 }
 M:RefreshInventory();jobs()
 assert(#M.sellingRows==2)
 local noPrice=0
 for _,r in ipairs(M.sellingRows) do if r.itemID==9999 then assert(r.status=='NO DATA' and r.price==nil);noPrice=noPrice+1 end end
 assert(noPrice==1 and #calls==callsBefore)
 C_Container=old
end)

check('Owned auction repricing rejects isolated low-price bait',function()
  local m=mk()
  local r={marketKey=m.marketKey,quantity=1,unit=5000,deposit=100,auctionID=29}
  local out=M:AssessOwnedRepost(r,200,100)
  assert(out.action=='HOLD' and out.reason:find('bait',1,true))
end)
check('Owned repost cannot be recommended without known cancellation costs',function()
  local m=mk()
  local r={marketKey=m.marketKey,quantity=3,unit=7000,deposit=nil,auctionID=29}
  local out=M:AssessOwnedRepost(r,4500,nil)
  assert(out.action=='HOLD' and out.reason:find('unknown',1,true))
end)
check('Owned repost remains a review signal only, never invokes cancel or post',function()
  local m=mk();local count=#calls
  local r={marketKey=m.marketKey,quantity=2,unit=7000,deposit=40,auctionID=29}
  local o=M:AssessOwnedRepost(r,4500,80)
  assert(o.action=='REVIEW' and o.proposedUnit==4499 and o.revenueDecrease>0)
  assert(#calls==count)
  local good=M:AssessOwnedRepost(r,7300,80)
  assert(good.action=='HOLD')
end)

check('Post queue persists as intent without storing stale bag slots or posting',function()
  local m=mk();local previous=M.db.postQueue;local count=#calls
  M.db.postQueue={}
  local plan=M:BuildSellPlan(m.marketKey,3);plan.itemID=m.itemID;plan.name=m.name
  plan.bag=3;plan.slot=6
  assert(M:QueuePostingReview(plan))
  local entry=M.db.postQueue[M.characterID..'/'..tostring(m.marketKey)]
  assert(entry and entry.marketKey==m.marketKey and entry.bag==nil and entry.slot==nil)
  assert(entry.quantity==3 and #calls==count)
  M.db.postQueue=previous
end)
check('Posting queue refuses other characters or missing bag stock',function()
  local m=mk();local previous=M.db.postQueue;local oldRows=M.sellingRows
  M.db.postQueue={[M.characterID..'/'..tostring(m.marketKey)]={
    character=M.characterID,marketKey=m.marketKey,itemID=m.itemID,name=m.name,quantity=2,queuedAt=time()},
    ['Alt|Elsewhere/2']={character='Alt|Elsewhere',marketKey=2,itemID=2,name='Alt'}}
  M.sellingRows={}
  local list=M:GetPostingReviewRows()
  assert(#list==1 and list[1].status=='CHECK BAGS' and list[1].bag==nil)
  M.sellingRows={{marketKey=m.marketKey,name=m.name,quantity=4,price=4444,fair=5000,
    status='REVIEW',bag=0,slot=2}}
  list=M:GetPostingReviewRows()
  assert(#list==1 and list[1].status=='REVIEW' and list[1].slot==2)
  assert(M:RemovePostingReview(m.marketKey))
  assert(#M:GetPostingReviewRows()==0)
  M.sellingRows=oldRows;M.db.postQueue=previous
end)

check('Financial periods use booking time, isolate uncosted revenue and reject double booking',function()
  local m=mk();local days=M.db.financialDays;local lots=M.db.inventory
  M.db.financialDays={};M.db.inventory={}
  M.db.inventory[M:InventoryKey(m.marketKey)]={marketKey=m.marketKey,character=M.characterID,quantity=2,cost=1000}
  local sale={kind='mail sale',character=M.characterID,marketKey=m.marketKey,invoiceVerified=true,quantity=4,gross=4000,fee=200,at=time()-999999}
  assert(M:BookSale(sale));assert(not M:BookSale(sale))
  local p=M:GetFinancialPeriods()[1]
  assert(p.realized==900 and p.uncosted==1900 and p.revenue==3800 and p.sales==1 and p.basis==1000)
  advance(86400);local periods=M:GetFinancialPeriods()
  assert(periods[1].sales==0 and periods[2].sales==1)
  advance(30*86400);assert(M:GetFinancialPeriods()[3].sales==0)
  M.db.financialDays=days;M.db.inventory=lots
end)
check('Wealth snapshots are bounded, character isolated and never book balance changes',function()
  local old=M.db.wealthHistory;M.db.wealthHistory={};local realized=M:LedgerTotals().realized
  M.lastWealthAt=nil;M:RecordWealthSample();M:RecordWealthSample()
  assert(#M.db.wealthHistory[M.characterID]==1)
  advance(61);M:RecordWealthSample();assert(#M.db.wealthHistory[M.characterID]<=2)
  for i=1,725 do advance(3600);M:RecordWealthSample() end
  assert(#M.db.wealthHistory[M.characterID]==720)
  assert(M:LedgerTotals().realized==realized)
  M.persistenceBlocked=true;advance(3600);local at=M.db.wealthHistory[M.characterID][720].at
  M:RecordWealthSample();assert(M.db.wealthHistory[M.characterID][720].at==at)
  M.persistenceBlocked=false;M.db.wealthHistory=old
end)
check('Price history excludes malformed points and shares; chart frames are reused',function()
  local m=mk();local history=m.history
  m.history={{at=time()-10,median=100},{at=time()-5,median=200},{at=time()+9999,median=999},{at=time(),median=0/0}}
  local points=M:GetPriceHistory(m.marketKey);assert(#points==2 and points[1].value==100)
  assert(#M:GetPriceHistory('shared-only')==0)
  M:ShowHistoryWindow({marketKey=m.marketKey,name=m.name});local count=#frames
  M:ShowHistoryWindow({marketKey=m.marketKey,name=m.name});assert(#frames==count)
  M:ShowHistoryWindow(nil,true);assert(#frames==count)
  m.history=history
end)
check('Live compare requires complete correlated results and cannot authorize a purchase',function()
  resetQueue();local m=mk();local before=M.execution
  assert(M:InspectLiveMarket({marketKey=m.marketKey}));M:PumpQueue()
  searchRows={{auctionID=987,buyoutAmount=500,quantity=1,itemKey=M:ItemKey(m)}}
  emit('ITEM_SEARCH_RESULTS_UPDATED',M:ItemKey(m));jobs()
  assert(M.liveBrowse.status=='Complete' and #M.liveBrowse.rows==1)
  assert(M.execution==before and M.execution.state=='idle')
  for _,c in ipairs(calls) do assert(c[1]~='bid' and c[1]~='quote' and c[1]~='confirm') end
  advance(11);assert(M:LiveMarketText(m.marketKey):find('EXPIRED',1,true))
  emit('AUCTION_HOUSE_CLOSED');assert(M.liveBrowse==nil)
end)
check('Live compare fails closed for incomplete results and closed AH',function()
  resetQueue();local m=mk();assert(M:InspectLiveMarket({marketKey=m.marketKey}));M:PumpQueue()
  full=false;emit('ITEM_SEARCH_RESULTS_UPDATED',M:ItemKey(m));jobs()
  assert(M.liveBrowse.received==nil and M.execution.state=='idle')
  emit('AUCTION_HOUSE_CLOSED');assert(not M:InspectLiveMarket({marketKey=m.marketKey}))
  resetQueue()
end)
check('Sniper presets retain capital safeguards and invalidate prepared quotes',function()
  resetQueue();local old=M.db.settings.maxTransaction
  M.execution.state='ready';assert(M:ApplySniperPreset('conservative'))
  assert(M.execution.state=='invalid' and M.db.settings.minConfidence==60)
  assert(M.db.settings.maxTransaction==old and M.db.settings.safeMode==nil)
  assert(not M:ApplySniperPreset('invalid'))
  assert(M:ApplySniperPreset('balanced'));resetQueue()
end)
check('Browse searches item IDs, sorts unit prices and clears cross-view selections',function()
  local m=mk();M:RebuildIndexes();jobs();M:BuildBrowseRows('5001');jobs()
  assert(#M.browseRows>=1 and M.browseRows[1].itemID==5001)
  M.browseRows={{name='B',marketKey=2,floor=500,fair=800},{name='A',marketKey=1,floor=900,fair=1000}}
  M.db.settings.sort='ask';M:SortBrowseRows();assert(M.browseRows[1].floor==500)
  M.db.settings.sort='name';M:SortBrowseRows();assert(M.browseRows[1].name=='A')
  M.view='browse';M.selectedRow=M.browseRows[1];M:SetView('ledger');assert(M.selectedRow==nil)
  M.db.settings.sort='score'
end)
check('Window layout persists valid geometry and rejects malformed saved anchors',function()
  local old=M.db.settings.window
  M.window:SetPoint('TOPLEFT',UIParent,'TOPLEFT',42,-80);M.window:SetScale(0.8);M:SaveWindowLayout()
  assert(M.db.settings.window.x==42 and M.db.settings.window.scale==0.8)
  M:RestoreWindowLayout();assert(M.window:GetScale()==0.8)
  M.db.settings.window={point='INVALID',relative='CENTER',x=0/0,y=0,scale=1/0}
  M:RestoreWindowLayout();assert(M.window:GetScale()==0.8)
  M.db.settings.window=old
end)
check('Stack plans honor item limits and never post or split inventory',function()
  local m=mk();local count=#calls
  assert(not M:SetPreferredStack(m.marketKey,1.5));assert(M:SetPreferredStack(m.marketKey,20))
  assert(M:StackPlanText({marketKey=m.marketKey,quantity=12}):find('12 x 1',1,true))
  assert(#calls==count);assert(M:SetPreferredStack(m.marketKey,nil))
end)
check('Watch movement compares fresh independent scans and respects target crossings',function()
  local m=mk();local watches=M.db.watchlist;local banker=M.db.banker
  M.db.watchlist={[m.marketKey]={target=450}};M.db.banker={};m.latest.floor=500
  M:RecordBankerScan({marketScanID=9001});assert(#M.db.banker.movements==0)
  m.latest.floor=400;M:RecordBankerScan({marketScanID=9002})
  assert(#M.db.banker.movements==1 and M.db.banker.movements[1].target)
  m.latest.floor=200;M:RecordBankerScan({marketScanID=9002});assert(#M.db.banker.movements==0)
  M.db.watchlist=watches;M.db.banker=banker
end)
check('All expanded screens render after interactions without creating new row frames',function()
  for _,view in ipairs({'market','banker','browse','selling','investments','settings','opportunities','ledger'}) do
    M:SetView(view);jobs();M:RenderUI()
  end
  local count=#frames;M:RenderUI();assert(#frames==count)
end)

check('Stress-test Rough Arrow price cannot become a sell quote in any strategy',function()
  local id=2512;local old=M.db.market[id];local oldStrategy=M.db.settings.sellStrategy
  local m={marketKey=id,itemID=id,name='Rough Arrow',lastSeen=time(),observations=1,
    confidenceScore=30,confidence='New',volatility=0,fairValue=99999990100,
    latest={floor=99999990100,meaningfulFloor=99999990100,quantity=224},history={}}
  M.db.market[id]=m;local key=M:InventoryKey(id);local lot=M.db.inventory[key]
  M.db.inventory[key]={marketKey=id,character=M.characterID,quantity=200,cost=100}
  for _,strategy in ipairs(M:GetSellStrategies()) do
    M.db.settings.sellStrategy=strategy
    local plan=M:BuildSellPlan(id,200)
    assert(plan.status=='UNPROVEN' and plan.price==nil and plan.estimatedNet==nil and plan.profit==nil and plan.fair==nil)
  end
  local rows=M:GetPortfolioRows()
  for _,row in ipairs(rows) do if row.marketKey==id then assert(row.status=='UNPRICED' and row.estimatedNet==nil and row.unrealized==nil) end end
  assert(m.fairValue==99999990100 and M.db.inventory[key].cost==100)
  M.db.market[id]=old;M.db.inventory[key]=lot;M.db.settings.sellStrategy=oldStrategy
end)
check('Resale evidence gates require history, confidence and acceptable volatility',function()
  local m=mk();assert(M:CanEstimateResale(m))
  local obs,conf,vol=m.observations,m.confidenceScore,m.volatility
  m.observations=2;assert(not M:CanEstimateResale(m))
  m.observations=obs;m.confidenceScore=30;assert(not M:CanEstimateResale(m))
  m.confidenceScore=conf;m.volatility=3;assert(not M:CanEstimateResale(m))
  local plan=M:BuildSellPlan(m.marketKey,1);assert(plan.price==nil)
  m.volatility=vol;assert(M:CanEstimateResale(m))
  m.cacheUntrusted=true;assert(not M:CanEstimateResale(m));m.cacheUntrusted=nil
end)
check('Deposit allowance cannot produce a recommended nonpositive-return sale',function()
  local m=mk();local deposit=M.db.settings.depositReserve
  local lots=M.db.inventory;M.db.inventory={};M.db.settings.depositReserve=10000000
  local p=M:BuildSellPlan(m.marketKey,2)
  assert(p.status=='NO RETURN' and not p.price and not p.estimatedNet and not p.profit)
  M.db.settings.depositReserve=deposit;M.db.inventory=lots
end)
check('Icon lookup supports modern, legacy metadata and bag-provided icons',function()
  local old=C_Item;local oldIcon=GetItemIcon
  C_Item={GetItemIconByID=function()return 12345 end};GetItemIcon=nil
  assert(M:RowItemIcon({},2512)==12345)
  assert(M:RowItemIcon({icon=777},2512)==777)
  C_Item=nil;assert(M:RowItemIcon({},2512)==999)
  C_Item={GetItemIconByID=function()error('not ready')end}
  assert(M:RowItemIcon({},2512)==999)
  C_Item=old;GetItemIcon=oldIcon
end)
check('Clipboard import accepts CRLF and trailing newline but rejects internal blank records',function()
  local m=mk();M:RebuildIndexes();jobs()
  local raw=assert(M:ExportMarketTransfer())
  local history=#m.history;local ledger=#M.db.ledger
  assert(M:ImportMarketTransfer(raw:gsub('\n','\r\n')..'\r\n'))
  assert(not M:ImportMarketTransfer(raw:gsub('\n','\n\n',1)))
  assert(#m.history==history and #M.db.ledger==ledger)
end)
check('Unproven models are explicitly labeled in Browse and hide sniper projections',function()
  local m=mk();m.observations=1;m.confidenceScore=30
  M:RebuildIndexes();jobs();M:BuildBrowseRows('5001');jobs()
  local found=false
  for _,r in ipairs(M.browseRows) do if r.marketKey==m.marketKey then assert(r.status=='UNPROVEN' and not r.modelReady);found=true end end
  assert(found)
  local old=M.db.opportunities;local filter=M.db.settings.filter
  M.db.opportunities={{marketKey=m.marketKey,itemID=m.itemID,name=m.name,kind='resale',pass=false,
    floor=40,fairValue=99999999999,economics={net=99999999999,roi=999999},score=99,confidence='New',risk='Moderate'}}
  M.db.settings.filter='';M:SetView('opportunities');M:RenderUI()
  assert(M.rows[1].cols[3]:GetText()=='Unproven' and M.rows[1].cols[4]:GetText()=='--' and M.rows[1].cols[5]:GetText()=='--')
  M.db.opportunities=old;M.db.settings.filter=filter
end)

assert(loadfile(addon..'Tests/crafting.lua'))()(M,check,jobs,emit)
assert(loadfile(addon..'Tests/live.lua'))()(M,check,jobs,advance,emit)
assert(loadfile(addon..'Tests/sync_auto.lua'))()(M,check,jobs,advance)
assert(loadfile(addon..'Tests/usability_sync.lua'))()(M,check,jobs,advance)
assert(loadfile(addon..'Tests/release_170.lua'))()(M,check,jobs,advance)
assert(loadfile(addon..'Tests/release_180.lua'))()(M,check,jobs,advance,emit)
assert(loadfile(addon..'Tests/release_190.lua'))()(M,check,jobs,advance,emit)
assert(loadfile(addon..'Tests/release_196.lua'))()(M,check,jobs,advance,emit)
assert(loadfile(addon..'Tests/release_1912.lua'))()(M,check,jobs,advance,emit,freshScan)
assert(loadfile(addon..'Tests/bench_scan.lua'))()(M,check,jobs,advance,emit,freshScan)
assert(loadfile(addon..'Tests/release_1913.lua'))()(M,check,jobs,advance,emit,freshScan)
assert(loadfile(addon..'Tests/release_197.lua'))()(M,check,jobs,advance,emit)
assert(loadfile(addon..'Tests/release_1100.lua'))()(M,check,jobs,advance,emit)
assert(loadfile(addon..'Tests/release_1110.lua'))()(M,check,jobs,advance,emit)
assert(loadfile(addon..'Tests/release_1114.lua'))()(M,check,jobs,advance,emit)
assert(loadfile(addon..'Tests/release_1122.lua'))()(M,check,jobs,advance,emit)
assert(loadfile(addon..'Tests/release_1130.lua'))()(M,check,jobs,advance,emit)
assert(loadfile(addon..'Tests/release_1131.lua'))()(M,check,jobs,advance,emit)
assert(loadfile(addon..'Tests/release_1132.lua'))()(M,check,jobs,advance,emit)
assert(loadfile(addon..'Tests/release_1140.lua'))()(M,check,jobs,advance,emit)
assert(loadfile(addon..'Tests/release_1210.lua'))()(M,check,jobs,advance,emit)
assert(loadfile(addon..'Tests/release_1230.lua'))()(M,check,jobs,advance,emit)
assert(loadfile(addon..'Tests/release_1240.lua'))()(M,check,jobs,advance,emit)
assert(loadfile(addon..'Tests/release_1241.lua'))()(M,check,jobs,advance,emit)
assert(loadfile(addon..'Tests/release_1233.lua'))()(M,check,jobs,advance,emit)
assert(loadfile(addon..'Tests/release_1245.lua'))()(M,check,jobs,advance,emit)
assert(loadfile(addon..'Tests/release_1252.lua'))()(M,check,jobs,advance,emit)
assert(loadfile(addon..'Tests/release_1253.lua'))()(M,check,jobs,advance,emit)
assert(loadfile(addon..'Tests/release_1240_descan.lua'))()(M,check,jobs,advance,emit)
assert(loadfile(addon..'Tests/release_1241_inbound.lua'))()(M,check,jobs,advance,emit)
assert(loadfile(addon..'Tests/release_1242_pc.lua'))()(M,check,jobs,advance,emit)
assert(loadfile(addon..'Tests/release_1250_auctionator.lua'))()(M,check,jobs,advance,emit)
assert(loadfile(addon..'Tests/release_1260_feed.lua'))()(M,check,jobs,advance,emit)
assert(loadfile(addon..'Tests/release_1263_posts.lua'))()(M,check,jobs,advance,emit)
assert(loadfile(addon..'Tests/release_1265_keys.lua'))()(M,check,jobs,advance,emit)
assert(loadfile(addon..'Tests/release_12612_de.lua'))()(M,check,jobs,advance,emit)
assert(loadfile(addon..'Tests/release_12614_cap.lua'))()(M,check,jobs,advance,emit)
assert(loadfile(addon..'Tests/release_12615_pack.lua'))()(M,check,jobs,advance,emit)
assert(loadfile(addon..'Tests/release_12619_rows.lua'))()(M,check,jobs,advance,emit)
assert(loadfile(addon..'Tests/release_12625_taint.lua'))()(M,check,jobs,advance,emit)
assert(loadfile(addon..'Tests/release_12626_pcnames.lua'))()(M,check,jobs,advance,emit)
assert(loadfile(addon..'Tests/release_12627_sync.lua'))()(M,check,jobs,advance,emit)
assert(loadfile(addon..'Tests/mail_subject.lua'))()(M,check)
assert(loadfile(addon..'Tests/help.lua'))()(M,check,addon)
print('ALL '..total..' TESTS PASSED')
