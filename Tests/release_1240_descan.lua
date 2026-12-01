-- 1.24.0 live disenchant scan (DisenchantScan.lua)
return function(M,check,jobs,advance,emit)
local A=C_AuctionHouse
local saved={A.GetBrowseResults,A.HasFullBrowseResults,A.RequestMoreBrowseResults,A.SendBrowseQuery,A.GetItemKeyInfo,A.IsThrottledMessageSystemReady}
local items={
 [1001]={'Green Shirt',2,18,50,4},[1002]={'Green Sword',2,26,300,2},[1003]={'Blue Helm',3,40,900,4},[1005]={'White Pants',1,18,40,4},
 [10940]={'Strange Dust',1,1,0,7},[10939]={'Greater Magic Essence',2,1,0,7},[10978]={'Small Glimmering Shard',2,1,0,7},[11139]={'Large Glowing Shard',2,1,0,7},
}
local function link(id) return '|cff1eff00|Hitem:'..id..'::::::::18:::::|h['..items[id][1]..']|h|r' end
local pages,page,sentQuery={},1,nil
local function install()
 local oldInfo,oldItem=GetItemInfo,C_Item
 C_Item=nil
 GetItemInfo=function(x)
  local id=tonumber(type(x)=='number' and x or tostring(x):match('item:(%d+)'));local i=items[id]
  if not i then return nil end
  return i[1],link(id),i[2],i[3],1,'','',1,'INVTYPE_CHEST',1,i[4],i[5],0,2
 end
 A.IsThrottledMessageSystemReady=function() return true end
 A.SendBrowseQuery=function(q) sentQuery=q;page=1 end
 A.RequestMoreBrowseResults=function() page=page+1 end
 A.HasFullBrowseResults=function() return page>=#pages end
 A.GetBrowseResults=function() local out={};for p=1,page do for _,r in ipairs(pages[p] or {}) do out[#out+1]=r end end;return out end
 A.GetItemKeyInfo=function(k) return {itemName=items[k.itemID] and items[k.itemID][1] or ('Item '..k.itemID),isCommodity=false} end
 return function() GetItemInfo,C_Item=oldInfo,oldItem end
end
local function row(id,price) return {itemKey={itemID=id,itemSuffix=0,itemLevel=0,battlePetSpeciesID=0},minPrice=price,totalQuantity=1} end
local function reset()
 if M.StopSnipe then M:StopSnipe() end;M.snipe=nil;M.deScan=nil;M.shopBuy=nil
 M:CancelRequests('descan test');M.queue.waiting={};M.queue.dedupe={};M.queue.active=nil;M.queue.nextSend=0
 M.ahOpen=true;M.execution={state='idle',message='idle'};M.db.settings.deScanMinProfit=nil
 M.db.liveSeen={};page=1;sentQuery=nil
end
local function price(id,copper) M.db.liveSeen[id]={floor=copper,at=time(),quantity=100} end
local function scan()
 assert(M:StartDEScan(),'scan started')
 for _=1,80 do
  advance(1);M:PumpQueue()
  local r=M.queue.active
  if r and r.kind=='browse' and r.id=='descan' then emit('AUCTION_HOUSE_BROWSE_RESULTS_UPDATED')
  elseif r and r.kind=='browsemore' then emit('AUCTION_HOUSE_BROWSE_RESULTS_ADDED') end
  jobs()
  if not M:DEScanRunning() and not M.queue.active then return end
 end
 error('disenchant scan never finished')
end
local function run(fn) local restore=install();local ok,err=pcall(fn);restore()
 A.GetBrowseResults,A.HasFullBrowseResults,A.RequestMoreBrowseResults,A.SendBrowseQuery,A.GetItemKeyInfo,A.IsThrottledMessageSystemReady=unpack(saved)
 if not ok then error(err,0) end end

check('1.24.0 Disenchant scan reads every page of weapons/armor and lists listings that pay to disenchant',function() run(function()
 reset();price(10940,100);price(10939,300);price(10978,400);price(11139,3000)
 -- Green Shirt DE ~ (0.75*2.5*100+0.2*1.5*300+0.05*400)*0.95 = 282c
 pages={{row(1001,100),row(1005,1)},{row(1003,1500),row(1001,90)},{row(1002,99999)}}
 scan()
 assert(sentQuery and #sentQuery.itemClassFilters==2 and sentQuery.itemClassFilters[1].classID==2 and sentQuery.itemClassFilters[2].classID==4,'weapon+armor filter')
 assert(M.deScan.pages==3,'pages '..tostring(M.deScan.pages))
 local rows=M:DEScanRows()
 -- Blue Helm: 1 Large Glowing Shard 3000*0.95=2850 - 1500 = 1350 profit; shirt 282-90=192 < 10s min.
 assert(#rows==1 and rows[1].itemID==1003 and rows[1].profit==2850-1500,'hits '..#rows..' '..tostring(rows[1] and rows[1].profit))
 assert(rows.checked==3,'whites and non-gear never count, got '..tostring(rows.checked))
 M.db.settings.deScanMinProfit=100
 rows=M:DEScanRows()
 assert(#rows==2 and rows[1].itemID==1003 and rows[2].itemID==1001 and rows[2].price==90,'lowest buyout used, sorted by profit')
 -- Nothing saved to prices.
 assert(M.db.liveSeen[1003]==nil and M.db.liveSeen[1001]==nil,'scan must not write prices')
end) end)

check('1.24.0 Disenchant scan reprices on Refresh, stops on AH close, and the sniper waits',function() run(function()
 reset();price(10940,100);price(10939,300);price(10978,400);price(11139,3000)
 pages={{row(1003,1500)}}
 scan()
 assert(#M:DEScanRows()==1)
 price(11139,1000) -- shards crashed: 950 - 1500 < 0
 assert(#M:DEScanRows()==0,'new material prices count without a new scan')
 pages={{row(1003,1500)},{row(1001,1)}}
 assert(M:StartDEScan())
 assert(not M:StartDEScan(),'no double scan')
 M.snipe={on=true,hits={},alerted={},rounds=0,nextRound=0}
 local sent=0;local q=M.QueueRequest
 M.QueueRequest=function(self,r) if r.id=='snipe' then sent=sent+1 end;return q(self,r) end
 M:SnipeTick();M.QueueRequest=q
 assert(sent==0,'sniper stood aside')
 M.snipe=nil
 emit('AUCTION_HOUSE_CLOSED')
 assert(not M:DEScanRunning() and M.deScan.error=='Auction House closed')
end) end)

check('1.24.0 Disenchant window shows live hits, click opens the buy page, /vmm de scan works',function() run(function()
 reset();price(11139,3000)
 pages={{row(1003,1500)}}
 local opened
 local oldOpen,oldView=M.ShopBuyOpen,M.SetView
 M.ShopBuyOpen=function(self,r) opened=r end
 M.SetView=function(self,v) self.view=v end
 SlashCmdList.VOIDMARKMARKET('de scan')
 local f=M.disenchantWindow;assert(f and f.mode=='market' and M:DEScanRunning(),'command opened window and started')
 for _=1,20 do advance(1);M:PumpQueue();local r=M.queue.active
  if r and r.id=='descan' then emit('AUCTION_HOUSE_BROWSE_RESULTS_UPDATED') end;jobs()
  if not M:DEScanRunning() then break end end
 assert(not M:DEScanRunning())
 M:RenderDisenchantWindow()
 assert(f.rows[1].buyRow and f.rows[1].buyRow.itemID==1003,'row 1 is the helm')
 local searched;Auctionator={API={v1={MultiSearchExact=function(_,t) searched=t[1] end}}}
 f.rows[1].scripts.OnClick(f.rows[1])
 assert(searched==f.rows[1].buyRow.name,'opened in Auctionator (1.25.0)');Auctionator=nil
 M.ShopBuyOpen,M.SetView=oldOpen,oldView
 f:Hide()
end) end)
end
