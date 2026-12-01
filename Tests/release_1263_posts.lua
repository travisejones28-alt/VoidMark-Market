return function(M,check,jobs,advance,emit)
check('1.26.3 Posts made in Auctionator are remembered for sale alerts; any listings load refreshes them',function()
 VoidMarkMarketDB={};TaliaaTradeBetaDB=nil;M.jobs={};M:InitializeDatabase();jobs()
 local oldHook,oldItem,oldPI,oldPC=hooksecurefunc,C_Item,C_AuctionHouse.PostItem,C_AuctionHouse.PostCommodity
 hooksecurefunc=function(t,k,after) local before=t[k];t[k]=function(...) local r=before(...);after(...);return r end end
 C_AuctionHouse.PostItem=function() return true end;C_AuctionHouse.PostCommodity=function() return true end
 local links={bow='|cff1eff00|Hitem:93001::::::::60:::::::|h[Test Bow]|h|r',cloth='|cffffffff|Hitem:93002::::::::60:::::::|h[Test Cloth]|h|r'}
 C_Item={GetItemLink=function(loc) return links[loc] end}
 M.outsidePostHooked=nil;M.postingRow=nil;M:HookOutsidePosts()
 -- Auctionator's post calls (price per item as the buyout).
 C_AuctionHouse.PostItem('bow',2,1,nil,10000)
 C_AuctionHouse.PostCommodity('cloth',2,20,350)
 local snap=M.db.ownedSnapshot.rows
 assert(snap[1].name=='Test Cloth' and snap[1].unit==350 and snap[1].quantity==20,'commodity remembered')
 assert(snap[2].name=='Test Bow' and snap[2].unit==10000,'item remembered')
 local key=M:LinkIdentity(links.bow);assert(M.db.postHistory[key][1].unit==10000,'post history')
 -- The sale alert uses that price, not a market guess.
 local a=M:BuildSaleAlert('Test Bow',nil,nil);assert(a and a.gross==10000,'alert price '..tostring(a and a.gross))
 -- Market's own posting path is left to record itself.
 M.postingRow={};C_AuctionHouse.PostItem('bow',2,1,nil,1);M.postingRow=nil
 assert(M.db.ownedSnapshot.rows[1].name=='Test Cloth','own post not doubled')
 -- Another addon loading your listings refreshes them (throttled to once per 2 s).
 local n=0;local old=M.CaptureOwnedAuctions;M.CaptureOwnedAuctions=function() n=n+1 end
 M.queue.active=nil;M.ownedCaptureAt=nil;emit('OWNED_AUCTIONS_UPDATED');emit('OWNED_AUCTIONS_UPDATED');assert(n==1)
 M.CaptureOwnedAuctions=old
 hooksecurefunc,C_Item,C_AuctionHouse.PostItem,C_AuctionHouse.PostCommodity=oldHook,oldItem,oldPI,oldPC;M.outsidePostHooked=nil
end)
end
