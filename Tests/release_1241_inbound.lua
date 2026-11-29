return function(M,check,jobs,advance,emit)
check('1.24.1 Inbound: a sold stack priced for the whole stack is not multiplied by the stack again',function()
 local A=C_AuctionHouse;local saved={A.GetOwnedAuctions,A.GetItemKeyInfo}
 local function k(id) return {itemID=id,itemSuffix=0,itemLevel=0,battlePetSpeciesID=0} end
 local dust=M:Key(16204,0,0,0);local gee=M:Key(16203,0,0,0);local shard=M:Key(14344,0,0,0)
 M.db.market[gee]={name='Greater Eternal Essence',latest={floor=36000}}
 A.GetOwnedAuctions=function() return {
  {auctionID=1,itemKey=k(16204),quantity=13,unitPrice=1613,status=0},          -- listed, 16s 13c each
  {auctionID=2,itemKey=k(16204),quantity=30,unitPrice=48390,status=1,timeLeftSeconds=3540}, -- sold, stack total
  {auctionID=3,itemKey=k(16204),quantity=14,unitPrice=22582,status=1,timeLeftSeconds=3540},
  {auctionID=4,itemKey=k(16204),quantity=1,unitPrice=1613,status=1,timeLeftSeconds=3540},
  {auctionID=5,itemKey=k(16203),quantity=10,unitPrice=362920,status=1,timeLeftSeconds=3540}, -- market ref
  {auctionID=6,itemKey=k(14344),quantity=1,unitPrice=30000,status=1,timeLeftSeconds=3540},
  {auctionID=7,itemKey=k(16204),quantity=5,unitPrice=1613,status=1,timeLeftSeconds=3540}}  -- already per item: kept
 end
 A.GetItemKeyInfo=function() return {isCommodity=true,itemName='x'} end
 local ok,err=pcall(function()
  M:CaptureOwnedAuctions();jobs()
  local by={};for _,o in ipairs(M.ownedRows) do by[o.auctionID]=o end
  assert(by[1].unit==1613,'listed '..tostring(by[1].unit))
  assert(by[2].unit==1613,'30 dust '..tostring(by[2].unit))
  assert(by[3].unit==1613,'14 dust '..tostring(by[3].unit))
  assert(by[4].unit==1613 and by[6].unit==30000,'singles kept')
  assert(by[5].unit==36292,'GEE '..tostring(by[5].unit))
  assert(by[7].unit==1613,'per-item sold kept '..tostring(by[7].unit))
  local sold=M:InboundGold()
  local gross=1613*(30+14+1+5)+36292*10+30000
  assert(sold==math.floor(gross*0.95),'inbound '..sold..' want '..math.floor(gross*0.95))
 end)
 A.GetOwnedAuctions,A.GetItemKeyInfo=saved[1],saved[2];M.ownedRows=nil;M.db.keyNames=nil
 M.db.market[gee]=nil;M.db.ownedSnapshot=nil;assert(ok,err)
end)
check('1.24.1 Inbound: a sold stack with no known price is divided by the stack',function()
 local rows={{auctionID=9,marketKey='nokey',quantity=20,unit=20000,status=1}}
 M:FixSoldStackPrices(rows);assert(rows[1].unit==1000,tostring(rows[1].unit))
end)
end
