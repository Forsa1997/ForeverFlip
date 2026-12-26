local addon, F = ...
local AH=C_AuctionHouse
local frame=CreateFrame("Frame")
local job, lastSend, nextTick = nil,-100,0
F.results={}
F.status="Öffne das Auktionshaus."
F.running=false
function F.clearBuys()
  F.purchased,F.spent=0,0
end
F.clearBuys()
function F.say(text) print("|cff6fe0c0ForeverFlip|r  "..text) end
function F.name(id)
  if type(id)=="string" then
    local r=F.results[id]
    return (r and r.item and r.item.name) or (F.market.names and F.market.names[id]) or id
  end
  return (C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(id)) or ("Item "..id)
end
local function guessNeutral()
  if not C_Map then return false end
  local m=C_Map.GetBestMapForUnit("player")
  for i=1,6 do
    if not m or m==0 then break end
    if m==1434 or m==1446 or m==1452 then return true end
    local info=C_Map.GetMapInfo(m)
    m=info and info.parentMapID
  end
  return false
end
local function selectMarket(neutral)
  local faction=UnitFactionGroup("player") or "?"
  F.neutral=neutral
  F.cut=neutral and 15 or 5
  local key=GetRealmName().."/"..(neutral and "Blackwater" or faction)
  F.marketName=key
  local db=ForeverFlipDB
  db.markets[key]=db.markets[key] or {history={},ledger={}}
  F.market=db.markets[key]
  F.market.orders=F.market.orders or {}
  F.greens=true
  F.clearBuys()
  F.results={} F.diag=nil
  F.selected=nil
end
local function stop(msg)
  F.status=msg
  job=nil
  F.running=false
  F.draw()
end
F.stop=stop
function F.switch()
  if F.busy() or F.mail then return end
  F.forgetPost()
  if F.running then stop("Gestoppt") end
  selectMarket(not F.neutral)
  F.status="Markt gewechselt. Bitte neu scannen."
  F.draw()
end
function F.diagnosis()
  local z=F.diag
  if not z then return {"Noch kein Scan in diesem Markt."} end
  return {
    ("AH-Zeilen %d   ·   Daten fehlen %d   ·   Ohne Zusatz %d   ·   Sonstige %d"):format(z.rows,z.missing,z.plain,z.skip),
    ("Varianten %d   ·   Profile %d   ·   Nur Nummer %d   ·   Über Limit %d"):format(z.gear or 0,z.profiles or 0,z.numeric,z.over or 0),
    ("Zauberstäbe %d   ·   Unpassende Klasse / Werte %d"):format(z.wands or 0,z.unsuitable or 0),
    ("Filter / Bestand %d   ·   Ohne Preisbasis %d   ·   Marge %d   ·   Kapital %d"):format(z.filters or 0,z.noRef or 0,z.margin or 0,z.funds or 0),
    ("Kandidaten %d   ·   Geprüft %d   ·   Verworfen %d   ·   Fehler %d   ·   Treffer %d"):format(z.candidates or 0,z.details or 0,z.rejected or 0,z.failed or 0,z.hits or 0),
    z.reason or ""
  }
end
local function advance(r)
  local id=job.list[job.i]
  r.time=GetServerTime()
  F.results[id]=r
  if job.diag then
    local z=job.diag
    z.details=z.details+1
    if r.deal then z.hits=z.hits+1
    else
      if r.failed then z.failed=z.failed+1 else z.rejected=z.rejected+1 end
      z.reason=r.why
    end
  end
  if r.failed then job.failed=job.failed+1 end
  job.i=job.i+1
  if job.i>#job.list then
    local msg=("Fertig · %d geprüft · %d übersprungen"):format(#job.list-job.failed,job.failed)
    if job.diag then
      local z=job.diag
      msg=("%d Treffer · %d Varianten · %d geprüft · /ff diagnose"):format(z.hits,z.gear,z.details)
    elseif #job.list==1 then msg=r.deal and "Preis aktualisiert" or r.why end
    local nextBuy=job.nextBuy
    stop(msg)
    if nextBuy and not r.deal then F.continueBuys() end
  else
    job.phase,job.pages,job.deadline="send",0,GetTime()+16
    F.draw()
  end
end
local function skip(reason)
  if job.sale then stop(reason) return end
  local id=job.list[job.i]
  advance({why=reason,failed=true,item=job.byID and job.byID[id]})
end

function F.gear()
  if F.busy() then return end
  if job then stop("Scan gestoppt.") return end
  if not F.open or InCombatLockdown() then stop("Auktionshaus außerhalb des Kampfes öffnen.") return end
  F.results={} F.selected=nil F.page=1
  F.clearBuys()
  F.diag={rows=0,skip=0,missing=0,plain=0,numeric=0}
  job={diag=F.diag,retry={},pass=0,browse=true,phase="send",deadline=GetTime()+16,pages=0,byID={},groups={},failed=0}
  F.running=true F.status= "Suche nach grüner Ausrüstung …" F.draw()
end
local function browseReceive()
  if not job or not job.browse or job.phase~="wait" then return end
  if not AH.HasFullBrowseResults() then
    job.phase="more"
    return
  end
  job.rows=AH.GetBrowseResults()
  if #job.rows==0 and not job.wide then
    job.wide=true job.phase="send" job.pages=0 job.deadline=GetTime()+16
    F.status="Keine AH-Zeilen · prüfe grüne Qualität ohne Klassenfilter" F.draw()
    return
  end
  job.diag.rows=#job.rows
  job.pos=1 job.phase="load" job.deadline=GetTime()+120
end
local function browsePump(now)
  if job.phase=="load" or job.phase=="collect" then
    if now<(job.delay or 0) then return end
    for i=job.pos,math.min(#job.rows,job.pos+199) do
      local row=job.rows[i]
      if job.phase=="load" then
        if row.itemKey then C_Item.GetItemInfo(row.itemKey.itemID) end
      else
        local why=F.collect(job,row)
        if why=="missing" and job.pass<3 then
          job.retry[#job.retry+1]=row
        elseif why=="ok" then
          if job.byID[F.keyID(row.itemKey)].suffix:sub(1,1)=="#" then job.diag.numeric=job.diag.numeric+1 end
        else job.diag[why]=job.diag[why]+1 end
      end
    end
    job.pos=job.pos+200
    if job.pos>#job.rows then
      if job.phase=="load" then
        job.phase="collect" job.pos=1 job.delay=now+1.5
        F.status="Vergleiche "..#job.rows.." Varianten …" F.draw()
      elseif #job.retry>0 then
        job.rows,job.retry,job.pos=job.retry,{},1
        job.pass=job.pass+1 job.delay=now+job.pass
        F.status=("Lade %d Gegenstände nach · %d/3"):format(#job.rows,job.pass) F.draw()
      else
        local list=F.shortlist(job)
        if #list==0 then stop("0 Treffer · "..job.diag.gear.." Varianten · /ff diagnose") return end
        job={diag=job.diag,list=list,byID=job.byID,phase="send",i=1,pages=0,failed=0,deadline=now+16}
        F.status="Prüfe Sofortkäufe …" F.draw()
      end
    end
    return
  end
  if job.phase=="wait" or now-lastSend<1 then return end
  if not AH.IsThrottledMessageSystemReady() then return end
  local more=job.phase=="more"
  job.phase="wait" job.deadline=now+15 lastSend=now
  job.pages=job.pages+1
  F.status="Grüne Ausrüstung".." · Seite "..job.pages F.draw()
  if more then
    if job.pages>250 then stop("Zu viele Seiten · Suche eingrenzen.") return end
    if AH.RequestMoreBrowseResults() then browseReceive() end
  else
    AH.SendBrowseQuery({searchString="",minLevel=0,maxLevel=0,
      sorts={{sortOrder=Enum.AuctionHouseSortOrder.Price,reverseSort=false}},
      filters= {Enum.AuctionHouseFilter.UncommonQuality},
      itemClassFilters=job.wide and {} or {{classID=2},{classID=4}}})
  end
end
local function gearReceive(key)
  if not key then return end
  local id=F.keyID(key)
  if not job then
    if F.results[id] and not F.results[id].dismissed and not F.held(id) then
      local v=F.results[id].item
      if v and AH.HasFullItemSearchResults(key) then
        local ok,r=pcall(F.checkGear,v)
        if ok then r.time=GetServerTime() F.results[id]=r else F.results[id].stale=true end
      else F.results[id].stale=true end
      F.draw()
    end
    return
  end
  if job.browse or job.phase~="wait" then return end
  if id~=job.list[job.i] then return end
  if not AH.HasFullItemSearchResults(key) then
    if job.pages>=30 then skip("Zu viele Seiten") else job.phase="more" end
    return
  end
  if job.sale then
    local ok,msg=pcall(F.preparePost,job.sale)
    stop(ok and msg or "Verkaufsprüfung fehlgeschlagen.")
    return
  end
  local ok,r=pcall(F.checkGear,job.byID[id])
  if ok then advance(r) else F.say(tostring(r)) skip("Fehler in den Ausrüstungsdaten") end
end
function F.start(id,sale,nextBuy)
  if F.busy() or job or not F.open or InCombatLockdown() then return end
  local item=sale or (F.results[id] and F.results[id].item)
  if not item then return end
  if not sale then F.results[id].stale=true end
  job={nextBuy=nextBuy,list={id},byID={[id]=item},sale=sale,i=1,phase="send",deadline=GetTime()+16,pages=0,failed=0}
  F.running=true
  F.status=sale and "Prüfe Verkaufspreis …" or "Prüfe aktuellen Sofortkauf …"
  F.draw()
end
local function pump(now)
  if not job then return end
  if InCombatLockdown() then stop("Kampf · Scan gestoppt") return end
  if job.browse then
    if now>job.deadline then stop("Ausrüstung · Zeitüberschreitung") else browsePump(now) end
    return
  end
  if now>job.deadline then skip("Zeitüberschreitung") return end
  if job.phase=="wait" or now-lastSend<1 then return end
  if AH.IsThrottledMessageSystemReady and not AH.IsThrottledMessageSystemReady() then return end
  local id=job.list[job.i]
  local item=job.byID and job.byID[id]
  local more=job.phase=="more"
  job.phase,job.deadline="wait",now+7
  lastSend=now
  F.status=("%d/%d · %s"):format(job.i,#job.list,item and item.name or F.name(id))
  if more then
    job.pages=job.pages+1
    F.status=F.status.." · Seite "..(job.pages+1)
  end
  F.draw()
  if more then
    if AH.RequestMoreItemSearchResults(item.key) then gearReceive(item.key) end
  else
    local key=item.key
    local sorts={{sortOrder=Enum.AuctionHouseSortOrder.Price,reverseSort=false}}
    AH.SendSearchQuery(key,sorts,true)
  end
end

frame:SetScript("OnUpdate",function()
  if not F.ready then return end
  local now=GetTime()
  if now<nextTick then return end
  nextTick=now+(job and 0.15 or 0.8)
  F.expirePending()
  if job then
    local ok,err=pcall(pump,now)
    if not ok then stop("AH-Fehler · siehe Chat") F.say(tostring(err)) end
  elseif F.window:IsShown() then F.draw() end
end)
local events={"ADDON_LOADED","PLAYER_LOGIN","AUCTION_HOUSE_SHOW","AUCTION_HOUSE_CLOSED",
  "ITEM_SEARCH_RESULTS_UPDATED","ITEM_SEARCH_RESULTS_ADDED","AUCTION_HOUSE_THROTTLED_MESSAGE_DROPPED",
  "AUCTION_HOUSE_BROWSE_RESULTS_UPDATED","AUCTION_HOUSE_BROWSE_RESULTS_ADDED","AUCTION_HOUSE_BROWSE_FAILURE",
  "AUCTION_HOUSE_PURCHASE_COMPLETED",
  "AUCTION_HOUSE_AUCTION_CREATED","AUCTION_HOUSE_POST_ERROR","MAIL_SHOW","MAIL_CLOSED","MAIL_INBOX_UPDATE","PLAYER_MONEY","BAG_UPDATE_DELAYED"}
for _,e in ipairs(events) do frame:RegisterEvent(e) end
frame:SetScript("OnEvent",function(_,ev,arg)
  if ev=="ADDON_LOADED" and arg==addon then
    ForeverFlipDB=ForeverFlipDB or {markets={},cfg={}}
    local db=ForeverFlipDB
    for k,v in pairs(F.defaults) do if not db.cfg[k] then db.cfg[k]=v end end
    -- 1.3 enforced 35 even when the saved setting was 15.
    -- Keep custom limits, migrate the previously advertised default.
    if not db.roi14 then
      if db.cfg.roi==35 then db.cfg.roi=15 end
      db.roi14=true
    end
    F.cfg=db.cfg
  elseif ev=="PLAYER_LOGIN" then
    selectMarket(false)
    F.build()
    F.ready=true
    F.say("Bereit · /ff öffnet das Fenster · /ff hilfe")
  elseif not F.ready then return
  elseif ev=="AUCTION_HOUSE_SHOW" then
    F.open=true
    selectMarket(guessNeutral())
    F.showDeals()
    stop("Markt prüfen und Grüne Items scannen.")
    F.window:Show()
    F.draw()
  elseif ev=="AUCTION_HOUSE_CLOSED" then
    F.open=false F.closeTrade()
    stop("Auktionshaus geschlossen.")
    F.window:Hide()
  elseif F.tradeEvent(ev,arg) then return
  elseif not F.open then return
  elseif ev=="ITEM_SEARCH_RESULTS_UPDATED" or ev=="ITEM_SEARCH_RESULTS_ADDED" then
    gearReceive(arg)
  elseif ev=="AUCTION_HOUSE_BROWSE_RESULTS_UPDATED" or ev=="AUCTION_HOUSE_BROWSE_RESULTS_ADDED" then
    browseReceive()
  elseif ev=="AUCTION_HOUSE_BROWSE_FAILURE" and job and job.browse then
    stop("AH-Suche fehlgeschlagen.")
  elseif ev=="AUCTION_HOUSE_THROTTLED_MESSAGE_DROPPED" and job then
    stop("AH ausgelastet · später erneut scannen.")
  end
end)
