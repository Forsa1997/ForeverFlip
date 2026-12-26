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
  if not k or row.containsAccountItem or row.containsOwnerItem or not row.minPrice or row.minPrice<=0 then return end
  local info=AH.GetItemKeyInfo(k,false)
  if not info or info.isCommodity or not info.itemName then return end
  local base,_,_,ilvl,req,_,_,_,slot,_,vendor,class,sub=C_Item.GetItemInfo(k.itemID)
  if not base or not vendor then return end
  if (info.quality~=2 or (class~=2 and class~=4) or (k.itemSuffix or 0)==0) then return end
  if (not slot or slot=="" or not sub) then return end
  local name=info.itemName
  if name==base and AH.GetItemKeySampleLink then
    local link=AH.GetItemKeySampleLink(k)
    name=(link and link:match("%[(.-)%]")) or name
  end
  local suffix=name:sub(1,#base)==base and name:sub(#base+1):match("^%s*(.-)%s*$") or ""
  if suffix=="" then
    suffix="#"..(k.itemSuffix or 0)
    name=name.." ["..suffix.."]"
  end
  local level=(k.itemLevel or 0)>0 and k.itemLevel or ilvl or 0
  if level<=0 then return end
  local group=table.concat({class,sub,slot,suffix},":")
  return {id=F.keyID(k),key=k,name=name,base=base,group=group,level=level,req=req or 0,
    price=row.minPrice,vendor=vendor,suffix=suffix,seen=GetServerTime()}
end
function F.collect(scan,row)
  local v=identify(row)
  if not v or scan.byID[v.id] then return end
  do
    scan.bases=scan.bases or {}
    local key=v.key.itemID
    local b=scan.bases[key] or {}
    scan.bases[key]=b b[#b+1]=v
  end
  scan.byID[v.id]=v
  local t=scan.groups[v.group] or {}
  scan.groups[v.group]=t t[#t+1]=v
end
local function proposal(v,cost,ceiling)
  if not ceiling or cost<=0 or cost>floor(F.cfg.budget*0.5) then return end
  local dep=max(100,ceil(v.vendor*(F.neutral and 1 or 0.20)))
  if cost+2*dep>F.funds() then return end
  local tick=(AH.SupportsCopperValues and not AH.SupportsCopperValues()) and 100 or 1
  local target=floor((ceiling-tick)*85/(100*tick))*tick
  local fee=ceil(target*F.cut/100)
  local net=target-fee-dep-cost
  local roi=floor(100*net/cost)
  if target<100 or net<=0 or net<F.cfg.profit or roi<max(35,F.cfg.roi) then return end
  return {qty=1,cost=cost,limit=cost,target=target,net=net,roi=roi,ask=ceiling,fees=fee,dep=dep,
    even=ceil((cost+dep)*100/((100-F.cut)*tick))*tick,depth=v.peers}
end
-- Find cases where a useful suffix appears to be priced like other
-- versions of the same base. Different suffixes never set a resale target.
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
  for _,other in ipairs(scan.groups[v.group]) do
    local id=other.key.itemID
    if id~=v.key.itemID and math.abs(other.level-v.level)<=4 and math.abs(other.req-v.req)<=4 then
      byID[id]=min(byID[id] or other.price,other.price)
    end
  end
  for _,p in pairs(byID) do prices[#prices+1]=p end
  table.sort(prices)
  v.peers=#prices
  v.normal=ordinaryPrice(scan,v)
  v.soldMedian,v.soldCount=F.greenReference(v,now)
  if #prices>=3 or v.soldMedian then
    v.anchor=min(prices[1] or math.huge,v.soldMedian or math.huge)
    return proposal(v,v.price,v.anchor)
  end
end
function F.special(v,d)
  return v and v.normal and d and d.cost*100<=v.normal*120 and d.ask*100>=v.normal*150
end
function F.shortlist(scan)
  local list,now={},GetServerTime()
  for id,v in pairs(scan.byID) do
    if not F.held(id) and matches(v) and v.price<=F.cfg.budget/2 then
      local d=compare(scan,v,now)
      if d then
        F.results[id]={item=v,deal=d,time=v.seen,pending=true,low=v.price}
        list[#list+1]=id
      end
    end
  end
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
  while #list>30 do table.remove(list) end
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
  elseif prices[2] then ceiling=min(ceiling,prices[2]) end
  local history=F.market.history
  history[v.id]=history[v.id] or {}
  local ref,n=F.history(history[v.id],GetServerTime(),cost)
  if ref then ceiling=min(ceiling,ref) end
  local deal=proposal(v,cost,ceiling)
  return {item=v,deal=deal,auctionID=chosen.auctionID,link=chosen.itemLink,low=cost,ref=ref,samples=n,why=not deal and "Abstand nach Kosten zu klein" or nil}
end
