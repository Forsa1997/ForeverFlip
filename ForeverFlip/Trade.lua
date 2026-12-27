local _,F=...
local AH=C_AuctionHouse
local pending,post,blocked,offered,readyAt,lastClick
local manualMail,reconcileManual
local lateBuys={}
local function validTarget(t)
  return type(t)=="number" and t>=100 and t==math.floor(t)
end
local function clock() return GetTime() end
local function say(msg) F.status=msg F.say(msg) end
local function owner() return UnitGUID("player") end
function F.busy() return pending~=nil end
function F.held(id)
  local p=F.market.ledger[id]
  return (p and p.qty>0) or (F.market.orders and F.market.orders[id]~=nil)
end
local function tracked(o)
  if not o or F.market.orders[o.id]~=o then return false end
  local p=F.market.ledger[o.id]
  return o.owner and o.owner==owner() and p and p.qty==1 and p.cost==o.cost
end
function F.closeTrade()
  offered=nil post=nil blocked=nil
  if pending and pending.kind=="confirm" then pending=nil end
end
-- Build one index per inspection. Never reuse a previous click's bag data.
local function bags()
  local index={}
  if not C_Container or not ItemLocation then return end
  for bag=0,(NUM_BAG_SLOTS or 4) do
    for slot=1,C_Container.GetContainerNumSlots(bag) do
      local x=C_Container.GetContainerItemInfo(bag,slot)
      if x and x.itemID then
        local group=index[x.itemID] or {}
        index[x.itemID]=group
        group[#group+1]={bag=bag,slot=slot,x=x}
      end
    end
  end
  return index
end
local function variant(o,x,loc)
  local ok,k=pcall(AH.GetItemKeyFromItem,loc)
  if not ok then k=nil end
  local link=x.hyperlink or (C_Item.GetItemLink and C_Item.GetItemLink(loc))
  local wanted=o.key.itemSuffix or 0
  local suffix=k and k.itemSuffix or 0
  local level=k and k.itemLevel or 0
  local tag=k and k.itemID and F.keyID(k) or "kein AH-Schlüssel"
  if k and k.itemID~=o.key.itemID then return nil,tag end
  if level>0 and (o.key.itemLevel or 0)>0 and level~=o.key.itemLevel then return false,tag end
  if suffix~=0 and wanted~=0 and suffix~=wanted then return false,tag end
  local sameName=F.linkMatches(o,link)
  if o.checkName and not sameName then
    if link then return false,tag end
    return nil,tag
  end
  local linked=link and tonumber(link:match("item:%d+:[^:]*:[^:]*:[^:]*:[^:]*:[^:]*:(%-?%d+):"))
  if linked and linked~=0 and wanted~=0 and linked~=wanted then return false,tag end
  if k and F.keyID(k)==o.id and (wanted~=0 or o.checkName) then return true,tag end
  -- Some locations have a zero level or an incomplete key. Only restore
  -- missing fields from the actual item's link, never compare by base ID alone.
  if not link then return nil,tag end
  if not sameName then return false,tag end
  if wanted~=0 and (suffix==wanted or linked==wanted) then return true,tag end
  if wanted==0 and o.checkName and suffix==0 and (not linked or linked==0) then return true,tag end
  -- Forever may return itemSuffix=0 and put the bonus in a different
  -- link field. A complete matching name and base ID (with no contrary
  -- AH key/level) gives a manual confirmation candidate, not an automatic
  -- identity. The mailbox observer can establish that identity separately.
  if wanted~=0 and suffix==0 and (not linked or linked==0) and sameName then
    return true,tag,true,link
  end
  return nil,tag
end
local function bagItem(o,index,beforePickup)
  index=index or bags()
  if not index then return nil,"Beuteldaten nicht verfügbar" end
  local found,guid,where,why,unclear,weak,actualLink
  for _,entry in ipairs(index[o.key.itemID] or {}) do
    local x=entry.x
    local loc=ItemLocation:CreateFromBagAndSlot(entry.bag,entry.slot)
    local matches,tag,fallback,link=variant(o,x,loc)
    if beforePickup and matches~=false then return true end
    if matches then
      if found then return nil,"Mehrere identische Stücke im Beutel" end
      if x.isLocked then return nil,"Stück ist noch gesperrt" end
      if x.isBound then return nil,"Stück ist gebunden" end
      local quality=x.quality or (C_Item.GetItemQuality and C_Item.GetItemQuality(loc))
      if not quality then return nil,"Qualität wird geladen" end
      if quality~=2 or x.stackCount~=1 then return nil,"Kein einzelnes grünes Stück" end
      found=loc guid=C_Item.GetItemGUID(loc)
      where=entry.bag..":"..entry.slot
      weak=fallback
      actualLink=link or x.hyperlink or (C_Item.GetItemLink and C_Item.GetItemLink(loc))
    elseif matches==nil then unclear="Variante unklar · Beutel "..tag
    else why="Andere Variante · Beutel "..tag end
  end
  if unclear then return nil,unclear end
  if not found then return nil,why or "Nicht im Beutel · Post prüfen" end
  if not guid or guid=="" then return nil,"Stückkennung wird geladen" end
  if o.state~="listed" and o.guid and o.guid~=guid then return nil,"Andere Stückkennung" end
  for _,other in pairs(F.market.orders or {}) do
    if other~=o and other.guid==guid then return nil,"Stück bereits einem Kauf zugeordnet" end
  end
  return found,guid,where,weak,actualLink
end
-- Recover pre-1.8 ledger entries only when the exact original planned
-- price is still present in the journal. Never infer a price from a scan.
function F.savedTarget(id)
  local p=F.market.ledger[id]
  if not p or p.qty~=1 then return end
  for i=#(F.market.journal or {}),1,-1 do
    local e=F.market.journal[i]
    if e.id==id and e.kind~="fee" then
      if e.kind=="buy" and e.qty==1 and e.oldQty==0 and e.afterQty==1
        and validTarget(e.target)
        and e.amount==p.cost then return e.target,e end
      return
    end
  end
end
-- Repair a missing plan only from the last open, single-unit purchase.
-- Never use a fresh market quote or a previous cycle's sale price.
local function plan(o)
  if validTarget(o.target) then return o.target end
  if not tracked(o) then return end
  local t=F.savedTarget(o.id)
  if t then o.target=t end
  return t
end
local function recoverOrder(id)
  if type(id)~="string" then return end
  local target,e=F.savedTarget(id)
  local item,level,suffix=id:match("^(%d+):(%d+):(%-?%d+)$")
  if not target or not item or not owner() then return end
  local name=e.name
  if not name or name==id then name=F.market.names and F.market.names[id] end
  if not name or name==id then return end
  if e.owner and e.owner~=owner() then return end
  local k={itemID=tonumber(item),itemLevel=tonumber(level),itemSuffix=tonumber(suffix),battlePetSpeciesID=0}
  return {id=id,key=k,name=name,checkName=k.itemSuffix==0,owner=owner(),cost=e.amount,
    target=target,state="delivery",estimate=e.deposit or 0,recovered=true}
end
local postponed,focus={},nil
function F.resetSales()
  postponed={} focus=nil F.salePage=1 F.salesOnly=false F.deferSell=false post=nil offered=nil
end
function F.pickSale(id)
  if F.running or F.busy() or not F.open or F.mail then return end
  focus=id postponed[id]=nil post=nil offered=nil
  F.salesOnly=true F.deferSell=false F.salePage=1
  F.status="Auswahl geändert · Verkauf prüfen"
  F.draw()
end
function F.later(id)
  focus=nil F.salePage=1
  if id then postponed[id]=true end
  post=nil offered=nil
end
-- Show extra bag gear only as a diagnostic. It never becomes an order.
-- Suppress the base ID if an existing purchase already explains it.
local function addUntracked(overview,index)
  if not index then return end
  local known={}
  for _,row in ipairs(overview) do
    local id=tonumber((tostring(row.id):match("^%d+")))
    if id then known[id]=true end
  end
  for id,slots in pairs(index) do
    if not known[id] then
      for _,entry in ipairs(slots) do
        local x=entry.x
        if x.quality==2 and not x.isBound and x.stackCount==1 then
          local base,_,_,_,_,_,_,_,slot,_,_,class=C_Item.GetItemInfo(id)
          if (class==2 or class==4) and slot and slot~="" then
            local name=(x.hyperlink and x.hyperlink:match("%[(.-)%]")) or x.itemName or base
            overview[#overview+1]={id=id.."@"..entry.bag..":"..entry.slot,name=name or ("Item "..id),
              cost="-",price="-",rank=4,msg="Im Beutel · kein offener Kauf in diesem Markt"}
          end
        end
      end
    end
  end
end
local function inspect(all)
  local index,first,firstGuid,firstSlot,reason
  local lines,ids,overview={},{},{}
  for id in pairs(F.market.orders) do ids[#ids+1]=id end
  table.sort(ids,function(a,b) return tostring(a)<tostring(b) end)
  local function add(o,msg,canSelect)
    if not all then return end
    local name=o.name or F.name(o.id)
    local price=validTarget(o.target) and F.money(o.target) or "fehlt"
    local row={id=o.id,name=name,price=price,msg=msg,cost=F.money(o.cost),canSelect=canSelect,
      rank=o.state=="listed" and 3 or 2}
    overview[#overview+1]=row
  end
  for _,id in ipairs(ids) do
    local o=F.market.orders[id]
    local msg,canSelect
    if not tracked(o) then
      msg=o.owner~=owner() and "Kauf auf anderem Charakter" or "Handelsbuch prüfen"
    elseif not plan(o) then
      msg="Kein eindeutiger Planpreis im Journal"
      reason=reason or ((o.name or F.name(id)).." · "..msg)
    elseif o.state=="listed" then msg="Bereits eingestellt · AH oder Post prüfen"
    elseif o.state=="delivery" then
      index=index or bags()
      local loc,guid,where=bagItem(o,index)
      canSelect=loc~=nil
      if postponed[id] then msg="Zurückgestellt · oben Verkaufen wählen"
      elseif loc then
        msg=o.guid and "Im Beutel" or "Im Beutel · Zuordnung bestätigen"
        if not first or id==focus then first,firstGuid,firstSlot=o,guid,where end
        if not all and (not focus or focus==id) then return first,firstGuid,firstSlot end
      else msg=guid end
      reason=reason or (o.name.." · "..msg)
    else msg="Unbekannter Auftragsstatus" end
    add(o,msg,canSelect)
  end
  local legacy={}
  for id,p in pairs(F.market.ledger) do
    if p.qty>0 and not F.market.orders[id] then legacy[#legacy+1]=id end
  end
  table.sort(legacy,function(a,b) return tostring(a)<tostring(b) end)
  for _,id in ipairs(legacy) do
    local o=recoverOrder(id)
    local msg,canSelect
    if o then
      index=index or bags()
      local loc,guid,where=bagItem(o,index)
      canSelect=loc~=nil
      if postponed[id] then msg="Zurückgestellt"
      elseif loc then
        msg="Alter Kauf · Zuordnung bestätigen"
        if not first or id==focus then first,firstGuid,firstSlot=o,guid,where end
        if not all and (not focus or focus==id) then return first,firstGuid,firstSlot end
      else msg="Alter Kauf · "..tostring(guid) end
    else
      msg="Buchung ohne eindeutigen Planpreis · nicht automatisch einstellbar"
    end
    reason=reason or (F.name(id).." · "..msg)
    add(o or {id=id,name=F.name(id),cost=F.market.ledger[id].cost},msg,canSelect)
  end
  if not first and not reason then
    for name,m in pairs(ForeverFlipDB.markets) do
      if m~=F.market then
        for _,o in pairs(m.orders or {}) do
          if o.owner==owner() and o.state=="delivery" then
            reason="Offener Kauf in "..name.." · Markt prüfen"
            break
          end
        end
      end
    end
  end
  if not first and not reason and ids[1] then
    local o=F.market.orders[ids[1]]
    reason=o.owner~=owner() and "Kauf auf anderem Charakter" or
      (o.state=="listed" and "Bereits eingestellt · AH oder Post prüfen" or "Handelsbuch prüfen")
  end
  if all then
    if F.salesOnly then addUntracked(overview,index or bags()) end
    for _,row in ipairs(overview) do if first and first.id==row.id then row.rank=1 end end
    table.sort(overview,function(a,b)
      if a.rank~=b.rank then return a.rank<b.rank end
      return tostring(a.id)<tostring(b.id)
    end)
    for _,row in ipairs(overview) do
      lines[#lines+1]=row.name.." ["..row.id.."] · Planpreis "..row.price.." · "..row.msg
    end
  end
  return first,firstGuid,firstSlot,reason,lines,overview
end
function F.hasSale()
  if F.deferSell or pending or blocked then return false end
  local ok,o=pcall(inspect,false)
  return ok and o~=nil
end
function F.saleInfo()
  local ok,result,_,_,reason,lines,overview=pcall(inspect,true)
  if not ok then return {"Verkauf · "..F.marketName,"Beutelprüfung fehlgeschlagen · "..tostring(result)} end
  table.insert(lines,1,"Verkauf · "..F.marketName..(F.deferSell and " · pausiert, oben Verkaufen wählen" or ""))
  if #lines==1 then lines[2]=reason or "Kein offener Kauf · Handelsbuch und Markt prüfen"
  elseif reason and reason:find("Offener Kauf in ",1,true)==1 then lines[#lines+1]=reason end
  return lines,overview
end
local function finishPickup(a)
  local loc,guid=bagItem(a.o)
  if not loc then return end
  pending=nil
  if a.kind=="expired" and a.dep>0 then F.record(a.market,a.id,0,a.dep,"fee") end
  a.o.guid=guid a.o.state="delivery"
  say("Im Beutel · im AH den Verkauf prüfen.")
end
function F.expirePending()
  for id,a in pairs(lateBuys) do
    local p=a.market.ledger[a.id]
    if a.expires<clock() or a.market.orders[a.id] or (p and p.qty>0) then lateBuys[id]=nil end
  end
  if reconcileManual then pcall(reconcileManual) end
  if pending and (pending.kind=="pickup" or pending.kind=="expired") and clock()>=(pending.retryAt or 0) then
    pending.retryAt=clock()+0.25
    pcall(finishPickup,pending)
  end
  if pending and pending.untilTime<clock() then
    local p=pending
    if p.kind=="buy" then
      -- A timeout is not a rejected purchase. Retain the exact receipt
      -- context briefly, without resending the bid or adding a booking.
      p.expires=clock()+120
      p.results=nil
      lateBuys[p.auction]=p
    end
    pending=nil post=nil offered=nil
    if p.kind=="confirm" and F.open and AH.CancelSell then pcall(AH.CancelSell) end
    if F.streaming then F.stop("Keine Bestätigung · Scan beendet.") end
    blocked="Antwort fehlt. Bitte Inventar, AH und Handelsbuch prüfen."
    if p.kind=="buy" then p.timeoutMessage=blocked end
    say(blocked)
  end
end
local function postQuote(o)
  local loc,guid,where=bagItem(o)
  if not loc then return nil,guid end
  if not tracked(o) or o.state~="delivery" then return nil,"Stück nicht eindeutig im Beutel." end
  if not AH.IsSellItemValid(loc,false) or (AH.GetAvailablePostCount(loc) or 0)<1 then return nil,"Verkauf aktuell gesperrt." end
  if not AH.HasFullItemSearchResults(o.key) then return nil,"Vergleich unvollständig." end
  local price=o.target
  local competitor
  local tick=AH.SupportsCopperValues and not AH.SupportsCopperValues() and 100 or 1
  if type(price)~="number" or price<100 or price%tick~=0 then return nil,"Alter Planpreis fehlt oder ist nicht exakt einstellbar." end
  for i=1,AH.GetNumItemSearchResults(o.key) do
    local r=AH.GetItemSearchResultInfo(o.key,i)
    if not r or not r.itemKey or F.keyID(r.itemKey)~=o.id or r.containsOwnerItem or r.containsAccountItem then
      return nil,"Eigene oder unklare Auktion. Im AH prüfen."
    end
    if r.buyoutAmount and r.buyoutAmount>0 then competitor=math.min(competitor or math.huge,r.buyoutAmount) end
  end
  local dep=AH.CalculateItemDeposit(loc,2,1)
  if not dep or dep<0 or dep>GetMoney() then return nil,"Kaution nicht verfügbar." end
  local s=F.stats(o.id)
  local losses=s and s.open and s.open.fees or 0
  local net=math.floor(price*(100-F.cut)/100)-o.cost-dep-losses
  local warning
  if competitor and competitor<price then warning="Konkurrenz "..F.money(competitor).." günstiger"
  elseif net<F.cfg.profit or net*100<o.cost*F.cfg.roi then warning="Unter aktuellem Gewinnlimit" end
  return {kind="post",o=o,id=o.id,name=o.name,price=price,dep=dep,net=net,guid=guid,
    where=where,loc=loc,at=clock(),warning=warning,competitor=competitor}

end
function F.preparePost(o)
  local msg
  post,msg=postQuote(o)
  return msg or "Verkauf geprüft · 8 Stunden"
end
local function inbox()
  if not GetInboxNumItems or not GetInboxInvoiceInfo then return end
  local hits={}
  for i=1,GetInboxNumItems() do
    local _,_,_,subject,money,cod,_,n,_,_,_,reply=GetInboxHeaderInfo(i)
    if subject and (cod or 0)==0 and not reply then
      local kind,name,_,bid,buy,deposit,cut,_,_,_,count=GetInboxInvoiceInfo(i)
      local link=n==1 and GetInboxItemLink(i,1)
      for id,o in pairs(F.market.orders) do
        if tracked(o) then
          local a={o=o,id=id,name=o.name,index=i,subject=subject}
          if link and (money or 0)==0 and tonumber(link:match("item:(%d+)"))==o.key.itemID
            and link:match("%[(.-)%]")==o.name then
            if o.state=="delivery" and not o.guid and
              (((kind=="buyer" or kind=="winner") and (bid==o.cost or buy==o.cost))
               or (not kind and AUCTION_WON_MAIL_SUBJECT and subject==AUCTION_WON_MAIL_SUBJECT:format(o.name))) then
              a.kind="pickup" a.link=link
              a.verifiedInvoice=(kind=="buyer" or kind=="winner") and (bid==o.cost or buy==o.cost)
            elseif o.state=="listed" and AUCTION_EXPIRED_MAIL_SUBJECT
              and subject==AUCTION_EXPIRED_MAIL_SUBJECT:format(o.name) then
              a.kind="expired" a.link=link a.dep=o.deposit
            end
          elseif o.state=="listed" and kind=="seller" and name==o.name and (count==nil or count==1)
            and (money or 0)>0 and not link and deposit==o.deposit and cut and cut>=0
            and (bid==o.listed or buy==o.listed) and money==o.listed+deposit-cut then
            a.kind="collect" a.money=money a.price=money-deposit
          end
          if a.kind then hits[#hits+1]=a end
        end
      end
    end
  end
  local uniqueHits={}
  for _,a in ipairs(hits) do
    local unique=true
    for _,b in ipairs(hits) do
      if a~=b and (a.id==b.id or a.index==b.index) then unique=false break end
    end
    if unique then uniqueHits[#uniqueHits+1]=a end
  end
  return uniqueHits[1],#uniqueHits,uniqueHits,hits
end

-- Observe native mailbox activity without calling a protected mail action.
-- Arm only for the exact confirmed purchase invoice and only for a newly
-- arrived unique bag GUID. Mail/bag events can occur in either order.
local function mailLinkID(link)
  return type(link)=="string" and (link:match("|H(item:[^|]+)|h") or link:match("^(item:[^|]+)")) or nil
end
local function rememberManualMail()
  if not manualMail or not F.mail or manualMail.market~=F.market or manualMail.owner~=owner() then return end
  local _,_,unique,raw=inbox()
  if not unique then return end -- inbox may not yet be populated
  local present,counts={},{}
  for _,a in ipairs(raw) do
    if a.kind=="pickup" or a.kind=="expired" then
      present[a.id]=true counts[a.id]=(counts[a.id] or 0)+1
    end
  end
  for id,n in pairs(counts) do
    if n>1 then manualMail.ambiguous[id]=true end
  end
  for _,a in ipairs(unique) do
    local expired=a.kind=="expired" and type(a.dep)=="number" and a.dep>=0
    if (expired or a.verifiedInvoice) and not manualMail.ambiguous[a.id] then
      manualMail.claims[a.id]={order=a.o,link=a.link,expired=expired,deposit=a.dep,posted=a.o.posted}
    end
  end
  manualMail.present=present
end
local function beginManualMail()
  manualMail=nil
  local index=bags()
  if not index or not owner() then return end
  local before,unknown={},{}
  for itemID,entries in pairs(index) do
    for _,entry in ipairs(entries) do
      local loc=ItemLocation:CreateFromBagAndSlot(entry.bag,entry.slot)
      local guid=C_Item.GetItemGUID(loc)
      if guid and guid~="" then before[guid]=true else unknown[itemID]=true end
    end
  end
  manualMail={market=F.market,owner=owner(),before=before,unknown=unknown,
    claims={},present={},ambiguous={},nextCheck=0}
  rememberManualMail()
end
reconcileManual=function(force)
  local m=manualMail
  if not m then return end
  local now=clock()
  if m.market~=F.market or m.owner~=owner() or (m.expires and now>m.expires) then manualMail=nil return end
  if pending or (not force and now<(m.nextCheck or 0)) then return end
  m.nextCheck=now+0.35
  local index,accepted
  for id,claim in pairs(m.claims) do
    local o=claim.order
    local eligible=claim.expired and o.state=="listed" and o.posted==claim.posted and o.deposit==claim.deposit
      or not claim.expired and not o.guid and o.state=="delivery"
    if not eligible or not tracked(o) then
      m.claims[id]=nil
    elseif not m.present[id] and not m.ambiguous[id] and not m.unknown[o.key.itemID] then
      index=index or bags()
      if index then
        local loc,guid,_,weak,link=bagItem(o,index)
        local exactLink=mailLinkID(link)
        local sameLink=exactLink and exactLink==mailLinkID(claim.link)
        if loc and not m.before[guid] and (sameLink or (not weak and not claim.expired)) then
          -- A GUID can belong to exactly one order. Name-only evidence
          -- from a missing/reordered mail attachment is never sufficient.
          local already=false
          for _,other in pairs(F.market.orders) do if other~=o and other.guid==guid then already=true break end end
          if not already then
            if claim.expired then
              if claim.deposit>0 then
                local booked=F.record(m.market,id,0,claim.deposit,"fee")
                if not booked then return end
              end
              o.state="delivery"
            end
            o.guid=guid m.before[guid]=true m.claims[id]=nil
            accepted=(accepted or 0)+1
          end
        end
      end
    end
  end
  if accepted then
    F.status=("%d manuell abgeholte Flips erkannt · Planpreise gespeichert."):format(accepted)
    if F.window:IsShown() then F.draw() end
  end
end
local function matchingAuction(r)
  local v=r.item
  if F.held(v.id) or not r.auctionID or not AH.HasFullItemSearchResults(v.key) then return end
  local info=AH.GetItemKeyInfo(v.key,false)
  if not info or info.quality~=2 or info.isCommodity or ((v.key.itemSuffix or 0)==0 and not v.checkName) then return end
  local new=F.checkGear(v)
  return new.deal and new.auctionID==r.auctionID and new.deal.cost==r.deal.cost and
    new.deal.target==r.deal.target and new.deal.qty==1
end
local function action(tab)
  if InCombatLockdown() then return {kind="wait",msg="Im Kampf pausiert"} end
  if pending then
    if pending.kind=="confirm" and F.open then return pending end
    return {kind="wait",msg="Warte auf Bestätigung …",name=pending.name}
  end
  if blocked then return {kind="reset",msg="Hinweis schließen",hint=blocked} end
  if F.running then
    -- While other keys are checked, only a fully verified, current quote
    -- may be bought. All other actions wait for the scan to finish.
    local r=F.results[F.selected]
    if not F.streaming or tab~="deals" or F.mail or not F.open or not r or not r.deal or
      r.pending or r.stale or not r.auctionID or r.dismissed or F.held(F.selected)
      or GetServerTime()-r.time>=25 or GetServerTime()-r.item.seen>300 then
      return {kind="wait",msg="Preise werden geprüft …"}
    end
  end
  if F.mail then
    local a,n=inbox()
    if a then a.remaining=n return a end
    return {kind="wait",msg="Keine eindeutige Flip-Post",hint="Bei Bedarf direkt im Briefkasten abholen."}
  end
  if not F.open then return {kind="wait",msg="Auktionshaus öffnen"} end
  if tab~="deals" then return {kind="back",msg="Zum Handel"} end
  if not F.running and post and tracked(post.o) and post.o.state=="delivery" and clock()-post.at<30 then return post end
  local o,guid,where,reason
  if not F.running and not F.deferSell then o,guid,where,reason=inspect() end
  if o then
    return {kind=o.recovered and "recover" or "prepare",o=o,id=o.id,guid=guid,where=where,name=o.name,target=o.target,
      msg=o.recovered and "Alten Kauf zuordnen" or o.guid and "Verkauf prüfen" or "Beutelstück zuordnen und prüfen",
      hint=not o.guid and ("Planpreis "..F.money(o.target).." · Nur bestätigen, wenn dies dein gekauftes Stück ist.") or nil}
  end
  if F.salesOnly then
    if F.cfg.easy then
      return {kind="scan",msg="Zur Deal-Suche",hint=reason or "Kein Stück verkaufsbereit"}
    end
    return {kind="wait",msg="Kein Stück verkaufsbereit",hint=reason or "Kein offener Kauf · Handelsbuch und Markt prüfen"}
  end
  local r=F.results[F.selected]
  if not r or r.dismissed or not r.deal or F.held(F.selected) then return {kind="scan",msg="Grüne Ausrüstung scannen",hint=reason} end
  local v,d=r.item,r.deal
  if GetServerTime()-v.seen>300 then return {kind="scan",msg="Markt neu scannen"} end
  if F.funds()<d.cost+2*d.dep then return {kind="wait",msg="Zu wenig freies Gold"} end
  if r.pending or r.stale or not r.auctionID or GetServerTime()-r.time>=25 then
    return {kind="refresh",msg="Kaufpreis prüfen",id=v.id,name=v.name}
  end
  if lateBuys[r.auctionID] then return {kind="wait",msg="Kauf unklar · bitte Post prüfen"} end
  return {kind="buy",r=r,auction=r.auctionID,id=v.id,name=v.name,price=d.cost,target=d.target}
end
local function token(a)
  local t={a.kind,F.marketName,a.id or "",a.name or "",a.price or 0,a.target or 0,a.auction or 0,
    a.dep or 0,a.guid or "",a.where or "",a.index or 0,a.money or 0,a.subject or "",a.link or "",a.competitor or 0,a.warning or ""}
  return table.concat(t,"/")
end
local function resolve(tab)
  local ok,a=pcall(action,tab)
  if ok then return a end
  return {kind="wait",msg="Schnittstelle prüfen",hint=tostring(a)}
end
function F.offer(tab)
  local a=resolve(tab)
  local code=token(a)
  if code~=offered then readyAt=clock()+0.65 offered=code end
  local money=F.coins
  local label=a.msg
  if a.kind=="buy" then label="1 × kaufen für "..money(a.price)
  elseif a.kind=="post" or a.kind=="confirm" then
    label=(a.kind=="confirm" and "Bestätigen · " or "8 h einstellen · ")..money(a.price)
    a.hint="Plan "..money(a.o.target).." · Kaution "..money(a.dep).." · Erwartet "..money(a.net)..(a.warning and " · "..a.warning or "")
  elseif a.kind=="pickup" then label="Gegenstand abholen"
  elseif a.kind=="expired" then label="Zurücknehmen · Verlust "..money(a.dep)
  elseif a.kind=="collect" then label="Erlös abholen · netto "..money(a.price) end
  local available=a.kind~="wait" and clock()>=readyAt
  if (a.kind=="buy" or a.kind=="post" or a.kind=="confirm") and not AH.IsThrottledMessageSystemReady() then
    available=false
    a.hint="AH beschäftigt · bitte warten"
  end
  if lastClick and clock()-lastClick<0.7 then available=false end
  return label,a,available
end
local function begin(a)
  a.market=F.market
  a.untilTime=clock()+12
  pending=a offered=nil
end
local function execute(tab)
  local a=resolve(tab)
  if token(a)~=offered or clock()<readyAt or (lastClick and clock()-lastClick<0.7) then return end
  if a.kind=="wait" then return end
  lastClick=clock()
  if a.kind=="reset" then blocked=nil post=nil F.results={} F.selected=nil F.clearBuys()
  elseif a.kind=="back" then F.showDeals()
  elseif a.kind=="scan" then
    if F.salesOnly then F.deferSell=true end
    F.gear()
  elseif a.kind=="refresh" then F.start(a.id)
  elseif a.kind=="recover" then
    -- User confirms that this exact, unique bag item is the old purchase.
    -- Do not synthesize a trade or change its cost/target.
    if F.market.orders[a.id] then return end
    a.o.guid=a.guid a.o.recovered=nil
    F.market.orders[a.id]=a.o
    post=nil F.start(a.id,a.o)
  elseif a.kind=="prepare" then a.o.guid=a.guid post=nil F.start(a.id,a.o)
  elseif a.kind=="buy" then
    F.yieldForBuy()
    if not AH.IsThrottledMessageSystemReady() then F.status="AH beschäftigt." return end
    if lateBuys[a.auction] then F.status="Kauf noch unklar · bitte Post prüfen." return end
    if not matchingAuction(a.r) then
      a.r.stale=true F.status="Angebot geändert · erneut prüfen."
      if F.purchased>0 then F.start(a.id,nil,true) end
      return
    end
    a.quote=F.quote(a.r) a.owner=owner()
    local link=a.r.link
    if link and tonumber(link:match("item:(%d+)"))==a.r.item.key.itemID then
      a.name=link:match("%[(.-)%]") or a.name
    end
    if not a.owner then return end
    a.results=F.results
    begin(a)
    AH.PlaceBid(a.auction,a.price)
  elseif a.kind=="post" or a.kind=="confirm" then
    if not AH.IsThrottledMessageSystemReady() then F.status="AH beschäftigt." return end
    local checked,why=postQuote(a.o)
    if checked then checked.kind=a.kind end
    if not checked or token(checked)~=token(a) then
      if a.kind=="confirm" and AH.CancelSell then AH.CancelSell() end
      pending=nil post=nil F.status=why or "Verkaufsdaten geändert. Erneut prüfen." return
    end
    local confirm=a.kind=="confirm"
    a.kind="posting" begin(a)
    if confirm then AH.ConfirmPostItem(checked.loc,2,1,nil,a.price)
    else
      local warning=AH.PostItem(checked.loc,2,1,nil,a.price)
      if warning and pending==a then a.loc=checked.loc a.kind="confirm" a.untilTime=clock()+25 end
    end
  elseif a.kind=="collect" then
    a.before=GetMoney() begin(a) TakeInboxMoney(a.index)
  elseif a.kind=="pickup" or a.kind=="expired" then
    local index=bags()
    if not index or bagItem(a.o,index,true) then blocked="Beutel nicht eindeutig. Post manuell prüfen." return end
    begin(a) TakeInboxItem(a.index,1)
  end
end
function F.press(tab)
  local ok,err=pcall(execute,tab)
  if not ok then
    pending=nil post=nil offered=nil
    if F.streaming then F.stop("Scan beendet.") end
    blocked="Aktion unklar · bitte vor erneutem Versuch prüfen." F.say(tostring(err))
  end
  F.draw()
end
function F.tradeEvent(ev,arg)
  if ev=="MAIL_SHOW" then
    for _,o in pairs(F.market.orders) do plan(o) end
    F.autoPaused=true F.mail=true F.results={} F.showDeals() F.status="Briefkasten · nur eigene Flips"
    pcall(beginManualMail)
    F.window:Show() F.draw() return true
  elseif ev=="MAIL_CLOSED" then
    if manualMail then manualMail.expires=clock()+10 end
    F.mail=false offered=nil F.window:Hide()
    pcall(reconcileManual,true)
    return true
  end
  if ev=="MAIL_INBOX_UPDATE" then
    pcall(rememberManualMail)
    pcall(reconcileManual,true)
  end
  local a=pending
  if ev=="AUCTION_HOUSE_PURCHASE_COMPLETED" then
    local late=lateBuys[arg]
    if late then
      lateBuys[arg]=nil
      local p=late.market.ledger[late.id]
      if late.expires<clock() or late.market.orders[late.id] or (p and p.qty>0) then return true end
      if not pending and F.market==late.market and blocked==late.timeoutMessage then blocked=nil end
      a=late
    end
    if a and a.kind=="buy" and arg==a.auction then
      local m,v=a.market,a.r.item
      if pending==a then pending=nil end
      m.names=m.names or {} m.names[a.id]=a.name
      local gain,err=F.record(m,a.id,1,a.price,false,a.quote)
      if not gain then blocked=err else
        m.journal[#m.journal].name=a.name
        m.journal[#m.journal].owner=a.owner
        m.orders[a.id]={id=a.id,key={itemID=v.key.itemID,itemLevel=v.key.itemLevel or 0,
          itemSuffix=v.key.itemSuffix or 0,battlePetSpeciesID=0},checkName=v.checkName,name=a.name,owner=a.owner,
          cost=a.price,target=a.target,estimate=a.r.deal.dep,state="delivery",auction=a.auction}
        say("Gekauft · "..a.name.." · "..F.money(a.price))
        -- A late receipt still belongs in the original market ledger.
        -- Never advance another session or a newly started scan.
        if F.open and F.market==m and a.results==F.results and not F.mail then
          F.results[a.id]=nil
          F.selected=nil F.page=1 F.deferSell=true
          F.purchased=(F.purchased or 0)+1
          F.spent=(F.spent or 0)+a.price
          F.continueBuys()
        end
      end
    end
  elseif ev=="AUCTION_HOUSE_POST_ERROR" and a and (a.kind=="posting" or a.kind=="confirm") then
    pending=nil post=nil blocked="Einstellen fehlgeschlagen · AH prüfen."
  elseif ev=="AUCTION_HOUSE_AUCTION_CREATED" and a and a.kind=="posting" and arg and arg>0 then
    pending=nil post=nil
    if AH.GetAuctionInfoByID then
      local ok,r=pcall(AH.GetAuctionInfoByID,arg)
      if ok and r and ((r.itemKey and F.keyID(r.itemKey)~=a.id)
        or (r.buyoutAmount and r.buyoutAmount~=a.price)) then
        blocked="Andere Auktion gemeldet. Bitte im AH prüfen." return true
      end
    end
    focus=nil F.salePage=1
    a.o.state="listed" a.o.listed=a.price a.o.deposit=a.dep a.o.posted=arg
    F.results={} F.selected=nil say("Auktion erstellt · "..a.name)
  elseif a and a.kind=="collect" and ev=="PLAYER_MONEY" then
    if GetMoney()-a.before==a.money then
      pending=nil
      local gain,err=F.record(a.market,a.id,1,a.price,true)
      if gain then say("Erlös gebucht · "..F.money(a.price)) else blocked=err end
    end
  elseif a and (a.kind=="expired" or a.kind=="pickup") and ev=="BAG_UPDATE_DELAYED" then
    pcall(finishPickup,a)
  elseif ev=="BAG_UPDATE_DELAYED" then
    pcall(reconcileManual,true)
  elseif ev~="MAIL_INBOX_UPDATE" then return false end
  if F.window:IsShown() then F.draw() end
  return true
end
function F.forgetPost() post=nil end
function F.cancelWarning()
  if pending and pending.kind=="confirm" then
    if F.open and AH.CancelSell then pcall(AH.CancelSell) end
    pending=nil post=nil
  end
  offered=nil
end
