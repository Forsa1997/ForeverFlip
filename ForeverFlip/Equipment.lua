local _,F=...
local AH=C_AuctionHouse
local min,max,floor,ceil=math.min,math.max,math.floor,math.ceil
function F.keyID(k)
  return ("%d:%d:%d"):format(k.itemID,k.itemLevel or 0,k.itemSuffix or 0)
end

-- The numeric random-property ID can change with stat magnitude. Compare
-- the localized suffix only when the base name is actually present.
local function identify(row)
  local k=row.itemKey
  if not k or row.containsAccountItem or row.containsOwnerItem or not row.minPrice or row.minPrice<=0 then return nil,"skip" end
  local info=AH.GetItemKeyInfo(k,false)
  if not info or not info.itemName or not info.quality then return nil,"missing" end
  if info.isCommodity or info.quality~=2 then return nil,"skip" end
  local base,_,quality,ilvl,req,_,_,_,slot,_,vendor,class,sub=C_Item.GetItemInfo(k.itemID)
  if not base or not vendor or not class or not sub then return nil,"missing" end
  if quality~=2 or (class~=2 and class~=4) or not slot or slot=="" then return nil,"skip" end
  local link=AH.GetItemKeySampleLink and AH.GetItemKeySampleLink(k)
  local name=info.itemName
  if link and name==base then name=link:match("%[(.-)%]") or name end
  -- Some clients return only the base name during browse. Ask the game
  -- to localize the actual property ID, then verify against the real auction.
  local reconstructed=false
  if name==base and (k.itemSuffix or 0)~=0 then
    local ok,_,resolved=pcall(C_Item.GetItemInfo,("item:%d:0:0:0:0:0:%d:0"):format(k.itemID,k.itemSuffix))
    local full=ok and resolved and resolved:match("%[(.-)%]")
    if full and full~=base and full:sub(1,#base)==base then
      name=full link=resolved reconstructed=true
    end
  end
  local suffix=name:sub(1,#base)==base and name:sub(#base+1):match("^%s*(.-)%s*$") or ""
  local checkName=(k.itemSuffix or 0)==0
  if checkName and (suffix=="" or not link or link:match("%[(.-)%]")~=name) then return nil,"plain" end
  if suffix=="" then
    suffix="#"..k.itemSuffix
    name=name.." ["..suffix.."]"
  end
  local level=(k.itemLevel or 0)>0 and k.itemLevel or ilvl or 0
  if level<=0 then return nil,"missing" end
  local profile,seed,points=F.profile(suffix,link,class,sub)
  local slotGroup=table.concat({class,sub,slot},":")
  return {id=F.keyID(k),key=k,name=name,base=base,group=slotGroup..":"..suffix,level=level,req=req or 0,
    price=row.minPrice,vendor=vendor,suffix=suffix,seen=GetServerTime(),checkName=checkName or reconstructed,
    slotGroup=slotGroup,profile=profile,seed=seed,points=points,total=row.totalQuantity,
    profileKey=profile and table.concat({class,sub,profile},":")}
end
local function append(index,key,v)
  index[key]=index[key] or {}
  table.insert(index[key],v)
end
function F.collect(scan,row)
  local v,why=identify(row)
  if not v then return why end
  if scan.byID[v.id] then return "skip" end
  scan.byID[v.id]=v
  scan.bases=scan.bases or {}
  scan.slots=scan.slots or {}
  append(scan.bases,v.key.itemID,v)
  append(scan.slots,v.slotGroup,v)
  append(scan.groups,v.group,v)
  return "ok"
end
local function proposal(v,cost,ceiling)
  if not ceiling or cost<=0 or cost>floor(F.cfg.budget*0.5) then return end
  local dep=max(100,ceil(v.vendor*(F.neutral and 1 or 0.20)))
  if cost+2*dep>F.funds() then return nil,"funds" end
  local tick=(AH.SupportsCopperValues and not AH.SupportsCopperValues()) and 100 or 1
  local target=floor((ceiling-tick)*(v.discount or 85)/(100*tick))*tick
  local fee=ceil(target*F.cut/100)
  local net=target-fee-dep-cost
  local roi=floor(100*net/cost)
  if target<100 or net<=0 or net<F.cfg.profit or roi<F.cfg.roi then return nil,"margin" end
  return {qty=1,cost=cost,limit=cost,target=target,net=net,roi=roi,ask=ceiling,fees=fee,dep=dep,
    even=ceil((cost+dep)*100/((100-F.cut)*tick))*tick,depth=v.peers}
end
-- Find cases where a useful suffix appears to be priced like other
-- versions of the same base. Use the raw unadjusted median only for the price-error badge.
local function ordinaryPrice(scan,v)
  local bySuffix,prices={},{}
  for _,o in ipairs(scan.bases[v.key.itemID]) do
    if o.suffix~=v.suffix and o.level==v.level and o.req==v.req then
      bySuffix[o.suffix]=min(bySuffix[o.suffix] or o.price,o.price)
    end
  end
  for _,price in pairs(bySuffix) do prices[#prices+1]=price end
  table.sort(prices)
  if #prices>=2 then return prices[ceil(#prices/2)] end
end
local function matches(v)
  local f=F.cfg.suffix
  return (not f or v.suffix:lower():find(f,1,true))
    and v.req>=(F.cfg.fromLevel or 0) and v.req<=(F.cfg.toLevel or 60)
end
local function compare(scan,v,now)
  local byID,prices={},{}
  for _,other in ipairs(scan.slots[v.slotGroup]) do
    local id=other.key.itemID
    local similar=other.group==v.group or (v.profile and v.profile==other.profile)
    if similar and id~=v.key.itemID and math.abs(other.level-v.level)<=4 and math.abs(other.req-v.req)<=4 then
      local price=other.price
      if v.points and other.points then price=floor(price*min(1,v.points/other.points)) end
      byID[id]=min(byID[id] or math.huge,price)
    end
  end
  for _,p in pairs(byID) do prices[#prices+1]=p end
  table.sort(prices)
  v.peers=#prices
  v.normal=ordinaryPrice(scan,v)
  v.soldMedian,v.soldCount=F.greenReference(v,now)
  v.anchor,v.model,v.discount=nil,nil,85
  if #prices>=3 or v.soldMedian then
    v.anchor=min(prices[1] or math.huge,v.soldMedian or math.huge)
    v.model=v.soldMedian and "Verkäufe" or "Markt"
    F.estimate(scan,v,now) -- save the baseline even when direct evidence wins
  else
    local estimate=F.estimate(scan,v,now)
    if estimate then
      v.anchor=min(estimate,prices[1] or math.huge)
      v.model="Faktor"
      v.discount=(v.basisN==1 and 70 or 80)
    elseif prices[1] and v.profile and (not v.seed or v.seed>1) then
      v.anchor=prices[1]
      v.model="Attribut"
      v.discount=#prices==1 and 70 or 80
    elseif v.profile and not prices[1] and (v.total or 0)>1 and (not v.seed or v.seed>1) then
      v.model="Identisch"
      v.discount=70
      return nil,"probe"
    else return nil,"noRef" end
  end
  return proposal(v,v.price,v.anchor)
end
function F.special(v,d)
  return v and v.normal and d and d.cost*100<=v.normal*120 and d.ask*100>=v.normal*150
end
function F.shortlist(scan)
  local list,probes,now={},{},GetServerTime()
  local z=scan.diag or {}
  z.gear,z.profiles,z.over,z.filters,z.noRef,z.margin,z.funds=0,0,0,0,0,0,0
  z.details,z.failed,z.hits,z.rejected,z.candidates=0,0,0,0,0
  for id,v in pairs(scan.byID) do
    z.gear=z.gear+1
    if v.profile then z.profiles=z.profiles+1 end
    if F.held(id) or not matches(v) then z.filters=z.filters+1
    elseif v.price>F.cfg.budget/2 then z.over=z.over+1
    else
      local d,why=compare(scan,v,now)
      if d then
        F.results[id]={item=v,deal=d,time=v.seen,pending=true,low=v.price}
        list[#list+1]=id
      elseif why=="probe" then probes[#probes+1]=id
      else z[why]=z[why]+1 end
    end
  end
  z.candidates=#list+#probes
  local priority={}
  for _,id in ipairs(list) do
    local v=scan.byID[id]
    do
      priority[id]=(F.special(v,F.results[id].deal) and 2 or 0)
        +(v.soldMedian and 1 or 0)-(F.risk(id,now) and 4 or 0)
    end
  end
  table.sort(list,function(a,b)
    local x,y=scan.byID[a],scan.byID[b]
    if priority[a]~=priority[b] then return priority[a]>priority[b] end
    return F.results[a].deal.net>F.results[b].deal.net
  end)
  while #list>30 do F.results[table.remove(list)]=nil end
  table.sort(probes,function(a,b) return scan.byID[a].price<scan.byID[b].price end)
  for i=1,min(#probes,30-#list) do list[#list+1]=probes[i] end
  return list
end
function F.checkGear(v)
  local k=v.key
  local prices,auctions={},{}
  local function empty(why) return {item=v,why=why} end
  for i=1,AH.GetNumItemSearchResults(k) do
    local r=AH.GetItemSearchResultInfo(k,i)
    if not r or not r.itemKey or F.keyID(r.itemKey)~=v.id then return empty("Variante nicht eindeutig") end
    if r.containsOwnerItem or r.containsAccountItem then return empty("Eigene Auktion") end
    if (v.checkName or (r.itemLink and v.suffix and v.suffix:sub(1,1)~="#")) and not F.linkMatches(v,r.itemLink) then return empty("Gemischte Zusätze") end
    local p=r.buyoutAmount
    if p and p>0 then
      auctions[p]=r
      -- A result can contain several individual buyouts at one unit price.
      for n=1,min(3,r.quantity or 1) do prices[#prices+1]=p end
    end
  end
  table.sort(prices)
  local cost=prices[1]
  if not cost then return empty("Kein Sofortkauf") end
  local ceiling=v.anchor
  local chosen=auctions[cost]
  if not chosen or not chosen.auctionID or chosen.auctionID<=0 or chosen.quantity~=1 then
    return empty("Auktion nicht eindeutig")
  end
  if GetServerTime()-v.seen>300 then return empty("Vergleich veraltet · Ausrüstung neu scannen")
  elseif prices[2] then ceiling=min(ceiling or math.huge,prices[2]) end
  if not ceiling then return empty("Kein zweiter Sofortkauf") end
  local history=F.market.history
  history[v.id]=history[v.id] or {}
  local ref,n=F.history(history[v.id],GetServerTime(),cost)
  if ref then ceiling=min(ceiling,ref) end
  local deal=proposal(v,cost,ceiling)
  return {item=v,deal=deal,auctionID=chosen.auctionID,link=chosen.itemLink,low=cost,ref=ref,samples=n,why=not deal and "Abstand nach Kosten zu klein" or nil}
end
