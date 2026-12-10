return function(M,check,jobs,advance,emit)
-- 1.26.12 Disenchant advice falls back to Auctionator's prices.
local items={[1001]={'Green Shirt',2,18,50,4},
 [10940]={'Strange Dust',1,1,0,7},[10939]={'Greater Magic Essence',2,1,0,7},[10978]={'Small Glimmering Shard',2,1,0,7}}
local function link(id) return '|cff1eff00|Hitem:'..id..'::::::::18:::::|h['..items[id][1]..']|h|r' end
local function tooltip() local t={lines={}}
 function t:AddDoubleLine(a,b) self.lines[#self.lines+1]=a..' = '..b end
 function t:AddLine(a) self.lines[#self.lines+1]=a end
 function t:text() return table.concat(self.lines,'\n') end
 return t end
check('1.26.12 Disenchant value and Best call use Auctionator prices when Market has none',function()
 local oldInfo,oldItem,oldA,oldShift=GetItemInfo,C_Item,Auctionator,IsShiftKeyDown
 local ok,err=pcall(function()
  C_Item=nil
  GetItemInfo=function(x)
   local id=tonumber(type(x)=='number' and x or tostring(x):match('item:(%d+)'));local i=items[id]
   if not i then return oldInfo(x) end
   return i[1],link(id),i[2],i[3],1,'','',1,'INVTYPE_CHEST',1,i[4],i[5],0,2
  end
  IsShiftKeyDown=function() return true end
  local prices,ages={[10940]=100,[10939]=400},{[10940]=0,[10939]=3}
  local function id(x) return type(x)=='number' and x or tonumber(tostring(x):match('item:(%d+)')) end
  Auctionator={API={v1={
   GetAuctionPriceByItemID=function(_,i) return prices[i] end,GetAuctionAgeByItemID=function(_,i) return ages[i] end,
   GetAuctionPriceByItemLink=function(_,l) return prices[id(l)] end,GetAuctionAgeByItemLink=function(_,l) return ages[id(l)] end}}}
  VoidMarkMarketDB={};TaliaaTradeBetaDB=nil;M.jobs={};M:InitializeDatabase();jobs();M.db.liveSeen={}
  local a=M:DisenchantAdvice(link(1001))
  assert(a and a.disenchant and a.disenchant>0,'disenchant value from Auctionator')
  assert(a.missing==1,'shard has no price; missing='..tostring(a.missing))
  local t=tooltip();M:AppendDisenchantTooltip(t,link(1001))
  assert(not t:text():find('no prices',1,true),t:text())
  -- Market's own newer price wins over Auctionator's older one.
  M.db.liveSeen[10939]={floor=9000,at=time(),quantity=5}
  local b=M:DisenchantAdvice(link(1001))
  assert(b.disenchant>a.disenchant,'Market price used for essence')
  -- Auctionator a day+ newer than Market's saved price wins.
  M.db.liveSeen[10940]={floor=1,at=time()-5*86400,quantity=5}
  assert(M:PriceOrAuctionator(M:Key(10940),10940).floor==100,'newer Auctionator price')
  -- No "No price yet" line when Auctionator shows a price.
  prices[1001]=777;local t2=tooltip();M:AppendMarketTooltip(t2,link(1001))
  assert(not t2:text():find('No price yet',1,true),t2:text())
  -- 1.26.18: same price as Auctionator's line -> no second "Auction" price.
  M.db.liveSeen[1001]={floor=777,at=time()-60,quantity=822}
  local t3=tooltip();M:AppendMarketTooltip(t3,link(1001),5)
  local s=t3:text()
  assert(not s:find('Auction |cff999999(',1,true),s)
  assert(s:find('Last scan = |cff999999822 seen 1m ago|r',1,true),s)
  assert(s:find('Auction x5 = '..M:Coins(777*5),1,true),s)
  -- Different price (newer synced scan): shown, labelled Last scan.
  M.db.liveSeen[1001]={floor=700,at=time()-60,quantity=822}
  local t4=tooltip();M:AppendMarketTooltip(t4,link(1001))
  assert(t4:text():find('Last scan |cff999999(822 seen 1m ago)|r = '..M:Coins(700),1,true),t4:text())
 end)
 GetItemInfo,C_Item,Auctionator,IsShiftKeyDown=oldInfo,oldItem,oldA,oldShift
 if not ok then error(err,0) end
end)
end
