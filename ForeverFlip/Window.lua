local _,F=...
local gold,teal,white,dim,red="ffd27d","69f35e","ecf1f3","d7c6a9","ff9688"
local function tint(c,s) return "|cff"..c..s.."|r" end
local function rect(f,x,y,w,h,r,g,b,a)
  local t=f:CreateTexture(nil,"BACKGROUND")
  t:SetPoint("TOPLEFT",x,-y) t:SetSize(w,h)
  t:SetColorTexture(r,g,b,a or 1)
  return t
end
local function label(f,x,y,w,font,align)
  local t=f:CreateFontString(nil,"OVERLAY",font or "GameFontHighlight")
  t:SetPoint("TOPLEFT",x,-y) t:SetWidth(w)
  t:SetJustifyH(align or "LEFT") t:SetWordWrap(false)
  return t
end
local function button(f,x,y,w,text,fn,large)
  local b=CreateFrame("Button",nil,f,"UIPanelButtonTemplate")
  b:SetSize(w,large and 35 or 24) b:SetPoint("TOPLEFT",x,-y)
  b:SetText(text) b:SetScript("OnClick",fn)
  return b
end
function F.coins(v)
  if not v then return "-" end
  if v<0 then return "-"..F.coins(-v) end
  return GetCoinTextureString and GetCoinTextureString(v,12) or F.money(v)
end
local fmt=F.coins
local perpage=6
local win,head,view,status,market,run,foot,details,explain,limits,primary,skip,empty,subline
local rows={}
local sellButton
local audience
local form,openForm,logButton,formData,costButton,exportButton,export,showExport,exportMarket
local tab="deals"
local function review() return tab~="deals" end
function F.showDeals()
  tab="deals" F.page=1 F.selected=nil F.resetSales()
end
local function sellView()
  if F.busy() or F.mail or formData or exportMarket then return end
  if not F.open then F.say("Öffne zuerst das Auktionshaus.") return end
  if F.running then F.stop("Scan beendet.") end
  F.showDeals()
  F.salesOnly=true
  F.status="Verkauf · Beutel und offene Käufe"
  win:Show() F.draw()
end
local function changeTab(nextTab)
  if F.busy() or F.mail then return end
  if nextTab=="deals" and F.salesOnly then F.salesOnly=false F.deferSell=true F.forgetPost() end
  tab=nextTab F.selected=nil F.page=1 F.draw()
end
local function valid(r)
  return r and r.deal and not r.stale and not r.pending and GetServerTime()-r.item.seen<=300
    and GetServerTime()-r.time<25 and r.deal.cost+2*r.deal.dep<=F.funds()
end
local function selectRow(b)
  if not b.id then return end
  F.selected=b.id
  F.draw()
end
local function tooltip(b)
  if not b.id then return end
  local id=b.id
  local r=F.results[id]
  GameTooltip:SetOwner(b,"ANCHOR_RIGHT")
  if r and r.link and GameTooltip.SetHyperlink then GameTooltip:SetHyperlink(r.link) end
  GameTooltip:AddLine(F.name(id).."  #"..id,1,0.83,0.48)
  local s=F.stats(id)
  if s then
    if s.n>0 then
      GameTooltip:AddLine(("%d/%d im Plus  ·  Ø %s bis Abschluss"):format(s.wins,s.n,F.duration(s.seconds/s.n)),0.6,0.92,0.81)
      GameTooltip:AddLine("Geschlossene Flips: "..fmt(s.profit).."  ·  ROI "..math.floor(100*s.profit/s.cost).."%",1,1,1)
      if s.compared>0 then
        local gap=s.delta/s.compared
        GameTooltip:AddLine(("Ø Ist minus Prognose: %s (%d Flips)"):format(fmt(math.floor(gap+0.5)),s.compared),1,1,1)
      end
    end
    local risk=F.risk(id,GetServerTime())
    if risk then GameTooltip:AddLine("Vorsicht: "..risk,1,0.62,0.37) end
  end
  if r and r.time and not review() then
    GameTooltip:AddLine("Letzte Prüfung vor "..(GetServerTime()-r.time).." Sekunden",1,1,1)
    if r.low then
      GameTooltip:AddLine("Günstigstes Stück: "..fmt(r.low),1,1,1)
      GameTooltip:AddLine("Frühere Messfenster: "..(r.samples or 0).."  ·  Median: "..fmt(r.ref),1,1,1)
    end
    if r.deal then
      local d=r.deal
      if r.item then
        local v=r.item
        GameTooltip:AddLine(("Stufe %d  ·  Itemlevel %d  ·  %d Vergleiche"):format(v.req,v.level,v.peers),1,1,1)
        do
          GameTooltip:AddLine(F.fitLabel(v),0.62,1,0.77,true)
          if v.dpsRef then GameTooltip:AddLine(("Ähnliche Zauberstäbe: %.1f DPS im Median"):format(v.dpsRef),1,0.85,0.5) end
          if v.soldCount and v.soldCount>0 then
            GameTooltip:AddLine(("%d/%d eigene Flips binnen 48 h im Plus"):format(v.quick,v.soldCount),1,1,1)
          end
          if v.waiting and v.waiting>0 then
            GameTooltip:AddLine(("Seit mindestens 48 h offen: %d ähnliche Käufe"):format(v.waiting),1,0.6,0.4)
          end
          if v.points then GameTooltip:AddLine("Attributpunkte der Kombination: "..v.points,0.6,1,0.8) end
          if v.seed then
            GameTooltip:AddLine(("Video-Faktor für diese Rüstungsart: %.1fx"):format(v.seed),1,0.85,0.5)
          end
          if v.factor then
            GameTooltip:AddLine(("%s: %s × %.2f · %d eigene Verkäufe"):format(v.source,fmt(v.basis),v.factor,v.factorSales),1,0.9,0.6)
          end
          GameTooltip:AddLine(("Preisquelle: %s · Abschlag %d%%"):format(v.model or "Markt",100-(v.discount or 85)),1,1,1)
          GameTooltip:AddLine("Zusatz: "..v.suffix.."  ·  Schlüssel "..v.id,0.5,1,0.52)
          if v.normal then
            GameTooltip:AddLine("Andere Zusätze auf demselben Item, Median: "..fmt(v.normal),1,1,1)
          end
          if F.special(v,d) then GameTooltip:AddLine("Preis wie bei anderen Zusätzen, ähnliche Stücke deutlich teurer.",0.55,1,0.65) end
          if v.soldMedian then
            GameTooltip:AddLine(("Eigene Nettoerlöse: Median %s (%d Abschlüsse)"):format(fmt(v.soldMedian),v.soldCount),0.5,1,0.85)
          end
          GameTooltip:AddLine("Bei drei verlorenen Kautionen verbleiben "..fmt(d.net-2*d.dep),1,0.76,0.45)
        end
        GameTooltip:AddLine("Kaution geschätzt. Wiederverkauf kann länger dauern.",1,0.78,0.42)
      end
      GameTooltip:AddLine("Vergleichspreis: "..fmt(d.ask).." je Stück",1,1,1)
      GameTooltip:AddLine("Einkauf im Mittel: "..fmt(math.ceil(d.cost/d.qty)),1,1,1)
      GameTooltip:AddLine("Geschätzt nach Gebühr und einer verlorenen Kaution.",0.56,0.87,0.81)
      if not r.ref and not (r.item and r.item.soldMedian) then GameTooltip:AddLine("Vorläufig: bisher nur mit aktuellen Angeboten bewertet.",1,0.75,0.4) end
    else GameTooltip:AddLine(r.why,1,0.8,0.6) end
  end
  GameTooltip:AddLine("Klicken für Details",0.7,0.8,0.85)
  GameTooltip:Show()
end
local function listData()
  local data={}
  if review() then
    for id in pairs(F.market.ledger) do data[#data+1]=id end
    table.sort(data,function(a,b)
      if tab=="stats" and F.stats(a).profit~=F.stats(b).profit then return F.stats(a).profit>F.stats(b).profit end
      return tostring(a)<tostring(b)
    end)
  else
    for id,r in pairs(F.results) do if r.deal and not r.pending and not r.dismissed and not F.held(id) then data[#data+1]=id end end
    local scores={}
    local now,free=GetServerTime(),F.funds()
    for _,id in ipairs(data) do
      local r=F.results[id]
      local eligible=r.deal.cost+2*r.deal.dep<=free and now-r.item.seen<=300
      scores[id]=(eligible and 64 or 0)+(valid(r) and 32 or 0)+(r.ref and 1 or 0)
        +F.priority(r.item,r.deal,now)
    end
    table.sort(data,function(a,b)
      local u,v=F.results[a],F.results[b]
      if scores[a]~=scores[b] then return scores[a]>scores[b] end
      if u.deal.net~=v.deal.net then return u.deal.net>v.deal.net end
      return tostring(a)<tostring(b)
    end)
  end
  return data
end
-- Keep the same ranking as the visible list. Only a price query may be
-- started here. A new purchase always needs a new, explicit button click.
function F.continueBuys()
  if review() or not F.open or F.mail or F.busy() or F.running or not win:IsShown() then return end
  F.page=1
  local data=listData()
  F.selected=data[1]
  local r=F.results[F.selected]
  if not r then F.status="Einkauf fertig · Käufe am Briefkasten abholen." return end
  if GetServerTime()-r.item.seen>300 then F.status="Marktvergleich abgelaufen · neu scannen." return end
  if r.deal.cost+2*r.deal.dep>F.funds() then F.status="Budget erreicht · Käufe abholen." return end
  F.status="Nächster Kauf · Gegenstand und Preis prüfen."
  if not InCombatLockdown() and (not valid(r) or not r.auctionID or
    not C_AuctionHouse.HasFullItemSearchResults(r.item.key)) then
    F.start(F.selected,nil,true)
  end
end
local headers={
  deals={"Gegenstand","Stufe","Kauf","Ziel","Gewinn*","ROI","Hinweis"},
  stats={"Gegenstand","Flips","Im Plus","Ø Dauer","Gewinn","ROI","Offen"},
  ledger={"Gegenstand","Stk.","Gebunden","Ø Kauf","Realisiert","","Status"}
}
local function cells(id)
  local r=F.results[id]
  if tab=="stats" then
    local s=F.stats(id)
    local age=s.open and not s.open.legacy and F.duration(GetServerTime()-s.open.start) or (s.stock>0 and "Alt" or "-")
    return {F.name(id),s.n,s.n>0 and s.wins.."/"..s.n or "-",F.duration(s.n>0 and s.seconds/s.n or nil),
      s.n>0 and tint(s.profit>=0 and teal or red,fmt(s.profit)) or "-",
      s.cost>0 and math.floor(100*s.profit/s.cost).."%" or "-",age}
  elseif tab=="ledger" then
    local p=F.market.ledger[id]
    local o=F.market.orders[id]
    local phase=o and (o.state=="listed" and "Im AH" or (o.guid and "Beutel" or "Post")) or (p.qty>0 and "Offen" or "Fertig")
    return {F.name(id),p.qty,fmt(p.cost),fmt(p.qty>0 and math.ceil(p.cost/p.qty) or nil),
      tint(p.earned>=0 and teal or red,fmt(p.earned)),"",phase}
  end
  local d=r.deal
  local badge=not valid(r) and tint(red,"Prüfen") or (r.ref and tint(teal,"Verlauf") or tint(gold,"Vorläufig"))
  local green=r.item
  if green and valid(r) then
    if green.model then badge=tint(gold,green.model) end
    if r.item.soldMedian then badge=tint(teal,"Verkäufe") end
    if F.special(r.item,d) then badge=tint("89f690","Zusatz") end
    if green.wand then badge=tint("76d8ff","Zauberstab") end
  end
  if valid(r) and F.risk(id,GetServerTime()) then badge=tint(red,"Vorsicht") end
  if r.pending then badge=tint(gold,"Offen") end
  return {tint("1eff00",r.item.base),r.item.req,fmt(d.cost),fmt(d.target),tint(teal,"+"..fmt(d.net)),d.roi.."%",badge}
end
function F.draw()
  if not F.ready then return end
  if exportMarket and (F.running or F.market~=exportMarket or not win:IsShown()) then
    export:Hide() exportMarket=nil
  end
  if formData and (F.running or F.busy() or F.market~=formData.market or not win:IsShown()) then
    form:Hide() formData=nil
  end
  local selling=F.salesOnly and not review() and not F.mail and F.open
  local data=(F.mail or selling) and {} or listData()
  local pages=math.max(1,math.ceil(#data/perpage))
  F.page=math.max(1,math.min(F.page or 1,pages))
  local start=(F.page-1)*perpage
  local selected=false
  for i=1,perpage do if data[start+i] and data[start+i]==F.selected then selected=true end end
  if not selected and (not F.running or F.streaming) then F.selected=data[start+1] end
  for i,b in ipairs(rows) do
    local id=data[start+i]
    b.id=id b:SetShown(id~=nil)
    if id then
      local r=F.results[id]
      b.mark:SetShown(id==F.selected)
      local values=cells(id)
      for j,c in ipairs(b.cols) do c:SetText(tostring(values[j])) end
      local base=tonumber(tostring(id):match("^%d+"))
      local tex=C_Item.GetItemIconByID and base and C_Item.GetItemIconByID(base)
      b.icon:SetTexture(tex or 134400)
      b.subtitle:SetText(not review() and r and r.item and tint("9eff83",r.item.suffix)
        or tint(dim,"#"..id))
    end
  end
  local h=tab
  for i,c in ipairs(head) do c:SetText(headers[h][i]) end
  empty:SetShown(#data==0)
  empty:SetText(F.mail and "Eigene Auktionspost wird unten zur Bestätigung angezeigt." or F.running and "Auktionen werden verglichen …" or (review() and "Noch keine Buchungen."
    or "Keine Treffer. Starte unten den Scan für grüne Ausrüstung."))
  if not review() and not F.running and not F.mail and #data==0 and F.diag and F.diag.gear then
    empty:SetText(table.concat(F.diagnosis(),"\n\n"))
  end
  local shopping=not selling and not review() and not F.mail and F.open and F.purchased>0
  if shopping and #data==0 and not F.running and not F.busy() then
    empty:SetText("Einkauf abgeschlossen. Hole deine Gegenstände am Briefkasten ab.")
  end
  local cfg=F.cfg
  limits:SetText(("Frei %s     Max. %s     Rendite ab %d%%     Stufe %d–%d     Zusatz: %s"):format(fmt(F.funds()),fmt(math.floor(cfg.budget/2)),cfg.roi,cfg.fromLevel or 0,cfg.toLevel or 60,cfg.suffix or "alle"))
  status:SetText(F.status)
  market:SetText((F.neutral and "Neutral" or "Fraktion").."  "..F.cut.."%")
  foot:SetText(#data.." Einträge    "..F.page.." / "..pages)
  local a,b
  if tab=="stats" then
    local s=F.selected and F.stats(F.selected)
    if s and s.last then
      local c=s.last
      a="Letzter Flip   ·   Prognose "..fmt(c.expected).."   ·   Ergebnis "..fmt(c.net).."   ·   Dauer "..F.duration(c.duration)
      b=s.compared>0 and ("Ø Abweichung "..fmt(math.floor(s.delta/s.compared+0.5)).." bei "..s.compared.." vergleichbaren Flips")
        or "Noch kein kompletter Flip mit passender Prognose."
      if s.stock>0 then b=b.."   ·   Noch offen: "..s.stock.." Stk." end
    else
      a="Noch kein abgeschlossener Flip für diese Auswahl."
      b="Ein Flip zählt ab dem ersten Kauf bis zum letzten gebuchten Verkauf. Altbestand bleibt außen vor."
    end
  elseif tab=="ledger" then
    local _,earned,capital=F.funds()
    a="Start "..fmt(cfg.capital).."   ·   Realisiert "..fmt(earned).."   ·   Gebunden "..fmt(capital)
    b="Verlorene Kaution nur einmal abziehen.  ·  /ff undo nimmt die letzte Buchung zurück."
  else
    a="Grüne Ausrüstung und Zauberstäbe"
    b="Pro Stück höchstens "..fmt(math.floor(cfg.budget/2)).."    ·    Preis und Variante vor jedem Kauf prüfen."
  end
  local text,action,enabled=F.offer(tab)
  local pick=F.selected
  local r=pick and F.results[pick]
  if shopping and #data==0 and action.kind=="scan" then
    a=("%d gekauft für %s"):format(F.purchased,fmt(F.spent))
    b="Jetzt zum Briefkasten oder einen weiteren Scan starten."
  end
  if action.name then a=tint("1eff00",action.name) end
  if action.kind=="buy" or action.kind=="refresh" then
    local d=r.deal
    b="Ziel "..fmt(d.target).."   ·   Erwartet +"..fmt(d.net).."   ·   Nach 3 Fehlversuchen "..fmt(d.net-2*d.dep)
    if F.risk(pick,GetServerTime()) then b=tint(red,"Vorsicht  ·  "..F.risk(pick,GetServerTime())) end
    if r.item.model=="Faktor" then
      local v=r.item
      b=("Schätzung  ·  %s × %.2f  ·  %d%% Abschlag  ·  Gewinn +%s"):format(fmt(v.basis),v.factor,100-v.discount,fmt(d.net))
      if F.risk(pick,GetServerTime()) then b=tint(red,"Vorsicht  ·  "..F.risk(pick,GetServerTime())) end
    elseif r.item.model=="Attribut" or r.item.model=="Identisch" then
      if not F.risk(pick,GetServerTime()) then b="Wenige Vergleiche  ·  "..b end
    end
  elseif action.kind=="prepare" then b="Im Beutel · Preis und Kaution für 8 Stunden prüfen."
  elseif action.kind=="pickup" then b="Gekauft für "..fmt(action.o.cost).."   ·   Danach zum Auktionshaus."
  elseif action.kind=="expired" then b="Abgelaufen · Gegenstand abholen und die verlorene Kaution buchen."
  elseif action.kind=="collect" then b="Eingang "..fmt(action.money).." inkl. erstatteter Kaution. Bei Eingang automatisch buchen."
  elseif action.kind=="wait" and F.running and not F.busy() then
    a=F.status b=selling and "Preis und Kaution werden geprüft." or "Der Scan löst keine Käufe aus."
  end
  if selling and action.kind=="wait" and not F.running and not F.busy() then a="Verkauf · "..F.marketName end
  if action.hint then b=action.hint end
  local showFit=(action.kind=="buy" or action.kind=="refresh") and r and r.item
  audience:SetText(showFit and F.fitLabel(r.item) or "")
  details:SetText(a or "") explain:SetText(b or "")
  primary:SetText(text)
  primary:SetEnabled(not not (enabled and not formData and not exportMarket))
  primary.action=action.kind
  local sale=action.kind=="post" or action.kind=="prepare"
  primary.saleID=sale and action.id or nil
  sellButton:SetEnabled(F.open and not F.mail and not F.busy() and not formData and not exportMarket or false)
  if selling or (#data==0 and (sale or action.kind=="confirm")) then
    for i,c in ipairs(head) do c:SetText(i==1 and "Verkauf" or "") end
    foot:SetText("Beutel")
    local lines=F.saleInfo()
    local visible={}
    for i=2,math.min(7,#lines) do visible[#visible+1]=lines[i] end
    if #lines>7 then visible[#visible+1]="Alle Einträge mit /ff diagnose" end
    empty:SetText(table.concat(visible,"\n\n"))
    if not F.running and sale and F.status=="Auktionshaus geöffnet." then status:SetText("Verkauf · Beutelstück gefunden") end
  elseif #data==0 and action.kind=="scan" and action.hint and not shopping then
    empty:SetText(action.hint.."\n\nOben „Verkaufen“ wählen, um alle Käufe zu prüfen.")
  end
  skip:SetShown(not review() and not F.mail and not F.busy() and (not F.running or F.streaming) and (sale or (r and r.deal)) and true or false)
  skip:SetText(sale and "Später" or "Überspringen")
  run:SetShown(not review() and not F.mail and not F.busy())
  run:SetText(F.running and "Stopp" or "Neuer Scan")
  local pos=pick and F.market.ledger[pick]
  local correction=tab=="ledger" and pos and pos.qty>0 and not F.busy() and not F.mail
  logButton:SetShown(correction or false) costButton:SetShown(correction or false)
  exportButton:SetShown(tab=="stats")
  if selling then
    subline:SetText("„Später“ überspringt ein Stück. „Verkaufen“ prüft alle erneut. „Neuer Scan“ sucht Einkäufe.")
  elseif shopping then
    local _,_,_,reserve=F.funds()
    subline:SetText(("%d gekauft für %s   ·   Kautionsreserve %s   ·   %d weitere Treffer"):format(F.purchased,fmt(F.spent),fmt(reserve),#data))
  else
    subline:SetText(tint(dim,"* Nach Gebühr, Preisabschlag und einer verlorenen Kaution. Jeder Klick bestätigt nur die angezeigte Aktion."))
  end
  subline:SetShown(not review())
end
function F.build()
  win=CreateFrame("Frame","ForeverFlipWindow",UIParent,"ButtonFrameTemplate")
  F.window=win
  win:SetSize(744,534) win:SetPoint("CENTER",UIParent,"CENTER",40,0)
  if win.SetTitle then win:SetTitle("ForeverFlip  •  Grüne Ausrüstung")
  elseif win.TitleContainer then win.TitleContainer.TitleText:SetText("ForeverFlip") end
  if win.SetPortraitToAsset then win:SetPortraitToAsset(133784)
  elseif win.PortraitContainer and win.PortraitContainer.portrait then win.PortraitContainer.portrait:SetTexture(133784) end
  win:SetFrameStrata("DIALOG") win:SetMovable(true) win:EnableMouse(true)
  win:SetClampedToScreen(true) win:RegisterForDrag("LeftButton")
  win:SetScript("OnDragStart",function(self) self:StartMoving() end)
  win:SetScript("OnDragStop",function(self) self:StopMovingOrSizing() end)
  win:HookScript("OnHide",function()
    F.cancelWarning()
    if form then form:Hide() formData=nil end
    if export then export:Hide() exportMarket=nil end
    if F.running then F.stop("Scan gestoppt.") end
  end)
  table.insert(UISpecialFrames,"ForeverFlipWindow")
  view=CreateFrame("Frame",nil,win)
  view:SetSize(744,500) view:SetPoint("TOPLEFT",0,-25)
  view:SetFrameLevel(win:GetFrameLevel()+5)
  button(view,69,6,104,"Handel",function() changeTab("deals") end)
  button(view,178,6,118,"Handelsbuch",function() changeTab("ledger") end)
  button(view,301,6,115,"Auswertung",function() changeTab("stats") end)
  sellButton=button(view,423,6,166,"Verkaufen",sellView)
  market=button(view,597,6,128,"Fraktion",F.switch)
  limits=label(view,23,42,695,"GameFontHighlightSmall")
  status=label(view,23,68,493,"GameFontNormal")
  foot=label(view,502,68,143,"GameFontHighlightSmall","RIGHT")
  local function turn(n)
    F.page=math.max(1,(F.page or 1)+n) F.selected=nil F.draw()
  end
  button(view,658,61,30,"<",function() turn(-1) end)
  button(view,696,61,30,">",function() turn(1) end)
  view:EnableMouseWheel(true)
  view:SetScript("OnMouseWheel",function(_,d) turn(d>0 and -1 or 1) end)
  local xs={45,213,260,353,446,543,609,705}
  local function cols(parent,y,font)
    local fields={}
    for i=1,7 do
      fields[i]=label(parent,xs[i],y,xs[i+1]-xs[i]-4,font,i==1 and "LEFT" or "RIGHT")
    end
    return fields
  end
  rect(view,16,92,712,24,0.27,0.18,0.07,0.85)
  local header=CreateFrame("Frame",nil,view)
  header:SetSize(712,24) header:SetPoint("TOPLEFT",16,-92)
  head=cols(header,6,"GameFontNormalSmall")
  empty=label(view,36,149,672,"GameFontHighlight","CENTER")
  for i=1,perpage do
    local b=CreateFrame("Button",nil,view)
    rows[i]=b b:SetSize(712,40) b:SetPoint("TOPLEFT",16,-118-(i-1)*41)
    rect(b,0,0,712,40,0.20,0.15,0.08,i%2==1 and 0.62 or 0.22)
    b.mark=b:CreateTexture(nil,"ARTWORK")
    b.mark:SetAllPoints() b.mark:SetTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight")
    b.mark:SetBlendMode("ADD") b.mark:SetAlpha(0.52)
    local hl=b:CreateTexture(nil,"HIGHLIGHT") hl:SetAllPoints() hl:SetColorTexture(1,0.83,0.27,0.10)
    local rim=b:CreateTexture(nil,"ARTWORK")
    rim:SetPoint("TOPLEFT",5,-3) rim:SetSize(34,34) rim:SetColorTexture(0.12,0.88,0,0.9)
    b.icon=b:CreateTexture(nil,"OVERLAY")
    b.icon:SetSize(32,32) b.icon:SetPoint("TOPLEFT",6,-4) b.icon:SetTexCoord(.07,.93,.07,.93)
    b.cols=cols(b,14,"GameFontHighlightSmall")
    b.cols[1]:ClearAllPoints() b.cols[1]:SetPoint("TOPLEFT",45,-5)
    b.subtitle=label(b,45,21,163,"GameFontHighlightSmall")
    b:SetScript("OnClick",selectRow) b:SetScript("OnEnter",tooltip)
    b:SetScript("OnLeave",function() GameTooltip:Hide() end)
  end
  rect(view,16,370,712,64,0.05,0.035,0.02,0.88)
  details=label(view,26,374,690,"GameFontNormalLarge","CENTER")
  audience=label(view,26,396,690,"GameFontNormalSmall","CENTER")
  explain=label(view,26,414,690,"GameFontHighlightSmall","CENTER")
  primary=button(view,192,442,360,"Grüne Ausrüstung scannen",function() F.press(tab) end,true)
  F.primary=primary
  primary:HookScript("OnEnter",function()
    if primary.action=="buy" then F.yieldForBuy() end
  end)
  skip=button(view,24,447,147,"Überspringen",function()
    if primary.action=="post" or primary.action=="prepare" then F.later(primary.saleID) F.draw() return
    elseif F.results[F.selected] then F.results[F.selected].dismissed=true end
    F.selected=nil
    if F.purchased>0 then F.continueBuys() end
    F.draw()
  end)
  run=button(view,574,447,145,"Neuer Scan",function()
    if F.running then F.stop("Scan beendet.") else F.deferSell=true F.forgetPost() F.gear() end
  end)
  subline=label(view,33,480,675,"GameFontHighlightSmall","CENTER")
  logButton=button(view,24,447,147,"Verkauf buchen",function() openForm(F.selected,true) end)
  costButton=button(view,574,447,145,"Kautionsverlust",function() openForm(F.selected,"fee") end)
  exportButton=button(view,574,447,145,"CSV kopieren",function() showExport(1) end)
  form=CreateFrame("Frame",nil,win)
  form:SetAllPoints() form:SetFrameLevel(win:GetFrameLevel()+15) form:EnableMouse(true) form:Hide()
  rect(form,0,0,744,514,0.07,0.05,0.025,0.95)
  rect(form,95,134,554,242,0.21,0.15,0.07)
  local heading=label(form,117,155,510,"GameFontNormalLarge")
  local prompt=label(form,117,192,510)
  local notice=label(form,117,288,520,"GameFontHighlightSmall")
  local function input(x,w,title)
    label(form,x,221,w,"GameFontHighlightSmall"):SetText(title)
    rect(form,x,242,w,30,0.04,0.07,0.09)
    local box=CreateFrame("EditBox",nil,form)
    box:SetSize(w-16,28) box:SetPoint("TOPLEFT",x+8,-243)
    box:SetAutoFocus(false) box:SetFontObject(GameFontHighlight)
    box:SetScript("OnEscapePressed",function() form:Hide() formData=nil end)
    return box
  end
  local units=input(117,134,"Stückzahl")
  local total=input(268,347,"Gesamtbetrag in Gold, z. B. 1,2530")
  openForm=function(id,sale,saved)
    if not id then return end
    local pos=F.market.ledger[id]
    local r=F.results[id]
    local quote=saved and saved.quote or (not sale and F.quote(r) or nil)
    if sale and not pos or not sale and not quote then return end
    formData={id=id,sale=sale,market=F.market,quote=quote}
    if saved and type(id)=="string" then
      F.market.names=F.market.names or {} F.market.names[id]=saved.name
    end
    heading:SetText((sale and "Verkauf" or "Kauf").."  ·  "..(saved and saved.name or F.name(id)))
    prompt:SetText(sale and "Erhaltenen Nettobetrag ohne zurückgezahlte Kaution eintragen."
      or "Vorschlag aus dem Scan. Tatsächlichen Einkauf vor dem Buchen prüfen.")
    units:SetText(tostring(sale and pos.qty or quote.planQty))
    total:SetText(sale and "" or (("%.4f"):format(quote.planCost/10000):gsub("%.",",")))
    notice:SetText(tint(gold,"Nur für dein Handelsbuch. Hier wird keine Auktion ausgeführt."))
    if sale=="fee" then
      heading:SetText("Verlorene Kaution  ·  "..F.name(id))
      prompt:SetText("Nur tatsächlich verlorene Kaution buchen. Die Stückzahl bleibt unverändert.")
      units:SetText("0")
      notice:SetText(tint(gold,"Bereits gebuchte Kosten beim Verkauf nicht noch einmal abziehen."))
    end
    form:Show()
  end
  button(form,365,324,121,"Abbrechen",function() form:Hide() formData=nil end)
  button(form,496,324,119,"Buchen",function()
    local t=formData
    if not t then return end
    local q=tonumber(units:GetText():match("^%d+$") or "")
    local raw=total:GetText()
    local g=tonumber((raw:gsub(",",".")))
    if t.sale=="fee" then q=0 end
    if not q or (t.sale~="fee" and q<1) or q>1000000 or not g or g>10000000 or not raw:match("^%d+[.,]?%d*$")
      or (not t.sale and g<0.00005) then
      notice:SetText(tint(red,"Bitte Stückzahl und Gesamtbetrag prüfen.")) return
    end
    local cost=math.floor(g*10000+0.5)
    local gain,err=F.record(F.market,t.id,q,cost,t.sale,t.quote)
    if err then notice:SetText(tint(red,err)) return end
    if type(t.id)=="string" then
      F.market.names=F.market.names or {} F.market.names[t.id]=F.name(t.id)
    end
    F.status=t.sale=="fee" and "Kautionsverlust "..fmt(cost) or t.sale and "Gebucht · Gewinn "..fmt(gain) or "Gebucht · Einkauf "..fmt(cost)
    form:Hide() formData=nil F.draw()
  end,true)
  export=CreateFrame("Frame",nil,win)
  export:SetAllPoints() export:SetFrameLevel(win:GetFrameLevel()+20)
  export:EnableMouse(true) export:Hide()
  rect(export,0,0,744,514,0.07,0.05,0.02,1)
  local caption=label(export,20,20,690,"GameFontNormalLarge")
  label(export,20,56,704):SetText("Strg+A, Strg+C · Alle Seiten einzeln kopieren. Jede Seite enthält eine Kopfzeile.")
  rect(export,20,90,704,349,0.14,0.09,0.04)
  local scroll=CreateFrame("ScrollFrame",nil,export)
  scroll:SetPoint("TOPLEFT",29,-99) scroll:SetSize(686,328)
  local clip=CreateFrame("EditBox",nil,scroll)
  clip:SetWidth(686) scroll:SetScrollChild(clip)
  scroll:EnableMouseWheel(true)
  scroll:SetScript("OnMouseWheel",function(self,d)
    self:SetVerticalScroll(math.max(0,math.min(self:GetVerticalScrollRange(),self:GetVerticalScroll()-d*44)))
  end)
  clip:SetAutoFocus(false) clip:SetFontObject(GameFontHighlightSmall)
  clip:SetMultiLine(true) clip:SetMaxLetters(0)
  local page
  local function dismiss()
    clip:ClearFocus() export:Hide() exportMarket=nil
  end
  clip:SetScript("OnEscapePressed",dismiss)
  showExport=function(n)
    if F.running then F.say("Erst den Scan beenden.") return end
    if formData then form:Hide() formData=nil end
    local contents,cur,pages=F.csv(F.market,n)
    page=cur exportMarket=F.market
    caption:SetText(("Handelsjournal  ·  %s  ·  %d/%d"):format(F.marketName,cur,pages))
    export:Show()
    clip:SetText(contents) scroll:SetVerticalScroll(0) clip:SetCursorPosition(0) clip:SetFocus() clip:HighlightText()
  end
  button(export,20,460,100,"Zurück",function() showExport(page-1) end)
  button(export,128,460,100,"Weiter",function() showExport(page+1) end)
  button(export,600,460,124,"Schließen",dismiss)
  win:Hide()
end

local function amount(s,multiplier)
  if not s or not s:match("^%d+[.,]?%d*$") then return end
  local n=tonumber((s:gsub(",",".")))
  if n and n<=10000000 then return math.floor(n*multiplier+0.5) end
end
local settings={kapital={"capital",10000},budget={"budget",20000},gewinn={"profit",100},roi={"roi",1}}
SLASH_FOREVERFLIP1="/ff"
SLASH_FOREVERFLIP2="/foreverflip"
SlashCmdList.FOREVERFLIP=function(msg)
  if not F.ready then return end
  local cmd,rest=msg:match("^%s*(%S*)%s*(.-)%s*$")
  cmd=cmd:lower()
  if cmd=="" then
    win:SetShown(not win:IsShown()) F.draw()
  elseif F.busy() then F.say("Eine Aktion läuft bereits.")
  elseif cmd=="verkaufen" then sellView()
  elseif cmd=="scan" or cmd=="gear" or cmd=="gruen" then
    win:Show() F.showDeals() F.deferSell=true F.forgetPost() F.gear()
  elseif cmd=="suffix" or cmd=="stufe" then
    if F.running then F.say("Erst den Scan beenden.") return end
    if cmd=="stufe" then
      local a,b=rest:match("^(%d+)%s+(%d+)$")
      if rest=="" or rest=="alle" then F.cfg.fromLevel,F.cfg.toLevel=nil,nil
      elseif a and tonumber(a)>=1 and tonumber(b)<=60 and tonumber(a)<=tonumber(b) then
        F.cfg.fromLevel,F.cfg.toLevel=tonumber(a),tonumber(b)
      else F.say("/ff stufe 35 45 oder /ff stufe alle") return end
    else
      if #rest>40 or rest:find("|",1,true) then F.say("Bitte nur den Namenszusatz als Text eingeben.") return end
      F.cfg.suffix=rest~="" and rest~="alle" and rest:lower() or nil
    end
    if F.greens then F.clearBuys() F.results={} F.selected=nil F.page=1 end
    F.status="Filter gespeichert. Grüne Items neu scannen."
    F.say(F.status) F.draw()
  elseif cmd=="diagnose" then
    for _,line in ipairs(F.saleInfo()) do F.say(line) end
    for _,line in ipairs(F.diagnosis()) do if line~="" then F.say(line) end end
  elseif cmd=="export" then
    win:Show() showExport(1)
  elseif cmd=="undo" then
    local e,err=F.undo(F.market)
    F.status=e and "Letzte Buchung zurückgenommen: "..e.name or err
    F.say(F.status) F.draw()
  elseif cmd=="buch" or cmd=="lernen" then
    win:Show() changeTab(cmd=="lernen" and "stats" or "ledger")
  elseif settings[cmd] then
    local k,m=unpack(settings[cmd])
    local v=amount(rest,m)
    if not v or (v==0 and (k=="quantity" or k=="budget" or k=="capital")) or (m==1 and not rest:match("^%d+$")) then
      F.say("Ungültiges Limit. /ff hilfe") return
    end
    if F.running then F.stop("Scan gestoppt.") end
    F.clearBuys() F.cfg[k]=v F.selected=nil F.results={} F.status="Limit geändert. Bitte neu scannen."
    F.say(F.status) F.draw()
  elseif cmd=="kauf" or cmd=="verkauf" then
    local id,n,value=rest:match("^(%d+:%d+:%-?%d+)%s+(%d+)%s+(%S+)$")
    local q,total=tonumber(n),amount(value,10000)
    if not id or not total or not q or q~=1 or (cmd=="kauf" and (not F.results[id] or F.held(id))) then
      F.say("Korrektur: /ff kauf ItemID:Level:Zusatz 1 Goldbetrag. Nur gescannte grüne Ausrüstung.") return
    end
    local gain,err=F.record(F.market,id,q,total,cmd=="verkauf")
    F.say(err or "Manuell gebucht.") F.draw()
  else
    F.say("/ff · /ff scan · /ff verkaufen · /ff buch · /ff lernen · /ff export · /ff undo")
    F.say("/ff suffix Schattenzorn · /ff stufe 35 45 · Filter mit alle zurücksetzen")
    F.say("/ff kapital 100 · /ff budget 5 (Gold pro Stück) · /ff gewinn 20 · /ff roi 15 · /ff diagnose")
  end
end
