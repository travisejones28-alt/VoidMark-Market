return function(M,check,jobs,advance,emit)
check('1.26.5 Non-gear items use their plain key from summary scans; split keys from before are folded back',function()
 VoidMarkMarketDB={};TaliaaTradeBetaDB=nil;M.jobs={};M:InitializeDatabase();jobs()
 local oldItem=C_Item
 C_Item={GetItemMaxStackSizeByID=function() return 20 end,GetItemInfoInstant=function(id) if id==3575 then return id,'Trade Goods','Metal','' end return id,'Armor','Mail','INVTYPE_CHEST' end}
 assert(M:BrowseKey({itemID=3575,itemLevel=30,itemSuffix=0,battlePetSpeciesID=0})==3575,'bar -> plain key')
 assert(M:BrowseKey({itemID=9999,itemLevel=30,itemSuffix=0,battlePetSpeciesID=0})=='9999:s0:l30:p0','gear keeps its level')
 -- An old Iron Bar price under the plain key; a summary scan must update that one.
 M.db.market[3575]={marketKey=3575,itemID=3575,name='Iron Bar',lastSeen=time()-3*3600,latest={floor=320,quantity=3373},history={{at=time()-3*3600,floor=320}}}
 local s={auctionsProcessed=0,totalQuantity=0,invalidRecords=0,rejectedReasons={},variantRows=0,variantMarkets=0,uniqueItems=0,uniqueBaseItems=0}
 local grouped={}
 M:AuctionatorSummary(grouped,s,{itemKey={itemID=3575,itemLevel=30,itemSuffix=0,battlePetSpeciesID=0},minPrice=290,totalQuantity=4000},{baseSeen={}})
 assert(grouped[3575] and grouped[3575].name=='Iron Bar' and grouped[3575].itemLevel==0,'grouped under 3575')
 -- Folding split keys made before 1.26.5.
 M.db.plainKeyFix=nil
 M.db.market['3575:s0:l30:p0']={marketKey='3575:s0:l30:p0',itemID=3575,name='Item 3575',lastSeen=time()-60,latest={floor=290,quantity=4000},history={{at=time()-60,floor=290}}}
 M.db.market['9999:s0:l30:p0']={marketKey='9999:s0:l30:p0',itemID=9999,name='Chest',lastSeen=time(),latest={floor=1}}
 M.db.sharedPrices['3575:s0:l30:p0']={key='3575:s0:l30:p0',at=time()-60,floor=290}
 assert(M:FixSplitPlainKeys()==2)
 local m=M.db.market[3575];assert(m.latest.floor==290 and m.name=='Iron Bar' and #m.history==2 and m.marketKey==3575,'newer folded in, name and history kept')
 assert(M.db.market['3575:s0:l30:p0']==nil and M.db.market['9999:s0:l30:p0'] and M.db.sharedPrices[3575].floor==290)
 assert(M:FixSplitPlainKeys()==0,'only once')
 local text=M:PriceCheckReply('|cffffffff|Hitem:3575::::::::60:::::::|h[Iron Bar]|h|r');assert(text:find('2s 90c',1,true) and text:find('4,000 seen',1,true),text)
 -- An older per-name price never hides a newer scan of the same item (1.26.6).
 m.suffixFloors={['Iron Bar']={floor=320,quantity=3373,at=time()-3*3600}};m.mixedVariants=nil
 text=M:PriceCheckReply('|cffffffff|Hitem:3575::::::::60:::::::|h[Iron Bar]|h|r');assert(text:find('2s 90c',1,true) and not text:find('3h',1,true),text)
 text=M:PriceCheckReply('[Iron Bar]',3575,'Iron Bar',3575);assert(text:find('2s 90c',1,true),text)
 m.mixedVariants=true;assert(M:VariantPrice(3575,'Iron Bar','Iron Bar')=='suffix','mixed keys keep per-name prices')
 m.mixedVariants=nil
 M:ItemPriceReport('iron bar')
 -- 1.26.8: a search in Blizzard's Buy tab (not Market's) is a fresh price.
 local A=C_AuctionHouse;local oi,oq=A.GetCommoditySearchResultInfo,A.GetCommoditySearchResultsQuantity
 A.GetCommoditySearchResultInfo=function(id,i) if id==3575 and i==1 then return {unitPrice=335,quantity=296} end end
 A.GetCommoditySearchResultsQuantity=function() return 10406 end
 M.queue.active=nil;advance(5);emit('COMMODITY_SEARCH_RESULTS_UPDATED',3575)
 text=M:PriceCheckReply('|cffffffff|Hitem:3575::::::::60:::::::|h[Iron Bar]|h|r');assert(text:find('3s 35c',1,true) and text:find('10,406',1,true),text)
 -- The same when the Buy tab treats it as an item search, and even with an older per-name price saved.
 M.db.liveSeen={};m.suffixFloors={['Iron Bar']={floor=320,quantity=3373,at=time()-3*3600}};m.lastSeen=time()-3*3600
 local on,oi2=A.GetNumItemSearchResults,A.GetItemSearchResultInfo
 A.GetNumItemSearchResults=function() return 2 end
 A.GetItemSearchResultInfo=function(_,i) return ({{buyoutAmount=340,quantity=1},{buyoutAmount=3350*1,quantity=10}})[i] end
 advance(5);emit('ITEM_SEARCH_RESULTS_UPDATED',{itemID=3575,itemLevel=30,itemSuffix=0,battlePetSpeciesID=0})
 text=M:PriceCheckReply('[Iron Bar]',3575,'Iron Bar',3575);assert(text:find('3s 35c',1,true) and not text:find('3h',1,true),text)
 A.GetNumItemSearchResults,A.GetItemSearchResultInfo=on,oi2
 A.GetCommoditySearchResultInfo,A.GetCommoditySearchResultsQuantity=oi,oq
 C_Item=oldItem
end)
end
