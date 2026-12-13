return function(M,check,jobs,advance,emit)
check('1.26.26 typed price checks find scanned items that had no name (names load in the background)',function()
 VoidMarkMarketDB={};TaliaaTradeBetaDB=nil;M.jobs={};M:InitializeDatabase();jobs()
 local oldItem,oldGII,oldTimer,oldCombat=C_Item,GetItemInfo,C_Timer,InCombatLockdown
 C_Timer=nil;InCombatLockdown=function() return false end
 local names={[8400]='Hide of the Wild',[8401]='Rugged Leather'};local loaded={}
 C_Item={GetItemNameByID=function(id) return loaded[id] and names[id] or nil end,
  IsItemDataCachedByID=function(id) return loaded[id]==true end,
  RequestLoadItemDataByID=function(id) loaded[id]=true end}
 GetItemInfo=function(q) if type(q)=='number' and loaded[q] then return names[q] end end
 -- Scanned with no name (Auctionator rows before the game loaded the item).
 M.db.market[8400]={marketKey=8400,itemID=8400,lastSeen=time()-3600,latest={floor=1889900,quantity=31},observations=1}
 M.db.market[8401]={marketKey=8401,itemID=8401,lastSeen=time()-3600,latest={floor=500,quantity=20},observations=1}
 M.db.latestScan={completedAt=time()-3600}
 -- archive one of them (as at logout)
 M:ArchiveStale(M.db,time(),true)
 assert(rawget(M.db.market,8400)==nil and M.db.marketArchive[8400],'archived')
 local key=M:FindPriceCheckItem('hide of the wild');assert(key==nil,'nameless item not found before names load')
 -- window closed: names still load in the background
 M.window=nil;M:WarmItemNames()
 for i=1,10 do advance(2.1);M:ItemNameTick() end
 for id in pairs(names) do emit('GET_ITEM_INFO_RECEIVED',id,true) end
 assert(M.db.itemNames[8400]=='Hide of the Wild',tostring(M.db.itemNames[8400]))
 key=M:FindPriceCheckItem('Hide of the Wild');assert(key==8400,'typed name found after background naming: '..tostring(key))
 -- guild ask, plain text, from anyone (own character too) is answered
 local sent={};SendChatMessage=function(t,ch) sent[#sent+1]={t,ch} end
 M.priceCheck.pending={};M.priceCheck.answered={};M.priceCheck.sent={};M.priceCheck.askers={};M.priceCheck.claims={}
 emit('CHAT_MSG_GUILD','price check hide of the wild','Unbearable Punn');advance(5);M:PriceCheckFlush()
 assert(#sent==1 and sent[1][1]:find('188g 99s',1,true),tostring(sent[1] and sent[1][1]))
 -- the same item again within 30s stays quiet, and /vmm pricecheck says why
 emit('CHAT_MSG_GUILD','Price check Hide of the Wild','Voidmark Soulreaver');advance(5);M:PriceCheckFlush()
 assert(#sent==1 and M.priceCheck.last.reason:find('under 30s',1,true),tostring(M.priceCheck.last.reason))
 advance(31);emit('CHAT_MSG_GUILD','Price check Hide of the Wild','Voidmark Soulreaver');advance(5);M:PriceCheckFlush()
 assert(#sent==2,'answered again after 30s')
 C_Item,GetItemInfo,C_Timer,InCombatLockdown=oldItem,oldGII,oldTimer,oldCombat;SendChatMessage=nil
end)
end
