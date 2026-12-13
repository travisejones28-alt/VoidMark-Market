return function(M,check,jobs,advance,emit)
check('1.26.25 Shift/Ctrl never re-runs a Blizzard frame\'s tooltip (action bar taint in combat)',function()
 local oldTip,oldCombat=GameTooltip,InCombatLockdown
 local function frame(name,parent)
  local f={calls=0,updates=0}
  f.GetName=function() return name end
  f.GetParent=function() return parent end
  f.IsMouseOver=function() return true end
  f.GetScript=function(_,s) if s=='OnEnter' then return function() f.calls=f.calls+1 end end end
  f.UpdateTooltip=function() f.updates=f.updates+1 end
  return f
 end
 local owner
 GameTooltip={IsShown=function() return true end,GetOwner=function() return owner end,GetItem=function() return 'Copper Ore','item:2770' end}
 local bar=frame('MainActionBar');local button=frame('ActionButton7',bar)
 local bag=frame('ContainerFrame1Item3',frame('ContainerFrame1'))
 local root=frame('VoidMarkMarketDisenchantFrame');local row=frame(nil,frame(nil,root))
 local inCombat=false;InCombatLockdown=function() return inCombat end
 for _,b in ipairs({button,bag}) do
  owner=b
  for _,key in ipairs({'LSHIFT','RSHIFT','LCTRL','RCTRL'}) do emit('MODIFIER_STATE_CHANGED',key,1);emit('MODIFIER_STATE_CHANGED',key,0) end
  assert(b.calls==0 and b.updates==0,(b.GetName())..' handler was run by Market')
 end
 owner=row
 emit('MODIFIER_STATE_CHANGED','LSHIFT',1);assert(row.calls==1,'own row refreshes on Shift')
 emit('MODIFIER_STATE_CHANGED','LCTRL',1);assert(row.calls==2,'own row refreshes on Ctrl')
 inCombat=true;emit('MODIFIER_STATE_CHANGED','LSHIFT',1);assert(row.calls==2,'never in combat')
 assert(M:IsOwnTooltipOwner(row) and not M:IsOwnTooltipOwner(button) and not M:IsOwnTooltipOwner(bag))
 GameTooltip,InCombatLockdown=oldTip,oldCombat
end)
end
