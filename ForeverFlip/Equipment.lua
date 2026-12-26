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
  -- Request uncached base data even when key information is not ready yet.
  local base,baseLink,quality,ilvl,req,_,_,_,slot,_,vendor,class,sub=C_Item.GetItemInfo(k.itemID)
  local info=AH.GetItemKeyInfo(k,false)
  if not info or not info.itemName or not info.quality then return nil,"missing" end
  if info.isCommodity or info.quality~=2 then return nil,"skip" end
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
  local fixed=checkName and suffix=="" and name==base and class==2 and sub==19
  if fixed then
    suffix="Ohne Zusatz"
    link=link or baseLink
  elseif checkName and (suffix=="" or not link or link:match("%[(.-)%]")~=name) then return nil,"plain" end
  if suffix=="" then
    suffix="#"..k.itemSuffix
    name=name.." ["..suffix.."]"
  end
  local level=(k.itemLevel or 0)>0 and k.itemLevel or ilvl or 0
  if level<=0 then return nil,"missing" end
  local profile,seed,points=F.profile(suffix,link,class,sub)
  local slotGroup=table.concat({class,sub,slot},":")
  -- Never treat different fixed wands as the same random suffix.
  local group=slotGroup..":"..(fixed and ("fixed:"..k.itemID) or suffix)
  local v={id=F.keyID(k),key=k,name=name,base=base,group=group,level=level,req=req or 0,
    class=class,sub=sub,slot=slot,fixed=fixed,
    price=row.minPrice,vendor=vendor,suffix=suffix,seen=GetServerTime(),checkName=checkName or reconstructed,
    slotGroup=slotGroup,profile=profile,seed=seed,points=points,total=row.totalQuantity,
    profileKey=profile and table.concat({class,sub,profile},":")}
  if class==2 and sub==19 then F.inspectGear(v,link or baseLink) end
  F.classFit(v)
  return v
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
  -- Store each item once. An exact window can be reused by all suffixes
  -- sharing a slot and level. Keep the four-level comparison rule intact.
  local bucket=scan.slots[v.slotGroup] or {}
  scan.slots[v.slotGroup]=bucket
  append(bucket,v.level,v)
  bucket.windows=nil
  return "ok"
end
local function nearby(scan,v)
  local bucket=scan.slots[v.slotGroup]
  bucket.windows=bucket.windows or {}
  local rows=bucket.windows[v.level]
  if not rows then
    rows={}
    for level=v.level-4,v.level+4 do
      local group=bucket[level]
      if group then for _,entry in ipairs(group) do rows[#rows+1]=entry end end
    end
    bucket.windows[v.level]=rows
  end
  return rows
end
local function proposal(v,cost,ceiling,free)
  if not ceiling or cost<=0 or cost>floor(F.cfg.budget*0.5) then return end
  local dep=max(100,ceil(v.vendor*(F.neutral and 1 or 0.20)))
  if cost+2*dep>(free or F.funds()) then return nil,"funds" end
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
  local match=not f
  if f then
    for part in f:gmatch("[^,;]+") do
      local term=part:match("^%s*(.-)%s*$")
      if term~="" and v.suffix:lower():find(term,1,true) then match=true break end
    end
  end
  return match and v.req>=(F.cfg.fromLevel or 0) and v.req<=(F.cfg.toLevel or 60)
end
local function desirable(v)
  if not F.cfg.preferredOnly or F.cfg.suffix then return true end
  if v.wand then return true end
  -- Good known profiles are a starting prior, not a closed blacklist.
  -- A group with observed profitable quick sales may earn its way in.
  if (v.soldCount or 0)>=3 and (v.quick or 0)*3>=v.soldCount*2 then return true end
  return v.profile~=nil and (v.fit or 0)>0 and (not v.seed or v.seed>1)
end
local function compare(scan,v,now)
  local byID,count,lowest,damage={},0,nil,{}
  local neighbors=nearby(scan,v)
  for _,other in ipairs(neighbors) do
    local id=other.key.itemID
    local similar=other.group==v.group or (v.profile and v.profile==other.profile)
    if v.wand and v.dps and other.dps and id~=v.key.itemID and math.abs(other.req-v.req)<=2
      and math.abs(other.level-v.level)<=2 then damage[id]=other.dps end
    if not v.fixed and not other.fixed and similar and id~=v.key.itemID and math.abs(other.level-v.level)<=4 and math.abs(other.req-v.req)<=4 then
      local price=other.price
      if v.points and other.points then price=floor(price*min(1,v.points/other.points)) end
      if v.wand and v.dps and other.dps then price=floor(price*min(1,v.dps/other.dps)) end
      if not byID[id] then count=count+1 byID[id]=true end
      lowest=min(lowest or math.huge,price)
    end
  end
  local sample={}
  for _,dps in pairs(damage) do sample[#sample+1]=dps end
  if #sample>=2 then
    table.sort(sample)
    v.dpsRef=(sample[ceil(#sample/2)]+sample[floor(#sample/2)+1])/2
  end
  v.peers=count
  v.normal=ordinaryPrice(scan,v)
  v.soldMedian,v.soldCount,v.quick,v.waiting,v.medianDuration,v.medianProfit=F.greenReference(v,now)
  v.fast=v.soldCount>=3 and v.quick*3>=v.soldCount*2
  v.slow=v.waiting>0 or (v.soldCount>=3 and v.quick*3<v.soldCount)
  F.classFit(v)
  v.anchor,v.model,v.discount=nil,nil,85
  if count>=3 or v.soldMedian then
    v.anchor=min(lowest or math.huge,v.soldMedian or math.huge)
    v.model=v.soldMedian and "Verkäufe" or "Markt"
    F.estimate(scan,v,now,neighbors) -- save the baseline even when direct evidence wins
  else
    local estimate=F.estimate(scan,v,now,neighbors)
    if estimate then
      v.anchor=min(estimate,lowest or math.huge)
      v.model="Faktor"
      v.discount=(v.basisN==1 and 70 or 80)
    elseif lowest and v.profile and (not v.seed or v.seed>1) then
      v.anchor=lowest
      v.model="Attribut"
      v.discount=count==1 and 70 or 80
    elseif (v.profile or v.wand) and not lowest and (v.total or 0)>1 and (not v.seed or v.seed>1) then
      v.model="Identisch"
      v.discount=70
      return nil,"probe"
    else return nil,"noRef" end
  end
  -- Lower planned asking prices for observed slow-moving groups, but
  -- retain the configured minimum margin as the purchase gate.
  local probability,_,confidence=F.opportunity(v)
  confidence=math.min(((v.soldCount or 0)+(v.waiting or 0))/8,1)
  local adjustment=floor(math.max(0,0.5-probability)*20*confidence)
  v.discount=math.max(60,(v.discount or 85)-adjustment)
  return proposal(v,v.price,v.anchor,scan.free)
end
function F.special(v,d)
  return v and v.normal and d and d.cost*100<=v.normal*120 and d.ask*100>=v.normal*150
end
function F.shortlist(scan,checkpoint)
  if not scan.rank then
    local z=scan.diag or {}
    z.unsuitable,z.wands=0,0
    z.gear,z.profiles,z.over,z.filters,z.noRef,z.margin,z.funds=0,0,0,0,0,0,0
    z.details,z.failed,z.hits,z.rejected,z.candidates=0,0,0,0,0
    scan.free=F.funds()
    scan.rank={list={},probes={},time=GetServerTime(),diag=z}
  end
  local work=scan.rank
  local list,probes,now,z=work.list,work.probes,work.time,work.diag
  while true do
    local id,v=next(scan.byID,work.cursor)
    if not id then break end
    work.cursor=id
    z.gear=z.gear+1
    if v.wand then z.wands=z.wands+1 end
    if v.profile then z.profiles=z.profiles+1 end
    if F.held(id) or not matches(v) then z.filters=z.filters+1
    elseif v.excluded then z.unsuitable=z.unsuitable+1
    elseif v.price>F.cfg.budget/2 then z.over=z.over+1
    else
      local d,why=compare(scan,v,now)
      if not desirable(v) then z.filters=z.filters+1
      elseif d then
        F.results[id]={item=v,deal=d,time=v.seen,pending=true,low=v.price}
        list[#list+1]=id
      elseif why=="probe" then probes[#probes+1]=id
      else z[why]=z[why]+1 end
    end
    if checkpoint and checkpoint() then return nil end
  end
  scan.free=nil scan.rank=nil
  for _,id in ipairs(probes) do list[#list+1]=id end
  z.candidates=#list
  local priority,profit={},{}
  for _,id in ipairs(list) do
    local v,r=scan.byID[id],F.results[id]
    local d=r and r.deal
    priority[id]=F.priority(v,d,now)
    profit[id]=d and d.net or -v.price
  end
  table.sort(list,function(a,b)
    if priority[a]~=priority[b] then return priority[a]>priority[b] end
    if profit[a]~=profit[b] then return profit[a]>profit[b] end
    return a<b
  end)
  -- Do not let unpriced probes crowd out an entire page of known deals.
  local chosen,checks={},0
  local maxChecks=max(6,30-(#list-#probes))
  for _,id in ipairs(list) do
    local probe=scan.byID[id].model=="Identisch"
    if #chosen<30 and (not probe or checks<maxChecks) then
      chosen[#chosen+1]=id
      if probe then checks=checks+1 end
    else F.results[id]=nil end
  end
  return chosen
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
  if v.class then
    F.inspectGear(v,chosen.itemLink)
    if not F.classFit(v) then return empty("Keine passende Klasse für diesen Bonus") end
  end
  local history=F.market.history
  history[v.id]=history[v.id] or {}
  local ref,n=F.history(history[v.id],GetServerTime(),cost)
  if ref then ceiling=min(ceiling,ref) end
  local deal=proposal(v,cost,ceiling)
  return {item=v,deal=deal,auctionID=chosen.auctionID,link=chosen.itemLink,low=cost,ref=ref,samples=n,why=not deal and "Abstand nach Kosten zu klein" or nil}
end
