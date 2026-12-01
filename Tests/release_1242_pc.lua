return function(M,check,jobs,advance,emit)
check('1.24.2 Price check: no-data clients stay quiet in guild; a linked item finds its scan by name',function()
 VoidMarkMarketDB={};TaliaaTradeBetaDB=nil;M.jobs={};M:InitializeDatabase();jobs()
 local sent={};SendChatMessage=function(t,ch,_,to) sent[#sent+1]={t,ch,to} end
 local oldTimer=C_Timer;C_Timer=nil
 M.priceCheck.pending={};M.priceCheck.answered={};M.priceCheck.sent={};M.priceCheck.askers={}
 -- No price anywhere: guild hears nothing, a whisper still gets told.
 local none='|cffffffff|Hitem:91299::::::::60:::::::|h[42 Pound Redgill]|h|r'
 emit('CHAT_MSG_GUILD','price check '..none,'Pasadena Yuhng');advance(5);M:PriceCheckFlush()
 assert(#sent==0,'guild got a no-data reply: '..tostring(sent[1] and sent[1][1]))
 emit('CHAT_MSG_WHISPER','pc '..none,'Pasadena Yuhng')
 assert(#sent==1 and sent[1][1]:find('no scan data',1,true),'whisper no-data')
 -- Saved under another key (different level field) with the same name: found.
 local link='|cffffffff|Hitem:91300::::::::60:::::::|h[Raw Redgill]|h|r'
 local key=M:LinkIdentity(link)
 local other=tostring(key)..'-alt'
 M.db.market[other]={marketKey=other,itemID=91300,name='Raw Redgill',lastSeen=time()-600,latest={floor=4899,quantity=22},observations=1}
 M.db.latestScan={completedAt=time()-600}
 emit('CHAT_MSG_GUILD','pc '..link,'Pasadena Yuhng');advance(5);M:PriceCheckFlush()
 assert(#sent==2 and sent[2][2]=='GUILD' and sent[2][1]:find('48s 99c',1,true) and sent[2][1]:find('22 seen',1,true),tostring(sent[2] and sent[2][1]))
 -- A recipe linked from a profession window prices the item it makes (1.26.10).
 local ask=M:ParsePriceCheck('pricecheck |cffffd000|Henchant:9937|h[Blacksmithing: Steel Weapon Chain]|h|r')
 assert(ask and ask.items and ask.items[1].text=='steel weapon chain',tostring(ask and ask.items and ask.items[1].text))
 ask=M:ParsePriceCheck('pc Raw Redgill');assert(ask.items[1].text=='raw redgill','plain names unchanged')
 ask=M:ParsePriceCheck('pc pattern: mooncloth bag');assert(ask.items[1].text=='pattern: mooncloth bag','recipe items keep their name')
 SendChatMessage=nil;C_Timer=oldTimer
end)
end
