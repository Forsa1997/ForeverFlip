local _,F=...
local AH=C_AuctionHouse
local pending,post,blocked,offered,readyAt,lastClick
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
function F.expirePending()
  if pending and pending.untilTime<clock() then
    local p=pending
    pending=nil post=nil offered=nil
    if p.kind=="confirm" and F.open and AH.CancelSell then pcall(AH.CancelSell) end
    if F.streaming then F.stop("Keine Bestätigung · Scan beendet.") end
    blocked="Antwort fehlt. Bitte Inventar, AH und Handelsbuch prüfen."
    say(blocked)
  end
end
local function bagItem(o)
  if not C_Container or not ItemLocation then return end
  local found,guid
  for bag=0,(NUM_BAG_SLOTS or 4) do
    for slot=1,C_Container.GetContainerNumSlots(bag) do
      local x=C_Container.GetContainerItemInfo(bag,slot)
      if x and x.itemID==o.key.itemID then
        local loc=ItemLocation:CreateFromBagAndSlot(bag,slot)
        local k=AH.GetItemKeyFromItem(loc)
        if not k then return nil end
        if F.keyID(k)==o.id then
          if o.checkName and not F.linkMatches(o,x.hyperlink) then return nil end
          if found or x.isLocked or x.isBound or x.quality~=2 or x.stackCount~=1 then return nil end
          found=loc guid=C_Item.GetItemGUID(loc)
        end
      end
    end
  end
  if found and guid and (o.state=="listed" or not o.guid or guid==o.guid) then return found,guid end
end
local function bagOrder()
  for _,o in pairs(F.market.orders) do
    if tracked(o) and o.state=="delivery" then
      local loc,guid=bagItem(o)
      if loc then return o,guid end
    end
  end
end
local function postQuote(o)
  local loc,guid=bagItem(o)
  if not loc or not tracked(o) or o.state~="delivery" then return nil,"Stück nicht eindeutig im Beutel." end
  if not AH.IsSellItemValid(loc,false) or AH.GetAvailablePostCount(loc)<1 then return nil,"Verkauf aktuell gesperrt." end
  if not AH.HasFullItemSearchResults(o.key) then return nil,"Vergleich unvollständig." end
  local price=o.target
  local tick=AH.SupportsCopperValues and not AH.SupportsCopperValues() and 100 or 1
  for i=1,AH.GetNumItemSearchResults(o.key) do
    local r=AH.GetItemSearchResultInfo(o.key,i)
    if not r or not r.itemKey or F.keyID(r.itemKey)~=o.id or r.containsOwnerItem or r.containsAccountItem then
      return nil,"Eigene oder unklare Auktion. Im AH prüfen."
    end
    if r.buyoutAmount and r.buyoutAmount>0 then price=math.min(price,r.buyoutAmount-tick) end
  end
  local dep=AH.CalculateItemDeposit(loc,2,1)
  if not dep or dep<0 or dep>GetMoney() then return nil,"Kaution nicht verfügbar." end
  local s=F.stats(o.id)
  local losses=s and s.open and s.open.fees or 0
  local net=math.floor(price*(100-F.cut)/100)-o.cost-dep-losses
  if price<100 or net<F.cfg.profit or net*100<o.cost*F.cfg.roi then
    return nil,"Preis zu niedrig. Später prüfen oder selbst einstellen."
  end
  return {kind="post",o=o,id=o.id,name=o.name,price=price,dep=dep,net=net,guid=guid,loc=loc,at=clock()}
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
  for _,a in ipairs(hits) do
    local unique=true
    for _,b in ipairs(hits) do
      if a~=b and (a.id==b.id or a.index==b.index) then unique=false break end
    end
    if unique then return a end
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
    return inbox() or {kind="wait",msg="Keine eindeutige Flip-Post",hint="Bei Bedarf direkt im Briefkasten abholen."}
  end
  if not F.open then return {kind="wait",msg="Auktionshaus öffnen"} end
  if tab~="deals" then return {kind="back",msg="Zum Handel"} end
  if not F.running and post and tracked(post.o) and post.o.state=="delivery" and clock()-post.at<30 then return post end
  local o,guid
  if not F.running and not F.deferSell then o,guid=bagOrder() end
  if o then
    return {kind="prepare",o=o,id=o.id,guid=guid,name=o.name,
      msg=o.guid and "Verkauf prüfen" or "Beutelstück zuordnen und prüfen",
      hint=not o.guid and "Nur bestätigen, wenn dies dein manuell abgeholtes Stück ist." or nil}
  end
  local r=F.results[F.selected]
  if not r or r.dismissed or not r.deal or F.held(F.selected) then return {kind="scan",msg="Grüne Ausrüstung scannen"} end
  local v,d=r.item,r.deal
  if GetServerTime()-v.seen>300 then return {kind="scan",msg="Markt neu scannen"} end
  if F.funds()<d.cost+2*d.dep then return {kind="wait",msg="Zu wenig freies Gold"} end
  if r.pending or r.stale or not r.auctionID or GetServerTime()-r.time>=25 then
    return {kind="refresh",msg="Kaufpreis prüfen",id=v.id,name=v.name}
  end
  return {kind="buy",r=r,auction=r.auctionID,id=v.id,name=v.name,price=d.cost,target=d.target}
end
local function token(a)
  local t={a.kind,F.marketName,a.id or "",a.name or "",a.price or 0,a.target or 0,a.auction or 0,
    a.dep or 0,a.guid or "",a.index or 0,a.money or 0,a.subject or "",a.link or ""}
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
    a.hint="Kaution "..money(a.dep).."   ·   Erwartet +"..money(a.net)
  elseif a.kind=="pickup" then label="Gegenstand abholen"
  elseif a.kind=="expired" then label="Zurücknehmen · Verlust "..money(a.dep)
  elseif a.kind=="collect" then label="Erlös abholen · netto "..money(a.price) end
  local available=a.kind~="wait" and clock()>=readyAt
  if F.streaming and a.kind=="buy" and not AH.IsThrottledMessageSystemReady() then available=false end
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
  elseif a.kind=="scan" then F.gear()
  elseif a.kind=="refresh" then F.start(a.id)
  elseif a.kind=="prepare" then a.o.guid=a.guid post=nil F.start(a.id,a.o)
  elseif a.kind=="buy" then
    F.yieldForBuy()
    if not AH.IsThrottledMessageSystemReady() then F.status="AH beschäftigt." return end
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
    local checked=postQuote(a.o)
    if checked then checked.kind=a.kind end
    if not checked or token(checked)~=token(a) then
      if a.kind=="confirm" and AH.CancelSell then AH.CancelSell() end
      pending=nil post=nil F.status="Verkaufsdaten geändert. Erneut prüfen." return
    end
    local confirm=a.kind=="confirm"
    a.kind="posting" begin(a)
    if confirm then AH.ConfirmPostItem(a.loc,2,1,nil,a.price)
    else
      local warning=AH.PostItem(checked.loc,2,1,nil,a.price)
      if warning and pending==a then a.loc=checked.loc a.kind="confirm" a.untilTime=clock()+25 end
    end
  elseif a.kind=="collect" then
    a.before=GetMoney() begin(a) TakeInboxMoney(a.index)
  elseif a.kind=="pickup" or a.kind=="expired" then
    if bagItem(a.o) then blocked="Identisches Stück im Beutel. Post manuell prüfen." return end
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
    F.mail=true F.results={} F.showDeals() F.status="Briefkasten · nur eigene Flips"
    F.window:Show() F.draw() return true
  elseif ev=="MAIL_CLOSED" then
    F.mail=false offered=nil F.window:Hide() return true
  end
  local a=pending
  if ev=="AUCTION_HOUSE_PURCHASE_COMPLETED" then
    if a and a.kind=="buy" and arg==a.auction then
      local m,v=a.market,a.r.item
      pending=nil
      m.names=m.names or {} m.names[a.id]=a.name
      local gain,err=F.record(m,a.id,1,a.price,false,a.quote)
      if not gain then blocked=err else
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
    a.o.state="listed" a.o.listed=a.price a.o.deposit=a.dep a.o.posted=arg
    F.results={} F.selected=nil say("Auktion erstellt · "..a.name)
  elseif a and a.kind=="collect" and ev=="PLAYER_MONEY" then
    if GetMoney()-a.before==a.money then
      pending=nil
      local gain,err=F.record(a.market,a.id,1,a.price,true)
      if gain then say("Erlös gebucht · "..F.money(a.price)) else blocked=err end
    end
  elseif a and (a.kind=="expired" or a.kind=="pickup") and ev=="BAG_UPDATE_DELAYED" then
    local loc,guid=bagItem(a.o)
    if loc then
      pending=nil
      if a.kind=="expired" and a.dep>0 then F.record(a.market,a.id,0,a.dep,"fee") end
      a.o.guid=guid a.o.state="delivery"
      say("Im Beutel · im AH den Verkauf prüfen.")
    end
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
