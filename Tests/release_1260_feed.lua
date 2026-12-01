return function(M,check,jobs,advance,emit)
check('1.26.0 Warpath feed: export own prices at logout, import only newer prices from other accounts, never touch the sync',function()
 VoidMarkMarketDB={};TaliaaTradeBetaDB=nil;VoidMarkMarketFeedOut=nil;VoidMarkPriceFeed=nil;M.jobs={};M:InitializeDatabase();jobs()
 -- Export: own market prices, one sync-style row each.
 M.db.market[92001]={marketKey=92001,itemID=92001,name='Fish',lastSeen=time()-60,latest={floor=4899,quantity=22},confidenceScore=50}
 M.db.market[92002]={marketKey=92002,itemID=92002,name='Old',lastSeen=time()-90*86400,latest={floor=10}}
 M.db.market[92003]={marketKey=92003,itemID=92003,cacheUntrusted=true,lastSeen=time(),latest={floor=10}}
 M:BuildFeedOut()
 local out=VoidMarkMarketFeedOut;assert(out and out.version==2 and out.account==VoidMarkMarketDB.feedAccountTag)
 local block=out.economies[M.economyID];assert(block and #block.rows==1,'only fresh, trusted prices')
 -- Optional: dump it the way WoW writes saved data (for the Warpath end-to-end check).
 local dump=os and os.getenv and os.getenv('VMM_FEED_DUMP')
 if dump then
  local function ser(v,ind)
   if type(v)=='string' then return string.format('%q',v) end
   if type(v)~='table' then return tostring(v) end
   local lines={'{'}
   if #v>0 then for i,x in ipairs(v) do lines[#lines+1]=ind..'\t'..ser(x,ind..'\t')..', -- ['..i..']' end
   else for k,x in pairs(v) do lines[#lines+1]=ind..'\t["'..tostring(k)..'"] = '..ser(x,ind..'\t')..',' end end
   lines[#lines+1]=ind..'}';return table.concat(lines,'\n')
  end
  local f=assert(io.open(dump,'w'));f:write('VoidMarkMarketDB = {\n}\nVoidMarkMarketFeedOut = '..ser(out,'')..'\n');f:close()
 end
 assert(block.rows[1]:match('^P,92001,%d+,4899,0,50,22$'),block.rows[1])
 -- Import: another account's block for this realm/faction.
 local now=time()
 VoidMarkPriceFeed={
  {version=2,account='other-1',economy=M.economyID,savedAt=now-120,scanAt=now-300,rows={
   'P,92010,'..(now-300)..',5000,6000,60,7',      -- new item: taken
   'P,92001,'..(now-3600)..',1,0,0,1',            -- older than our own scan: ignored
   'P,92011,'..(now-300)..',5000,0,0,0"\n;os.exit()', -- not a clean row: ignored
   'P,bad key,1,1,1,1,1'}},
  {version=2,account=VoidMarkMarketDB.feedAccountTag,economy=M.economyID,savedAt=now,rows={'P,92012,'..now..',1,0,0,1'}}, -- our own: ignored
  {version=2,account='other-2',economy='Elsewhere|Alliance',savedAt=now,rows={'P,92013,'..now..',1,0,0,1'}}}         -- other realm/faction: ignored
 local rxBefore=M.db.shareReceived;local peerBefore=M.db.syncPeer
 M:ImportWarpathFeed();jobs()
 local p=M.db.sharedPrices[92010];assert(p and p.floor==5000 and p.quantity==7 and p.fair==6000 and p.origin=='warpath','new price taken')
 assert(M.db.sharedPrices[92001]==nil and M.db.sharedPrices[92011]==nil and M.db.sharedPrices[92012]==nil and M.db.sharedPrices[92013]==nil)
 assert(M.db.shareReceived==rxBefore and M.db.syncPeer==peerBefore,'sync state untouched')
 assert(M.db.warpathFeedLoaded.newer==1 and M.db.warpathFeedSeen['other-1']==now-120)
 -- Price checks use it.
 local text=M:PriceCheckReply('|cffffffff|Hitem:92010::::::::60:::::::|h[Feed Fish]|h|r')
 assert(text:find('50s',1,true) and text:find('7 seen during last scan',1,true),text)
 -- Same feed again: nothing to do. A sync price newer than the feed is never replaced.
 M.db.sharedPrices[92010]={kind='P',key=92010,at=now,floor=4000,origin='voidmark bank-x'}
 M:ImportWarpathFeed();jobs();assert(M.db.sharedPrices[92010].floor==4000)
 M.db.warpathFeedSeen={};M:ImportWarpathFeed();jobs();assert(M.db.sharedPrices[92010].floor==4000,'newer sync price kept')
 assert(M:FeedStatusText():find('Warpath feed'))
 VoidMarkPriceFeed=nil;VoidMarkMarketFeedOut=nil
end)
end
