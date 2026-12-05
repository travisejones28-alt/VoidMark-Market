return function(M,check,jobs,advance,emit)
check('1.26.14 A full price store no longer throws away new items from a scan',function()
 VoidMarkMarketDB={};TaliaaTradeBetaDB=nil;M.jobs={};M:InitializeDatabase();jobs()
 local oldCap=M.MAX_STORED_MARKETS;M.MAX_STORED_MARKETS=2
 M.marketIndex={'a','b'} -- store already "full"
 local s={source='Auctionator scan',auctionsProcessed=0,totalQuantity=0,invalidRecords=0,rejectedReasons={},variantRows=0,variantMarkets=0,uniqueItems=0,uniqueBaseItems=0,skippedMarkets=0,modelErrors=0}
 local function g(key,id,lvl,name) return {marketKey=key,itemID=id,itemSuffix=0,itemLevel=lvl,battlePetSpeciesID=0,name=name,listings=1,quantity=646,
  floorUnitPrice=1471,ceilingUnitPrice=1471,priceLevels={[1471]=646},tierCount=1,acquisitionLots={},lotIndex={},lotCount=0,depthIncomplete=true} end
 local grouped={[7909]=g(7909,7909,0,'Aquamarine'),['9999:s0:l30:p0']=g('9999:s0:l30:p0',9999,30,'Chest')}
 local finished=false
 M:FinalizeMarketScan(grouped,s,function() finished=true end);jobs()
 assert(finished,'scan finished')
 assert(M.db.market[7909] and M.db.market[7909].latest.floor==1471,'non-gear item stored even when full')
 assert(M.db.market['9999:s0:l30:p0']==nil and s.skippedMarkets==1 and s.storageFull==1,'gear variant over the limit skipped and counted')
 assert(oldCap>=60000,'limit raised from 20,000')
 M.MAX_STORED_MARKETS=oldCap
 local text=M:PriceCheckReply('[Aquamarine]',7909,'Aquamarine',7909);assert(text:find('14s 71c',1,true) and text:find('646 seen',1,true) and text:find('m ago',1,true),text)
end)
end
