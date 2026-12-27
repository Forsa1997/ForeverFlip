-- Run from the directory above ForeverFlip with Lua 5.1.
local frames,buttons,checks={},{},0
local edits={}
local function check(x,msg) assert(x,msg or ("check "..(checks+1))) checks=checks+1 end
local function eq(x,y) check(x==y,tostring(x).." ~= "..tostring(y)) end
local Widget={}
local function nothing() end
for name in ("SetTexture SetBlendMode SetAlpha SetTexCoord ClearAllPoints SetScrollChild SetVerticalScroll SetFocus SetMaxLetters SetMultiLine SetPoint SetSize SetWidth SetColorTexture SetJustifyH SetWordWrap SetAllPoints SetNormalFontObject SetFrameStrata SetMovable EnableMouse SetClampedToScreen RegisterForDrag StartMoving StopMovingOrSizing EnableMouseWheel SetFontObject SetAutoFocus SetCursorPosition ClearFocus HighlightText SetOwner AddLine"):gmatch("%S+") do Widget[name]=nothing end
function CreateFrame(kind,name,parent)
  local w=setmetatable({scripts={},shown=true,parent=parent,events={}}, {__index=Widget})
  if kind=="Button" then buttons[#buttons+1]=w end
  if kind=="EditBox" then edits[#edits+1]=w end
  if kind=="Frame" then frames[#frames+1]=w end
  return w
end
function Widget:SetEnabled(on) self.enabled=on end
function Widget:Raise() end
function Widget:GetFrameLevel() return 0 end
function Widget:SetFrameLevel() end
function Widget:CreateTexture() return CreateFrame("Texture",nil,self) end
Widget.CreateFontString=Widget.CreateTexture
function Widget:HookScript(ev,f) self.scripts[ev]=f end
function Widget:SetScript(ev,f) self.scripts[ev]=f end
function Widget:SetShown(v) if v then self:Show() else self:Hide() end end
function Widget:Hide() if self.shown then self.shown=false if self.scripts.OnHide then self.scripts.OnHide(self) end end end
function Widget:Show() self.shown=true end
function Widget:IsShown() return self.shown end
function Widget:SetText(t) assert(t) self.text=t end
function Widget:GetText() return self.text end
function Widget:RegisterEvent(e) self.events[e]=true end
function Widget:visible() return self.shown and (not self.parent or self.parent:visible()) end
local function click(name)
  for _,w in ipairs(buttons) do if w:visible() and w.text==name then w.scripts.OnClick(w) return end end
  error("No such button "..name)
end
UISpecialFrames={} SlashCmdList={} GameTooltip=CreateFrame("tip")
local now,cash,combat,ready,full=0,1200000,false,true,true
function GetTime() return now end
function GetServerTime() return 1000000+math.floor(now) end
function GetMoney() return cash end
function InCombatLockdown() return combat end
function GetRealmName() return "Test" end
function UnitFactionGroup() return "Horde" end
Enum={AuctionHouseSortOrder={Price=0},AuctionHouseFilter={CommonQuality=5,UncommonQuality=6}}
C_Item={}
function C_Item.GetItemNameByID(id) return "Test"..id end
function C_Item.GetItemInfo(id)
  if id==4238 then return "Leinentasche",nil,1,6,1,nil,nil,1,"INVTYPE_BAG",nil,200,1,0 end
  return "Test"..id,nil,2,43,38,nil,nil,1,"INVTYPE_CHEST",nil,1500,4,1
end
local AH,queries,items,browse={}, {}, {}, {}
C_AuctionHouse=AH
function AH.MakeItemKey(id,l,s) return {itemID=id,itemLevel=l,itemSuffix=s} end
function AH.SendSearchQuery(k,sorts,sep) assert(sep and sorts[1].sortOrder==0) queries[#queries+1]=k end
function AH.IsThrottledMessageSystemReady() return ready end
function AH.SupportsCopperValues() return true end
local more=0
local lastBrowse
function AH.SendBrowseQuery(q)
  lastBrowse=q
  if #q.itemClassFilters==2 then
    eq(q.filters[1],6) eq(#q.filters,1)
    eq(q.itemClassFilters[1].classID,2) eq(q.itemClassFilters[2].classID,4)
  else eq(#q.itemClassFilters,0) eq(q.filters[1],6) end
end
function AH.HasFullBrowseResults() return full end
function AH.RequestMoreBrowseResults() more=more+1 return false end
function AH.GetBrowseResults() return browse end
function AH.GetItemKeyInfo(k)
  if k.itemID==4238 then return {quality=1,itemName="Leinentasche"} end
  return {quality=2,itemName="Test"..k.itemID..(k.itemID==6 and " des Bären" or " des Schattenzorns")}
end
function AH.HasFullItemSearchResults(k) return full end
function AH.GetNumItemSearchResults(k) return #items[k.itemID] end
function AH.GetItemSearchResultInfo(k,i) return items[k.itemID][i] end
function AH.RequestMoreItemSearchResults() more=more+1 return false end

local inventory,mails={},{}
local buyer="toon"
function UnitGUID() return buyer end
ItemLocation={}
function ItemLocation:CreateFromBagAndSlot(b,s) return inventory[s] end
C_Container={GetContainerNumSlots=function(b) return b==0 and #inventory or 0 end,
  GetContainerItemInfo=function(b,s) return inventory[s] end}
function C_Item.GetItemGUID(x) return x.guid end
function AH.GetItemKeyFromItem(x) return x.k end
function AH.IsSellItemValid(x) return not x.isBound end
function AH.GetAvailablePostCount(x) return 1 end
function AH.CalculateItemDeposit(x,t,q) eq(t,2) eq(q,1) return 300 end
local buys,posts,confirms,pickups,takes=0,0,0,0,0
local warn=true
function AH.PlaceBid(id,price) eq(id,901) eq(price,20000) buys=buys+1 end
function AH.PostItem(x,t,q,bid,price)
  eq(x,inventory[1]) eq(t,2) eq(q,1) eq(bid,nil) eq(price,51000)
  posts=posts+1 return warn
end
function AH.ConfirmPostItem(x,t,q,bid,price)
  eq(x,inventory[1]) eq(t,2) eq(q,1) eq(bid,nil) eq(price,51000)
  confirms=confirms+1
end
function GetInboxNumItems() return #mails end
function GetInboxHeaderInfo(i)
  local m=mails[i]
  return nil,nil,nil,m.subject or "AH",m.money or 0,m.cod or 0,nil,m.link and 1 or 0,nil,nil,nil,m.reply
end
function GetInboxItemLink(i) return mails[i].link end
function GetInboxInvoiceInfo(i)
  local m=mails[i]
  return m.kind,m.name,nil,m.price,m.price,m.deposit,m.fee,nil,nil,nil,1
end
function TakeInboxItem(i,slot) eq(i,1) eq(slot,1) pickups=pickups+1 end
function TakeInboxMoney(i) eq(i,1) takes=takes+1 end
AUCTION_EXPIRED_MAIL_SUBJECT="Abgelaufen: %s"
local F={}
for line in io.lines("ForeverFlip/ForeverFlip.toc") do
  if line:match("%.lua$") then assert(loadfile("ForeverFlip/"..line))("ForeverFlip",F) end
end
local function fire(e,a)
  local w=frames[1] assert(w.events[e],e) w.scripts.OnEvent(w,e,a)
end
local function tick(dt) now=now+(dt or 1.1) frames[1].scripts.OnUpdate() end
local cmd=SlashCmdList.FOREVERFLIP
fire("ADDON_LOADED","ForeverFlip") fire("PLAYER_LOGIN")
eq(F.cfg.capital,1000000) eq(F.cfg.budget,100000) eq(F.funds(),1000000)
eq(F.cfg.easy,true) eq(F.cfg.autoScan,true) eq(F.cfg.rescanSeconds,120)
eq(F.cfg.preferredOnly,true)
F.cfg.easy=false F.cfg.autoScan=false F.cfg.preferredOnly=false
if arg and arg[1]=="benchmark" then
-- Simulate paginated responses with a stable latency and a fixed frame clock.
local n,pageSize,latency=6000,100,0.12
local requested,first,completed,scrolls,mode=nil,nil,nil,0,nil
local infoCalls=0
function C_Item.GetItemInfo(id)
  infoCalls=infoCalls+1
  local index=math.floor((id-10000)/2)
  local sub=(index%4)+1
  local slot=math.floor(index/4)%12
  local level=math.floor(index/48)%50+10
  return "Test"..id,nil,2,level,level-5,nil,nil,1,"INVTYPE_SLOT"..slot,nil,800,4,sub
end
function AH.GetItemKeyInfo(k)
  local suffix=({" des Schattenzorns"," des Affen"," des Bären"," des Ritters"})[(math.floor((k.itemID-10000)/2)%4)+1]
  return {quality=2,itemName="Test"..k.itemID..suffix}
end
for i=0,n-1 do
  local id=10000+i
  local k=AH.MakeItemKey(id,math.floor(i/96)%50+10,100+i)
  local cost=(i%2==0 and math.floor(i/2)%250<3) and 11000+i or 65000+i
  browse[i+1]={itemKey=k,minPrice=cost,totalQuantity=1}
  items[id]={{itemKey=k,auctionID=100000+id,quantity=1,buyoutAmount=cost}}
end
local function request(kind)
  assert(ready and not requested)
  requested,mode,ready=now+latency,kind,false
end
function AH.SendBrowseQuery(q) request("browse") end
function AH.RequestMoreBrowseResults() request("browse") end
function AH.SendSearchQuery(k) queries[#queries+1]=k request("detail") end
fire("AUCTION_HOUSE_SHOW")
cmd("scan")
for i=1,30000 do
  if requested and now+0.000001>=requested then
    ready,requested=true,nil
    if mode=="browse" then
      scrolls=scrolls+1
      full=scrolls*pageSize>=n
      fire(scrolls==1 and "AUCTION_HOUSE_BROWSE_RESULTS_UPDATED" or "AUCTION_HOUSE_BROWSE_RESULTS_ADDED")
    else fire("ITEM_SEARCH_RESULTS_UPDATED",queries[#queries]) end
  end
  tick(1/60)
  if not first and F.primary.action=="buy" and F.primary.enabled then first=now end
  if not F.running and not completed then completed=now end
  if completed and first then break end
end
local ids={}
for id,r in pairs(F.results) do if r.deal and not r.pending then ids[#ids+1]=id..":"..r.deal.cost..":"..r.deal.target..":"..r.deal.net end end
table.sort(ids)
print("rows",n,"pages",scrolls,"item-info calls",infoCalls,"checks",#queries,"hits",F.diag.hits,"finished",completed,"first clickable",first)
assert(#ids==30 and #queries==30 and scrolls==60 and infoCalls==6000)
assert(first and completed and first<completed and completed<25)
return table.concat(ids,",")
end
for i=1,6 do
  local k=AH.MakeItemKey(i,42+i,700+i)
  browse[i]={itemKey=k,minPrice=i==1 and 20000 or (i==6 and 1000 or 60000+i),containsOwnerItem=i==5}
  items[i]={{itemKey=k,auctionID=900+i,buyoutAmount=browse[i].minPrice,quantity=1}}
end
local bag=AH.MakeItemKey(4238,6,0)
browse[7]={itemKey=bag,minPrice=2000}
items[4238]={{itemKey=bag,buyoutAmount=2000,quantity=1},{itemKey=bag,buyoutAmount=6000,quantity=3}}

local key=browse[1].itemKey
local gid="1:43:701"
local function press(kind)
  F.draw() tick(1.2) eq(F.primary.action,kind)
  check(F.primary.enabled,kind.." disabled")
  F.primary.scripts.OnClick(F.primary)
end
local function scanFlow()
  press("scan") tick()
  full=false fire("AUCTION_HOUSE_BROWSE_RESULTS_UPDATED") tick()
  full=true fire("AUCTION_HOUSE_BROWSE_RESULTS_ADDED") tick() tick(1.7)
  check(F.results[gid].pending)
  eq(F.results["4238:6:0"],nil)
  tick() eq(queries[#queries].itemSuffix,701)
  full=false fire("ITEM_SEARCH_RESULTS_UPDATED",key) tick()
  full=true fire("ITEM_SEARCH_RESULTS_ADDED",key) check(not F.running)
  local r=F.results[gid]
  eq(r.deal.cost,20000) eq(r.deal.target,51000) eq(r.deal.net,28150)
  eq(r.item.suffix,"des Schattenzorns") eq(r.auctionID,901)
end
fire("AUCTION_HOUSE_SHOW") eq(F.cut,5) check(F.window:IsShown())
scanFlow()
local function fresh()
  press("refresh") tick() fire("ITEM_SEARCH_RESULTS_UPDATED",key)
end
tick(26) eq(F.primary.action,"refresh") fresh()
items[1][1].buyoutAmount=21000 press("buy") eq(buys,0)
items[1][1].buyoutAmount=20000 fresh()
items[1][1].auctionID=888 press("buy") eq(buys,0)
items[1][1].auctionID=901 fresh()
items[1][1].containsAccountItem=true press("buy") eq(buys,0)
items[1][1].containsAccountItem=false fresh()
items[1][1].itemKey=browse[2].itemKey press("buy") eq(buys,0)
items[1][1].itemKey=key fresh()
combat=true tick() eq(F.primary.action,"wait") combat=false
cash=20010 tick() eq(F.primary.action,"wait") cash=1200000
tick() press("buy") eq(buys,1)
F.primary.scripts.OnClick(F.primary) eq(buys,1)
local m=F.market
fire("AUCTION_HOUSE_PURCHASE_COMPLETED",888) check(not m.ledger[gid])
fire("AUCTION_HOUSE_PURCHASE_COMPLETED",901) eq(m.ledger[gid].cost,20000)
eq(m.journal[1].forecast,28150)
fire("AUCTION_HOUSE_PURCHASE_COMPLETED",901) eq(m.ledger[gid].qty,1)
fire("AUCTION_HOUSE_CLOSED")
local o=m.orders[gid]
local link="|Hitem:1:0:0|h[Test1 des Schattenzorns]|h"
mails[1]={kind="buyer",link=link,price=20000,cod=1}
fire("MAIL_SHOW") eq(F.primary.action,"wait")
mails[1].cod=0 mails[2]=mails[1] tick() eq(F.primary.action,"wait")
mails[2]=nil buyer="alt" tick() eq(F.primary.action,"wait")
buyer="toon" tick() press("pickup") eq(pickups,1)
inventory[1]={k=key,quality=2,stackCount=1,itemID=1,guid="A"}
mails={} fire("BAG_UPDATE_DELAYED") eq(o.guid,"A") fire("MAIL_CLOSED")
items[1]={}
fire("AUCTION_HOUSE_SHOW") press("prepare") tick() fire("ITEM_SEARCH_RESULTS_UPDATED",key)
inventory[1].guid="B" press("post") eq(posts,0)
inventory[1].guid="A"
press("prepare") tick() fire("ITEM_SEARCH_RESULTS_UPDATED",key)
press("post") eq(posts,1) eq(confirms,0)
F.primary.scripts.OnClick(F.primary) eq(confirms,0)
press("confirm") eq(confirms,1)
inventory={} fire("AUCTION_HOUSE_AUCTION_CREATED",504) eq(o.state,"listed")
eq(o.listed,51000)
fire("AUCTION_HOUSE_CLOSED")
mails[1]={link=link,subject="Abgelaufen: "..o.name}
fire("MAIL_SHOW") press("expired") eq(pickups,2)
inventory[1]={k=key,quality=2,stackCount=1,itemID=1,guid="C"}
mails={} fire("BAG_UPDATE_DELAYED") eq(o.guid,"C") eq(m.ledger[gid].earned,-300)
fire("MAIL_CLOSED")
fire("AUCTION_HOUSE_SHOW") press("prepare") tick() fire("ITEM_SEARCH_RESULTS_UPDATED",key)
warn=false press("post") eq(posts,2) inventory={}
fire("AUCTION_HOUSE_AUCTION_CREATED",505) eq(o.state,"listed")
fire("AUCTION_HOUSE_CLOSED")
mails[1]={kind="seller",price=51000,deposit=300,fee=2550,money=48750,name="wrong"}
fire("MAIL_SHOW") eq(F.primary.action,"wait")
mails[1].name=o.name tick() press("collect") eq(takes,1)
cash=cash+48750 mails={} fire("PLAYER_MONEY") eq(m.ledger[gid].qty,0)
eq(m.ledger[gid].earned,28150) eq(F.stats(gid).n,1) eq(F.stats(gid).delta,0)
eq(m.orders[gid],nil)
fire("MAIL_CLOSED")
cmd("lernen") click("CSV kopieren") eq(edits[3].text,F.csv(m,1)) click("Schließen")
cmd("undo") check(m.orders[gid]) eq(m.ledger[gid].qty,1)
F.record(m,gid,1,48450,true)
cmd("buch") F.switch() check(not F.stats(gid)) F.switch() eq(F.stats(gid).n,1)
items[1]={{itemKey=key,quantity=1,auctionID=901,buyoutAmount=20000}}
cmd("suffix Schattenzorn") cmd("stufe 35 45")
eq(F.cfg.suffix,"schattenzorn") eq(F.cfg.fromLevel,35) eq(F.cfg.toLevel,45)
cmd("stufe 45 30") eq(F.cfg.fromLevel,35)
local scan,orig={byID={},groups={}},AH.GetItemKeyInfo
function AH.GetItemKeyInfo(k)
  if k.itemSuffix==9999 then return {quality=3,itemName="Test1 des Schattenzorns"} end
  if k.itemSuffix==800 then return {quality=2,itemName="Test1 des Bären"} end
  if k.itemSuffix==801 then return {quality=2,itemName="Test1 des Wals"} end
  return orig(k)
end
for _,r in ipairs(browse) do F.collect(scan,r) end
for _,pair in ipairs({{800,19000},{801,22000},{0,5000},{9999,5000}}) do
  F.collect(scan,{itemKey=AH.MakeItemKey(1,43,pair[1]),minPrice=pair[2]})
end
eq(scan.byID["1:43:0"],nil) eq(scan.byID["1:43:9999"],nil)
eq(scan.byID["4238:6:0"],nil)
eq(F.shortlist(scan)[1],gid)
local v=scan.byID[gid]
eq(v.normal,19000) eq(v.anchor,60002) eq(v.peers,3)
check(F.special(v,F.results[gid].deal))
check(not F.special(v,{cost=30000,ask=60002}))
check(not F.special(v,{cost=20000,ask=27000}))
cmd("stufe 40 49") eq(#F.shortlist(scan),0)
cmd("stufe alle") cmd("suffix tiger") eq(#F.shortlist(scan),0)
cmd("suffix alle") eq(F.cfg.suffix,nil)
AH.GetItemKeyInfo=orig
local savedMarket=F.market
F.market={ledger={},history={}}
local sparse={byID={},groups={}}
F.collect(sparse,browse[1])
eq(#F.shortlist(sparse),0)
local receipt=F.quote(F.checkGear(v))
eq(receipt.group,v.group) eq(receipt.siblings,19000)
for i=1,3 do
  local id=(100+i)..":44:702"
  eq(F.record(F.market,id,1,16000,false,receipt),0)
  eq(F.record(F.market,id,1,i==1 and 0 or 50000+i,true),i==1 and -16000 or 34000+i)
  local median,count=F.greenReference(v,GetServerTime())
  eq(count,i)
  if i<3 then eq(median,nil) eq(#F.shortlist(sparse),0) end
end
eq(F.greenReference(v,GetServerTime()),50002)
eq(F.shortlist(sparse)[1],gid)
local candidate=sparse.byID[gid]
eq(candidate.peers,0) eq(candidate.soldMedian,50002)
eq(F.checkGear(candidate).deal.target,42500)
eq(F.greenReference({group=v.group,level=55,req=38},GetServerTime()),nil)
eq(F.greenReference({group=v.group,level=43,req=48},GetServerTime()),nil)
eq(F.greenReference({group="different",level=43,req=38},GetServerTime()),nil)
eq(F.greenReference(v,GetServerTime()+61*86400),nil)
check(F.undo(F.market)) eq(select(2,F.greenReference(v,GetServerTime())),2)
eq(#F.shortlist(sparse),0)
F.market=savedMarket F.results={}
eq(select(2,F.greenReference(v,GetServerTime())),1)

-- A missed event must never silently repeat a paid action.
cmd("budget 5") eq(F.cfg.budget,100000)
fire("AUCTION_HOUSE_SHOW") scanFlow()
press("buy") eq(buys,2)
tick(15) eq(F.primary.action,"reset") check(not F.held(gid))
press("reset") eq(F.primary.action,"scan") eq(buys,2)
-- Manual collection requires a separate binding check. Never post another
-- item after a slot swap; preserve the saved sale price despite a cheaper competitor.
F.record(m,gid,1,20000,false)
m.orders[gid]=o o.guid=nil o.state="delivery"
inventory={{k=key,quality=2,stackCount=1,itemID=1,guid="manual"}}
items[1]={{itemKey=key,auctionID=903,buyoutAmount=21000,quantity=1}}
press("prepare") tick() fire("ITEM_SEARCH_RESULTS_UPDATED",key)
eq(o.guid,"manual") eq(F.primary.action,"post") eq(posts,2)
local _,oldQuote=F.offer("deals") eq(oldQuote.price,o.target) check(oldQuote.warning:find("Konkurrenz"))
F.forgetPost() F.draw() items[1]={}
press("prepare") tick() fire("ITEM_SEARCH_RESULTS_UPDATED",key)
inventory[2]={k=key,quality=2,stackCount=1,itemID=1,guid="other"}
press("post") eq(posts,2)
inventory[2]=nil inventory[1].isBound=true tick() eq(F.primary.action,"scan")
inventory={} F.record(m,gid,1,20000,true)
fire("AUCTION_HOUSE_CLOSED")
-- Randomized, reproducible green price ladders and eligibility checks.
math.randomseed(303)
local validCount=0
for i=1,2000 do
  local pay=math.random(100,65000)
  local limit=math.random(100,150000)
  local own=i%17==0
  local other=i%13==0
  local variant=i%11==0 and browse[2].itemKey or key
  items[1]={{itemKey=variant,quantity=1,auctionID=900+i,buyoutAmount=pay,containsOwnerItem=own,containsAccountItem=other}}
  local result=F.checkGear({key=key,id=gid,anchor=limit,seen=GetServerTime(),vendor=1500,peers=3})
  if result.deal then
    validCount=validCount+1
    local x=result.deal
    check(not own and not other and variant==key)
    eq(x.cost,pay) eq(x.qty,1) check(x.cost<=50000)
    eq(x.target,math.floor((limit-1)*85/100))
    check(x.net>=2000 and x.roi>=15)
    eq(x.net,x.target-math.ceil(x.target*5/100)-pay-300)
  end
end
check(validCount>200)

-- Independently check all 44 cells, including the blanks and both names
-- in the last row of the chart. No armor premium may leak into weapons.
local names={
  {"of Shadow Wrath","des Schattenzorns",105,0,0,0},
  {"of Magic","der Magie",53,0,0,0},
  {"of Healing","der Heilung",41,17,16,20},
  {"of Frozen Wrath","des frostigen Zorns",38,0,0,0},
  {"of the Knight","des Ritters",0,0,20,32},
  {"of Holy Wrath","des heiligen Zorns",0,0,28,31},
  {"of the Bear","des Bären",0,14,31,20},
  {"of the Tiger","des Tigers",0,25,21,19},
  {"of the Monkey","des Affen",0,22,12,0},
  {"of Protection","des Schutzes",9,6,8,9},
  {"of Spirit","der Willenskraft",9,6,8,9}
}
for _,row in ipairs(names) do
  for sub=1,4 do
    local id,x=F.profile(row[1],nil,4,sub)
    local de,y=F.profile(row[2],nil,4,sub)
    check(id and id==de) eq(x,y) eq((x or 0)*10,row[sub+2])
    eq(select(2,F.profile(row[1],nil,2,sub)),nil)
  end
end
function C_Item.GetItemStats(l)
  if l=="special" then return {ITEM_MOD_DAMAGE_DONE_SHADOW_SHORT=17} end
  if l=="fail" then error("item not loaded") end
  return {ITEM_MOD_AGILITY_SHORT=7,ITEM_MOD_STAMINA_SHORT=9}
end
local id,weight,amount=F.profile("#123","x",4,2)
eq(id,"monkey") eq(weight,2.2) eq(amount,16)
eq(F.profile("#123","fail",4,1),nil)
eq(F.profile("#124","special",4,1),"shadow")
C_Item.GetItemStats=nil
local oldM=F.market
F.market={ledger={},history={},orders={}}
local function row(id,suffix,price,n)
  return {itemKey=AH.MakeItemKey(id,43,suffix),minPrice=price,totalQuantity=n or 1}
end
local function model(rows)
  local s={byID={},groups={},diag={}}
  for _,r in ipairs(rows) do F.collect(s,r) end
  F.results={}
  local l=F.shortlist(s)
  return s,l
end
function AH.GetItemKeyInfo(k)
  local suffix=({[111]="des Schattenzorns",[112]="des Wals",[113]="der Willenskraft",[114]="der Heilung"})[k.itemSuffix]
  if k.itemSuffix==919 then return {quality=2,itemName="Test"..k.itemID} end
  if suffix then return {quality=2,itemName="Test"..k.itemID.." "..suffix} end
  return orig(k)
end
local target=row(201,111,10000)
local tID=F.keyID(target.itemKey)
local one=row(201,112,10100)
local two=row(201,113,12000)
local s,l=model({target,one,two})
eq(l[1],tID)
F.cfg.suffix="affe, schattenzorn" s,l=model({target,one,two}) eq(l[1],tID)
F.cfg.suffix="affe, frostzorn" s,l=model({target,one,two}) eq(#l,0)
F.cfg.suffix=nil F.cfg.preferredOnly=true
s,l=model({target,one,two}) eq(l[1],tID)
F.cfg.preferredOnly=false
local example=s.byID[tID]
eq(example.model,"Faktor") eq(example.factor,3) eq(example.basis,10100)
eq(example.anchor,30300) eq(example.peers,0)
items[201]={{itemKey=target.itemKey,auctionID=301,quantity=1,buyoutAmount=10000}}
local quote=F.checkGear(example)
eq(quote.deal.target,24239) eq(quote.deal.net,12727)
local q=F.quote(quote)
eq(q.basis,10100) eq(q.factor,3)
s,l=model({target,one}) eq(l[1],tID) eq(s.byID[tID].discount,70)
s,l=model({target}) eq(#l,0) eq(s.diag.noRef,1)
s,l=model({target,row(202,111,32000)}) eq(l[1],tID) eq(s.byID[tID].model,"Attribut")
s,l=model({target,row(202,111,11000)}) eq(#l,0)
s,l=model({target,row(202,112,11000),row(203,112,10200),row(204,112,10800)})
eq(l[1],tID) eq(s.byID[tID].source,"Vergleichsgruppe")
s,l=model({target,row(202,111,12000),one,two}) eq(F.results[tID],nil)
s,l=model({row(201,111,10000,2)}) eq(l[1],tID)
eq(F.checkGear(s.byID[tID]).deal,nil)
items[201][2]={itemKey=target.itemKey,auctionID=302,quantity=1,buyoutAmount=31000}
check(F.checkGear(s.byID[tID]).deal)
items[201][2].buyoutAmount=10100
eq(F.checkGear(s.byID[tID]).deal,nil)
items[201][2]=nil
-- Full-name reconstruction must not accept a differently named auction.
local originalInfo=C_Item.GetItemInfo
function C_Item.GetItemInfo(k)
  if type(k)=="string" then return "Test201","|Hitem:201:0|h[Test201 des Schattenzorns]|h" end
  return originalInfo(k)
end
local raw=row(201,919,10000)
s,l=model({raw,one,two})
local resolved=s.byID[F.keyID(raw.itemKey)]
eq(resolved.profile,"shadow") check(resolved.checkName)
items[201][1].itemKey=raw.itemKey
items[201][1].itemLink="|Hitem:201:0|h[Test201 des Wals]|h"
eq(F.checkGear(resolved).deal,nil)
items[201][1].itemLink="|Hitem:201:0|h[Test201 des Schattenzorns]|h"
check(F.checkGear(resolved).deal)
C_Item.GetItemInfo=originalInfo
-- Lower median, no made-up sales, own outcomes replace the initial
-- estimate after eight independent flips. Undo and age must remove samples.
for i=1,8 do
  local code=(300+i)..":44:112"
  eq(F.record(F.market,code,1,10000,false,q),0)
  check(F.record(F.market,code,1,i==1 and 0 or i==2 and 900000 or 19190,true))
  local f,n=F.multiplier(example,GetServerTime())
  eq(n,i)
  if i<=2 then eq(f,3) elseif i==8 then eq(f,2) else check(f<3 and f>2) end
end
eq(select(2,F.multiplier(example,GetServerTime()+61*86400)),0)
check(F.undo(F.market)) eq(select(2,F.multiplier(example,GetServerTime())),7)
F.market=oldM
AH.GetItemKeyInfo=orig
-- The actual purchase gate honors 15%, the absolute minimum and custom limits.
eq(F.cfg.roi,15)
local testKey=AH.MakeItemKey(499,43,123)
local testV={id=F.keyID(testKey),key=testKey,anchor=29091,seen=GetServerTime(),vendor=1500,peers=3}
items[499]={{itemKey=testKey,quantity=1,auctionID=202,buyoutAmount=20000}}
eq(F.checkGear(testV).deal.roi,15)
cmd("roi 35") eq(F.checkGear(testV).deal,nil)
cmd("roi 15") check(F.checkGear(testV).deal)
testV.anchor=28855 eq(F.checkGear(testV).deal,nil)
testV.anchor=2001 items[499][1].buyoutAmount=1000
eq(F.checkGear(testV).deal,nil)
-- Empty query, wider retry, delayed cache, then a confirmed sparse-market deal.
local oldBrowse=browse
browse={}
fire("AUCTION_HOUSE_SHOW")
cmd("scan") tick() fire("AUCTION_HOUSE_BROWSE_RESULTS_UPDATED") tick()
eq(#lastBrowse.itemClassFilters,0)
browse={oldBrowse[1],oldBrowse[2]}
items[1]={{itemKey=key,auctionID=901,buyoutAmount=20000,quantity=1}}
local unloaded=true
function C_Item.GetItemInfo(k)
  if unloaded and k==1 then return nil end
  return originalInfo(k)
end
fire("AUCTION_HOUSE_BROWSE_RESULTS_UPDATED") tick() tick(1.7)
check(F.running) check(F.status:find("Lade"))
unloaded=false tick(1.2) tick() tick() fire("ITEM_SEARCH_RESULTS_UPDATED",key)
eq(F.diag.gear,2) eq(F.diag.missing,0) eq(F.diag.hits,1)
eq(F.results[gid].item.model,"Attribut")
eq(F.primary.action,"buy")
eq(buys,2)
browse={oldBrowse[1]} unloaded=true
cmd("scan") tick() fire("AUCTION_HOUSE_BROWSE_RESULTS_UPDATED") tick() tick(1.7) tick(1.1) tick(2.1) tick(3.1)
eq(F.diag.missing,1) eq(F.diag.gear,0) eq(F.primary.action,"scan")
cmd("diagnose") check(not F.running)
C_Item.GetItemInfo=originalInfo
fire("AUCTION_HOUSE_CLOSED")

-- Real scan -> three separate user clicks -> three separate receipts.
-- Each pair of rows has a different level so each cheap item is a deal.
do
  local saved=F.market
  local requests,originalBuy={},AH.PlaceBid
  function AH.PlaceBid(id,price) requests[#requests+1]={id=id,price=price} end
  local function serialScan(offset,prices)
    fire("AUCTION_HOUSE_SHOW")
    F.market={ledger={},orders={},history={}}
    browse={}
    local ids,keys={},{}
    for i,cost in ipairs(prices) do
      local itemID=offset+i
      local key=AH.MakeItemKey(itemID,i*8,800+i)
      local other=AH.MakeItemKey(itemID+100,i*8,900+i)
      browse[#browse+1]={itemKey=key,minPrice=cost}
      browse[#browse+1]={itemKey=other,minPrice=90000}
      items[itemID]={{itemKey=key,quantity=1,buyoutAmount=cost,auctionID=itemID+1000}}
      ids[i],keys[i]=F.keyID(key),key
    end
    eq(F.purchased,0)
    press("scan") tick() fire("AUCTION_HOUSE_BROWSE_RESULTS_UPDATED")
    tick() tick(1.7)
    for i=1,#prices do
      tick() fire("ITEM_SEARCH_RESULTS_UPDATED",queries[#queries])
    end
    check(not F.running) eq(F.diag.hits,#prices)
    return ids,keys
  end
  local done="AUCTION_HOUSE_PURCHASE_COMPLETED"
  local ids,keys=serialScan(600,{10000,15000,20000})
  eq(F.selected,ids[1])
  local before=#queries
  for i,price in ipairs({10000,15000,20000}) do
    eq(F.selected,ids[i])
    eq(F.primary.action,"buy")
    press("buy")
    eq(#requests,i) eq(requests[i].price,price) eq(requests[i].id,1600+i)
    eq(F.primary.action,"wait")
    F.primary.scripts.OnClick(F.primary)
    fire(done,9999) eq(F.purchased,i-1) check(F.busy())
    fire(done,1600+i) eq(F.purchased,i)
    eq(F.market.orders[ids[i]].state,"delivery")
    eq(F.market.ledger[ids[i]].qty,1)
    eq(F.results[ids[i]],nil)
    F.primary.scripts.OnClick(F.primary) -- accidental immediate press
    fire(done,1600+i) -- duplicate server event
    eq(#requests,i) eq(#F.market.journal,i)
    eq(select(4,F.funds()),i*600)
    eq(F.funds(),1000000-F.spent-i*600)
    eq(#queries,before)
  end
  eq(F.spent,45000) eq(F.primary.action,"scan") eq(F.selected,nil)
  fire("AUCTION_HOUSE_CLOSED")
  -- A deliberately skipped offer stays skipped even after delayed price data.
  ids,keys=serialScan(800,{10000,12000,15000,22000})
  click("Überspringen") fire("ITEM_SEARCH_RESULTS_UPDATED",keys[1])
  eq(F.selected,ids[2]) check(F.results[ids[1]].dismissed)
  F.results[ids[3]].time=GetServerTime()-30
  F.results[ids[4]].time=GetServerTime()-30
  press("buy") fire(done,1802)
  check(F.running) eq(F.primary.action,"wait")
  tick() eq(queries[#queries],keys[3])
  items[803]={} -- no longer available, continue with next price query only
  fire("ITEM_SEARCH_RESULTS_UPDATED",keys[3])
  tick() eq(queries[#queries],keys[4])
  fire("ITEM_SEARCH_RESULTS_UPDATED",keys[4])
  eq(F.selected,ids[4]) eq(F.primary.action,"buy") eq(#requests,4)
  items[804][1].buyoutAmount=23000
  press("buy") eq(#requests,4) check(F.running)
  tick() fire("ITEM_SEARCH_RESULTS_UPDATED",keys[4])
  eq(F.results[ids[4]].deal.cost,23000)
  press("buy") eq(#requests,5) eq(requests[5].price,23000)
  fire(done,1804) eq(F.primary.action,"scan") eq(F.purchased,2)
  fire("AUCTION_HOUSE_CLOSED")
  -- Cost plus both items' deposit reserves exceeds the capital by one copper.
  F.cfg.capital=31199
  ids,keys=serialScan(1000,{10000,20000})
  press("buy") fire(done,2001)
  eq(F.funds(),20599) eq(F.primary.action,"wait")
  tick() F.primary.scripts.OnClick(F.primary) eq(#requests,6)
  F.cfg.capital=31200 tick() eq(F.primary.action,"buy")
  press("buy") eq(#requests,7)
  local ledger=F.market
  fire("AUCTION_HOUSE_CLOSED") fire("AUCTION_HOUSE_SHOW")
  fire(done,2002) eq(ledger.ledger[ids[2]].qty,1)
  eq(F.purchased,0) eq(F.primary.action,"scan")
  eq(F.market,saved) eq(F.market.ledger[ids[2]],nil)
  F.cfg.capital=1000000
  fire("AUCTION_HOUSE_CLOSED")
  -- Choosing a later page should not leave the button on an empty page.
  ids,keys=serialScan(1200,{10000,11000,12000,13000,14000,15000,16000})
  click(">") eq(F.selected,ids[7])
  press("buy") eq(requests[8].id,2207)
  fire(done,2207) eq(F.page,1) eq(F.selected,ids[1])
  eq(F.primary.action,"buy")
  press("buy") eq(requests[9].id,2201)
  tick(15) eq(F.primary.action,"reset") eq(F.purchased,1)
  check(not F.held(ids[1]))
  press("reset") eq(F.purchased,0) eq(#requests,9)
-- Real scan, timeout, delayed exact receipt, manual pickup, same plan after
-- re-opening the AH and one explicit listing. No second trade on replay.
  local late=F.market
  local original=ForeverFlipDB.markets[F.marketName]
  ForeverFlipDB.markets[F.marketName]=late
  fire("AUCTION_HOUSE_CLOSED")
  fire(done,2201) fire(done,2201)
  eq(#requests,9) eq(late.ledger[ids[1]].qty,1) eq(#late.journal,2)
  local bought=late.orders[ids[1]]
  local target=bought.target
  eq(target,late.journal[2].target) check(target>0)
  local link="|Hitem:1201:0:0:0:0:0:801:0|h["..bought.name.."]|h"
  inventory={} mails={{kind="buyer",price=10000,link=link}}
  fire("MAIL_SHOW")
  inventory={{itemID=1201,k=keys[1],quality=2,stackCount=1,hyperlink=link,guid="late"}}
  mails={} fire("MAIL_INBOX_UPDATE") fire("MAIL_CLOSED") eq(bought.guid,"late")
  bought.target=nil -- test recovery from journal, without a new estimate
  items[1201]={}
  fire("AUCTION_HOUSE_SHOW") eq(bought.target,target)
  press("prepare") tick() fire("ITEM_SEARCH_RESULTS_UPDATED",keys[1])
  eq(F.primary.action,"post")
  local oldPost=AH.PostItem
  local posted={}
  function AH.PostItem(x,duration,count,bid,price)
    eq(x.guid,"late") eq(price,target) posted[#posted+1]=price return false
  end
  ready=false tick() check(not F.primary.enabled)
  F.primary.scripts.OnClick(F.primary) eq(#posted,0)
  ready=true press("post") eq(#posted,1)
  inventory={} fire("AUCTION_HOUSE_AUCTION_CREATED",3210)
  eq(bought.state,"listed") eq(bought.listed,target)
  AH.PostItem=oldPost
  ForeverFlipDB.markets[F.marketName]=original
  fire("AUCTION_HOUSE_CLOSED")
  F.market=saved
  AH.PlaceBid=originalBuy
end

-- Class suitability, weapon DPS, fixed green wands and turnover.
do
  local function fit(class,sub,profile,req,slot)
    local v={class=class,sub=sub,req=req or 22,profile=profile,slot=slot or "INVTYPE_CHEST"}
    F.classFit(v)
    return v
  end
  local w=fit(2,19,"shadow")
  eq(w.buyers,"Hexenmeister, Priester") eq(w.kind,"Zauberstab")
  check(w.fit>fit(4,1,"shadow").fit) check(w.fit>fit(2,19,"shadow",52).fit)
  eq(fit(2,19,"healing").buyers,"Priester")
  eq(fit(2,19,"frost").buyers,"Magier")
  check(fit(2,19,"strength").excluded) check(fit(4,4,"shadow",49).excluded)
  check(fit(2,2,"healing").excluded) check(fit(2,19,"monkey").excluded)
  eq(fit(2,2,"monkey").buyers,"Jäger")
  eq(fit(4,3,"bear",32).buyers,"Krieger, Paladin")
  eq(fit(4,3,"monkey",42).buyers,"Jäger, Schamane")
  eq(fit(4,2,"monkey",42).buyers,"Schurke, Druide")
  eq(fit(4,4,"healing",47).buyers,"Paladin")
  eq(fit(4,6,"healing",41).buyers,"Paladin, Schamane")
  eq(fit(4,0,"nature",31,"INVTYPE_FINGER").buyers,"Druide, Schamane")
  eq(fit(4,1,"monkey",31,"INVTYPE_CLOAK").fit,2)
  check(not fit(4,1,nil).excluded)
  eq(F.profile("der Stärke",nil,2,19),"strength")
  eq(F.profile("of Intellect",nil,2,19),"intellect")
  local oldAH,oldInfo,oldTooltip,oldLink=AH.GetItemKeyInfo,C_Item.GetItemInfo,C_TooltipInfo,AH.GetItemKeySampleLink
  local saved=F.market
  fire("AUCTION_HOUSE_SHOW")
  F.market={history={},ledger={},orders={}}
  local tableData={}
  local rows={}
  local function add(id,sub,suffix,p,dps,qty,quality)
    local name="A"..id..(suffix and (" "..suffix) or "")
    local k=AH.MakeItemKey(id,25,suffix and 101 or 0)
    local link="|Hitem:"..id..":0|h["..name.."]|h"
    tableData[id]={sub=sub,name=name,dps=dps,link=link,q=quality or 2}
    rows[#rows+1]={itemKey=k,minPrice=p,totalQuantity=qty or 1}
    items[id]={{itemKey=k,auctionID=2000+id,buyoutAmount=p,quantity=1,itemLink=link}}
    return F.keyID(k)
  end
  function AH.GetItemKeyInfo(k)
    local t=tableData[k.itemID]
    return {itemName=t.name,quality=t.q}
  end
  function AH.GetItemKeySampleLink(k) return tableData[k.itemID].link end
  function C_Item.GetItemInfo(id)
    local t=tableData[id]
    return "A"..id,t.link,t.q,25,20,nil,nil,1,t.sub==19 and "INVTYPE_RANGEDRIGHT" or "INVTYPE_CHEST",nil,1000,t.sub==19 and 2 or 4,t.sub
  end
  local classLine
  C_TooltipInfo={GetHyperlink=function(link)
    local id=tonumber(link:match("item:(%d+)"))
    local d=tableData[id].dps
    return {lines={{leftText=d},{leftText=classLine}}}
  end}
  local wand=add(40,19,"des Schattenzorns",11000,"(18,5 Schaden pro Sekunde)")
  add(41,19,"des Schattenzorns",39000,"(14.2 damage per second)")
  add(42,19,"der Stärke",1000,"(15.8 DPS)")
  local cloth=add(43,1,"des Schattenzorns",10000)
  add(44,1,"des Schattenzorns",49000)
  local fixed=add(45,19,nil,13000,nil,2)
  add(46,19,nil,1100,nil,1,3)
  add(47,1,nil,1000)
  local raw=items[45][1]
  items[45][2]={itemKey=raw.itemKey,auctionID=8000,buyoutAmount=42000,quantity=1,itemLink=raw.itemLink}
  local s,l=model(rows)
  eq(l[1],wand) eq(#l,3) eq(s.diag.unsuitable,1) eq(s.diag.wands,4)
  eq(s.byID["46:25:0"],nil) eq(s.byID["47:25:0"],nil)
  local v=s.byID[wand]
  eq(v.dps,18.5) eq(v.dpsRef,15) eq(v.fit,5)
  eq(v.seed,nil) eq(v.anchor,39000)
  local r=F.checkGear(v)
  check(r.deal) eq(r.deal.target,27299)
  check(F.fitLabel(v):find("Zauberstab")) check(F.fitLabel(v):find("18.5 DPS",1,true))
  local f=s.byID[fixed]
  check(f.fixed and f.checkName) eq(f.peers,0)
  check(F.checkGear(f).deal)
  items[45][2].itemLink=items[41][1].itemLink
  eq(F.checkGear(f).deal,nil)
  items[45][2]=nil eq(F.checkGear(f).deal,nil)
  classLine="Klassen: |cffffffffMagier|r"
  eq(F.checkGear(v).deal,nil)
  classLine="Classes: Priest"
  check(F.checkGear(v).deal) eq(v.buyers,"Priester")
  classLine=nil
  C_TooltipInfo.GetHyperlink=function() error("unavailable") end
  check(F.checkGear(v).deal)
  F.results[wand]=r F.results[cloth]=F.checkGear(s.byID[cloth])
  r.time=GetServerTime() F.results[cloth].time=GetServerTime()
  check(F.results[cloth].deal.net>r.deal.net)
  F.selected=nil F.draw() eq(F.selected,wand)
  local q=F.quote(r)
  eq(q.dps,18.5) eq(q.buyers,"Priester")
  for i=1,3 do
    local id=(10000+i)..":25:101"
    F.record(F.market,id,1,11000,false,q)
    F.record(F.market,id,1,28000,true)
  end
  local price,n,quick,waiting=F.greenReference(v,GetServerTime())
  eq(n,3) eq(quick,3) eq(waiting,0)
  F.record(F.market,"15001:25:101",1,11000,false,q)
  eq(select(4,F.greenReference(v,GetServerTime()+172799)),0)
  eq(select(4,F.greenReference(v,GetServerTime()+172800)),1)
  check(F.undo(F.market)) eq(select(4,F.greenReference(v,GetServerTime()+172800)),0)
  AH.GetItemKeyInfo,C_Item.GetItemInfo,C_TooltipInfo,AH.GetItemKeySampleLink=oldAH,oldInfo,oldTooltip,oldLink
  fire("AUCTION_HOUSE_CLOSED")
  F.market=saved F.results={}
end

-- Real-time flow: never buy a browse estimate, wait for the throttle,
-- allow the first fully verified offer while later queries are still queued.
do
  local original,oldBuy=F.market,AH.PlaceBid
  tick(61) fire("AUCTION_HOUSE_SHOW")
  F.market={orders={},ledger={},history={}}
  browse={}
  local codes={}
  for i=1,4 do
    local k=AH.MakeItemKey(3000+i,i*10,301+i)
    local peer=AH.MakeItemKey(4000+i,i*10,401+i)
    local price=10000+i*500
    codes[i]=F.keyID(k)
    browse[#browse+1]={itemKey=k,minPrice=price}
    browse[#browse+1]={itemKey=peer,minPrice=80000}
    items[k.itemID]={{itemKey=k,auctionID=5000+i,quantity=1,buyoutAmount=price}}
  end
  local paid=0
  function AH.PlaceBid(id,price)
    eq(id,5001) eq(price,10500) paid=paid+1
  end
  local start=now
  cmd("scan") tick(0.06)
  full=false fire("AUCTION_HOUSE_BROWSE_RESULTS_UPDATED")
  local page=more
  ready=false tick(0.1) eq(more,page)
  ready=true tick(0.01) eq(more,page+1)
  full=true fire("AUCTION_HOUSE_BROWSE_RESULTS_ADDED")
  tick(0.01) tick(0.01)
  check(F.results[codes[1]].pending)
  eq(F.primary.action,"wait") eq(paid,0)
  local sent=#queries
  ready=false tick(0.3) eq(#queries,sent)
  ready=true tick(0.01) eq(#queries,sent+1)
  eq(queries[#queries].itemID,3001)
  fire("ITEM_SEARCH_RESULTS_UPDATED",queries[#queries])
  check(F.running and F.streaming) eq(F.primary.action,"buy")
  check(not F.primary.enabled)
  F.primary.scripts.OnEnter(F.primary)
  tick(0.72) check(F.primary.enabled) eq(#queries,sent+1)
  F.primary.scripts.OnClick(F.primary)
  eq(paid,1) check(F.busy())
  tick(2) eq(#queries,sent+1)
  fire("AUCTION_HOUSE_PURCHASE_COMPLETED",5001)
  eq(F.purchased,1) check(F.running)
  tick(0.02) eq(#queries,sent+2)
  fire("ITEM_SEARCH_RESULTS_UPDATED",queries[#queries])
  eq(F.selected,codes[2]) eq(F.primary.action,"buy")
  click("Stopp") check(not F.running and not F.streaming)
  eq(F.results[codes[1]],nil) check(F.results[codes[2]].deal)
  eq(F.results[codes[3]],nil) eq(F.results[codes[4]],nil)
  eq(F.diag.pages,2) check(F.diag.first and F.diag.first<1)
  eq(F.diag.finished,now) check(F.diagnosis()[1]:find("Erster Treffer"))
  local verifiedItem=F.results[codes[2]].item
  local timing=F.diagnosis()[1]
  tick(5) eq(F.diagnosis()[1],timing)
  -- A new scan must not wait seven seconds for every unresponsive item.
  cmd("scan") tick(0.1) fire("AUCTION_HOUSE_BROWSE_RESULTS_UPDATED")
  tick(0.02) tick(0.02) tick(0.25)
  tick(7.2) tick(0.25) tick(7.2)
  check(not F.running) check(F.status:find("antwortet nicht"))
  for _,r in pairs(F.results) do check(r.failed and not r.deal) end
  eq(paid,1)
  -- The rolling limiter also covers price refreshes across scan boundaries.
  tick(61)
  local id=codes[2]
  local used=#queries
  local k=items[3002][1].itemKey
  F.results[id]={item=verifiedItem}
  for i=1,90 do
    F.start(id)
    tick(0.22) eq(#queries,used+i)
    fire("ITEM_SEARCH_RESULTS_UPDATED",k)
  end
  F.start(id) tick(0.22)
  eq(#queries,used+90) check(F.status:find("AH%-Limit"))
  tick(41) eq(#queries,used+91) fire("ITEM_SEARCH_RESULTS_UPDATED",k)
  check(not F.running) eq(paid,1)
  AH.PlaceBid=oldBuy
  fire("AUCTION_HOUSE_CLOSED") F.market=original F.results={}
end

-- Two real offers after leaving the mailbox. The first bag event arrives
-- while locked. The second item was collected with the standard mail UI.
do
  local original=ForeverFlipDB.markets[F.marketName]
  local bank={ledger={},orders={},history={}}
  ForeverFlipDB.markets[F.marketName]=bank F.market=bank
  local send=AH.PostItem
  local submitted={}
  function AH.PostItem(x,duration,count,bid,price)
    eq(duration,2) eq(count,1) eq(bid,nil) eq(price,51000)
    submitted[#submitted+1]=x.guid
    return false
  end
  local function order(n)
    local k=AH.MakeItemKey(n,43,701)
    local id=F.keyID(k)
    local o={key=k,id=id,name="Probe"..n.." des Bären",state="delivery",cost=20000,target=51000,owner=buyer}
    F.record(bank,id,1,o.cost,false)
    bank.orders[id]=o
    items[n]={}
    return o,{k=AH.MakeItemKey(n,0,0),guid="bag"..n,quality=2,stackCount=1,itemID=n,
      hyperlink="|cff1eff00|Hitem:"..n..":0:0:0:0:0:701:0|h["..o.name.."]|h|r"}
  end
  local a,x=order(8101)
  local b,y=order(8102)
  local function diag() return table.concat(F.saleInfo()," ") end
  inventory={} mails={{kind="buyer",link=x.hyperlink,price=20000}}
  fire("MAIL_SHOW") press("pickup")
  x.isLocked=true inventory={x} mails={}
  fire("BAG_UPDATE_DELAYED") check(F.busy()) eq(a.guid,nil)
  fire("MAIL_CLOSED") x.isLocked=false tick(1) eq(a.guid,x.guid) check(not F.busy())
  y.k=AH.MakeItemKey(8102,0,701)
  inventory={x,y}
  fire("AUCTION_HOUSE_SHOW") eq(F.primary.action,"prepare") eq(F.primary.saleID,a.id)
  click("Später") eq(F.primary.saleID,b.id)
  click("Später") eq(F.primary.action,"scan") check(diag():find("Zurückgestellt"))
  cmd("scan") check(F.running)
  click("Verkaufen") check(not F.running) eq(F.primary.saleID,a.id) eq(#submitted,0)
  x.k=AH.MakeItemKey(8101,43,702)
  tick() eq(F.primary.saleID,b.id) check(diag():find("Andere Variante"))
  x.k=AH.MakeItemKey(8101,41,701)
  tick() eq(F.primary.saleID,b.id)
  x.k=nil
  local good=x.hyperlink
  x.hyperlink=good:gsub("701","902") tick() eq(F.primary.saleID,b.id)
  x.hyperlink=good:gsub("Bären","Affen") tick() eq(F.primary.saleID,b.id)
  x.hyperlink=good x.isBound=true tick() eq(F.primary.saleID,b.id) check(diag():find("gebunden"))
  x.isBound=false x.quality=3 tick() eq(F.primary.saleID,b.id)
  x.quality=2 x.guid="swapped" tick() eq(F.primary.saleID,b.id) check(diag():find("Stückkennung"))
  x.guid=a.guid
  inventory={x,y,x} tick() eq(F.primary.saleID,b.id) check(diag():find("identische"))
  inventory={x,y} tick() eq(F.primary.saleID,a.id)
  cmd("buch") cmd("verkaufen") eq(F.primary.saleID,a.id)
  press("prepare") tick() fire("ITEM_SEARCH_RESULTS_UPDATED",a.key)
  inventory={y,x} press("post") eq(#submitted,0) eq(F.primary.action,"prepare")
  press("prepare") tick() fire("ITEM_SEARCH_RESULTS_UPDATED",a.key)
  press("post") eq(#submitted,1) eq(submitted[1],x.guid)
  inventory={y} fire("AUCTION_HOUSE_AUCTION_CREATED",8801)
  eq(a.state,"listed") eq(F.primary.saleID,b.id) eq(b.guid,nil)
  press("prepare") eq(b.guid,y.guid) tick() fire("ITEM_SEARCH_RESULTS_UPDATED",b.key)
  press("post") eq(#submitted,2) eq(submitted[2],y.guid)
  inventory={} fire("AUCTION_HOUSE_AUCTION_CREATED",8802)
  eq(b.state,"listed") eq(F.primary.action,"wait") check(not F.primary.enabled)
  check(diag():find("Bereits eingestellt"))
  local c,z=order(8103)
  check(diag():find("Post prüfen"))
  c.owner="other" inventory={z} tick() eq(F.primary.action,"wait") check(diag():find("anderem Charakter"))
  c.owner=buyer z.quality=nil
  check(diag():find("Qualität"))
  C_Item.GetItemQuality=function() return 2 end
  tick() eq(F.primary.action,"prepare") C_Item.GetItemQuality=nil
  inventory={} cmd("diagnose") click("Neuer Scan") check(F.running)
  fire("AUCTION_HOUSE_CLOSED")
  AH.PostItem=send
  ForeverFlipDB.markets[F.marketName]=original F.market=original
end


-- New end-to-end Easy-mode regression: automation may query only, not
-- purchase, take mail, or list a single item without a user click.
do
  local original=ForeverFlipDB.markets[F.marketName]
  local bank={ledger={},orders={},history={},names={},journal={}}
  ForeverFlipDB.markets[F.marketName]=bank F.market=bank
  local sendBrowse,sendBid,sendPost,takeItem,takeMoney=AH.SendBrowseQuery,AH.PlaceBid,AH.PostItem,TakeInboxItem,TakeInboxMoney
  local browseCount,bidCount,postCount,mailCount,postedPrice=0,0,0,0,nil
  AH.SendBrowseQuery=function(q) browseCount=browseCount+1 sendBrowse(q) end
  AH.PlaceBid=function() bidCount=bidCount+1 end
  AH.PostItem=function(_,_,_,_,price) postCount=postCount+1 postedPrice=price return false end
  TakeInboxItem=function() mailCount=mailCount+1 end
  TakeInboxMoney=function() mailCount=mailCount+1 end
  inventory={} mails={} browse={} ready=true full=true combat=false cash=1200000
  F.cfg.capital=1000000 F.cfg.budget=100000 F.cfg.profit=2000 F.cfg.roi=15
  F.cfg.fromLevel=nil F.cfg.toLevel=nil F.cfg.suffix=nil
  F.cfg.easy=true F.cfg.autoScan=true F.cfg.rescanSeconds=60 F.cfg.preferredOnly=true
  tick(62) fire("AUCTION_HOUSE_SHOW")
  check(not F.running) tick(1.2) check(F.running,"automatic scan when AH opens")
  tick(1.2) eq(browseCount,1)
  click("Auto pausieren") check(not F.running)
  tick(75) eq(browseCount,1) check(not F.running)
  click("Auto fortsetzen") tick(1.2) check(F.running)
  tick(1.2) eq(browseCount,2)
  -- Complete empty browse, including fallback wide query, then wait for
  -- the next cadence rather than immediately restart.
  fire("AUCTION_HOUSE_BROWSE_RESULTS_UPDATED") tick(1.2) eq(browseCount,3)
  fire("AUCTION_HOUSE_BROWSE_RESULTS_UPDATED") tick(1.2) tick(1.2) check(not F.running)
  tick(20) check(not F.running) eq(browseCount,3)
  tick(61) check(F.running)
  click("Auto pausieren") check(not F.running)
  -- More options can be changed without commands; invalid settings are
  -- rejected atomically and switching mode does not delete history.
  click("Optionen") local start=#edits-7
  edits[start+7]:SetText("10") click("Speichern") eq(F.cfg.rescanSeconds,60)
  edits[start+7]:SetText("90") edits[start+6]:SetText("Schattenzorn, Affe")
  click("Speichern") eq(F.cfg.rescanSeconds,90) eq(F.cfg.suffix,"schattenzorn, affe")
  click("Experte") eq(F.cfg.easy,false) click("Easy-Modus") eq(F.cfg.easy,true)
  fire("AUCTION_HOUSE_CLOSED")
  eq(bidCount,0) eq(postCount,0) eq(mailCount,0)
  -- Earmarked purchases show the next unambiguous letter. After pickup
  -- the same tracked GUID is preflighted at the exact planned price.
  local function order(n,known)
    local k=AH.MakeItemKey(n,43,701)
    local id=F.keyID(k)
    local o={key=k,id=id,name="Probe"..n.." des Bären",state="delivery",cost=20000,target=51000,owner=buyer}
    F.record(bank,id,1,o.cost,false) bank.orders[id]=o
    local guid="bag"..n
    local x={k=k,guid=guid,quality=2,stackCount=1,itemID=n,
      hyperlink="|Hitem:"..n..":0:0:0:0:0:701:0|h["..o.name.."]|h"}
    if known then o.guid=guid end
    items[n]={}
    return o,x
  end
  local a,x=order(9101,false)
  local b,y=order(9102,false)
  mails={{kind="buyer",link=x.hyperlink,price=20000},{kind="buyer",link=y.hyperlink,price=20000}}
  fire("MAIL_SHOW") local _,act=F.offer("deals") eq(act.kind,"pickup") eq(act.remaining,2)
  tick(3) eq(mailCount,0) press("pickup") eq(mailCount,1)
  inventory={x} mails={mails[2]} fire("BAG_UPDATE_DELAYED") eq(a.guid,x.guid)
  local _,nextMail=F.offer("deals") eq(nextMail.kind,"pickup") eq(nextMail.remaining,1)
  tick(2) eq(mailCount,1)
  fire("MAIL_CLOSED") fire("AUCTION_HOUSE_SHOW")
  tick(1.2) check(F.running,"known pickup automatically preflighted")
  tick(1.2) fire("ITEM_SEARCH_RESULTS_UPDATED",a.key)
  tick(1.2) eq(F.primary.action,"post") eq(postCount,0)
  local _,quote=F.offer("deals") eq(quote.price,a.target)
  press("post") eq(postCount,1) inventory={} fire("AUCTION_HOUSE_AUCTION_CREATED",99101)
  eq(a.state,"listed")
  -- A manually picked-up unidentified GUID cannot be auto-posted or
  -- even silently associated: user needs a separate assignment click.
  inventory={y} tick(3) eq(F.primary.action,"prepare") eq(b.guid,nil)
  check(not F.running) eq(postCount,1) eq(bidCount,0)
  -- A pre-existing buy journal without an order is recoverable only
  -- from its recorded target, and only after explicit bag association.
  local c,z=order(9103,false)
  bank.orders[c.id]=nil bank.ledger[c.id]=nil
  table.remove(bank.journal)
  bank.names[c.id]=c.name
  F.record(bank,c.id,1,20000,false,{target=43700,planQty=1,planCost=20000,forecast=20000,deposit=300})
  eq(F.savedTarget(c.id),43700)
  inventory={z}
  items[9103]={{itemKey=c.key,auctionID=199123,quantity=1,buyoutAmount=21000}}
  F.cfg.roi=500
  tick(2) eq(F.primary.action,"recover") check(not F.running) eq(bank.orders[c.id],nil)
  eq(postCount,1)
  press("recover") check(bank.orders[c.id]) eq(bank.orders[c.id].target,43700)
  tick(1.2) fire("ITEM_SEARCH_RESULTS_UPDATED",c.key)
  tick(1.2) eq(F.primary.action,"post")
  local _,legacyQuote=F.offer("deals")
  eq(legacyQuote.price,43700) check(legacyQuote.warning:find("Konkurrenz"))
  eq(postCount,1)
  press("post") eq(postCount,2) eq(postedPrice,43700)
  inventory={} fire("AUCTION_HOUSE_AUCTION_CREATED",99103)
  -- No recorded sale target: never invent one or create a recovery order.
  local d,w=order(9104,false) bank.orders[d.id]=nil inventory={w}
  tick(2) eq(F.savedTarget(d.id),nil) eq(bank.orders[d.id],nil)
  check(F.primary.action~="recover") eq(postCount,2)
  fire("AUCTION_HOUSE_CLOSED")
  AH.SendBrowseQuery,AH.PlaceBid,AH.PostItem,TakeInboxItem,TakeInboxMoney=sendBrowse,sendBid,sendPost,takeItem,takeMoney
  ForeverFlipDB.markets[F.marketName]=original F.market=original
end
-- Market learning is conservative without data, rises with several
-- fast sales and penalizes overdue or loss-making stock.
do
  local d={cost=20000,net=15000,dep=300}
  local p0,day0,c0=F.opportunity({},d)
  eq(p0,0.5) eq(c0,0)
  local win,dayWin=F.opportunity({soldCount=8,quick=8,medianDuration=21600},d)
  local loss,dayLoss=F.opportunity({soldCount=8,quick=1,waiting=3,medianDuration=172800},d)
  check(win>p0 and loss<p0) check(dayWin>day0 and dayLoss<day0)
  local lone=F.opportunity({soldCount=1,quick=1},d)
  check(lone<win and lone>p0)
end


-- Native mail client / other mail addon: no ForeverFlip action pending.
do
  local original=ForeverFlipDB.markets[F.marketName]
  local bank={ledger={},orders={},history={},names={},journal={}}
  ForeverFlipDB.markets[F.marketName]=bank F.market=bank
  local function order(n,suffix,name)
    local k=AH.MakeItemKey(n,43,suffix)
    local id=F.keyID(k)
    local o={key=k,id=id,name=name,state="delivery",cost=20000,target=51000,owner=buyer}
    F.record(bank,id,1,o.cost,false) bank.orders[id]=o
    -- Modern random bonus encoded in link; bag API leaves itemSuffix at 0.
    local x={k=AH.MakeItemKey(n,43,0),guid="manual"..n..":"..suffix,quality=2,stackCount=1,itemID=n,
      hyperlink="|Hitem:"..n..":0:0:0:0:0:0:0:0:0:0:0:1:"..suffix.."|h["..name.."]|h"}
    items[n]={}
    return o,x
  end
  local a,x=order(9201,14327,"Probe9201 des Kanalisierers")
  local b,y=order(9201,14325,"Probe9201 des Zauberers")
  F.cfg.autoScan=false F.cfg.easy=true
  inventory={} mails={{kind="buyer",link=x.hyperlink,price=20000},{kind="buyer",link=y.hyperlink,price=20000}}
  fire("MAIL_SHOW")
  -- Native mail pickup can report inbox change first and bag change later;
  -- no call to F.press, TakeInboxItem or purchase API took place.
  mails={} fire("MAIL_INBOX_UPDATE")
  inventory={x,y} fire("BAG_UPDATE_DELAYED")
  eq(a.guid,x.guid) eq(b.guid,y.guid)
  fire("MAIL_CLOSED") fire("AUCTION_HOUSE_SHOW")
  eq(F.primary.action,"prepare") eq(F.primary.saleID,a.id<b.id and a.id or b.id)
  fire("AUCTION_HOUSE_CLOSED")
  -- Old manual pickup predating the mailbox observer: unique full
  -- item name / base ID is offered for explicit confirmation, not auto-post.
  local c,z=order(9202,14338,"Probe9202 des heiligen Zorns")
  inventory={z}
  fire("AUCTION_HOUSE_SHOW")
  eq(F.primary.action,"prepare") eq(F.primary.saleID,c.id) eq(c.guid,nil)
  fire("AUCTION_HOUSE_CLOSED")
  -- Bag event first, then mail event: GUID is not accepted while matching
  -- letter still exists. Unrelated previously held identical items are
  -- never claimed as a new pickup just because the invoice disappears.
  local d,w=order(9203,14339,"Probe9203 des Naturzorns")
  inventory={} mails={{kind="buyer",link=w.hyperlink,price=20000}}
  fire("MAIL_SHOW") inventory={w} fire("BAG_UPDATE_DELAYED") eq(d.guid,nil)
  mails={} fire("MAIL_INBOX_UPDATE") eq(d.guid,w.guid)
  fire("MAIL_CLOSED")
  local e,q=order(9204,14335,"Probe9204 des arkanen Zorns")
  inventory={q} mails={{kind="buyer",link=q.hyperlink,price=20000}}
  fire("MAIL_SHOW") mails={} fire("MAIL_INBOX_UPDATE") eq(e.guid,nil)
  fire("MAIL_CLOSED")
  local g,v=order(9205,14327,"Probe9205 des Kanalisierers")
  inventory={} mails={{kind="buyer",link=v.hyperlink,price=20000},{kind="buyer",link=v.hyperlink,price=20000}}
  fire("MAIL_SHOW") mails={mails[2]} inventory={v} fire("MAIL_INBOX_UPDATE")
  mails={} fire("MAIL_INBOX_UPDATE") fire("BAG_UPDATE_DELAYED") eq(g.guid,nil)
  fire("MAIL_CLOSED")
  local h,u=order(9206,14325,"Probe9206 des Zauberers")
  inventory={} mails={{kind="buyer",link=u.hyperlink,price=20000}}
  fire("MAIL_SHOW") u.hyperlink=u.hyperlink:gsub("14325","14327")
  inventory={u} mails={} fire("MAIL_INBOX_UPDATE") fire("BAG_UPDATE_DELAYED") eq(h.guid,nil)
  fire("MAIL_CLOSED")
  -- A delayed bag update after closing the mailbox is still detected.
  local j,t=order(9207,14327,"Probe9207 des Kanalisierers")
  inventory={} mails={{kind="buyer",link=t.hyperlink,price=20000}}
  fire("MAIL_SHOW") mails={} fire("MAIL_INBOX_UPDATE") fire("MAIL_CLOSED")
  inventory={t} fire("BAG_UPDATE_DELAYED") eq(j.guid,t.guid)
  ForeverFlipDB.markets[F.marketName]=original F.market=original
end

-- Delayed bag availability during background browse, native expired return,
-- one fee even if the client repeats events, and a paged sales overview.
do
  local saved=ForeverFlipDB.markets[F.marketName]
  local bank={orders={},ledger={},history={}}
  ForeverFlipDB.markets[F.marketName]=bank F.market=bank
  F.cfg.autoScan=true F.cfg.easy=true
  local function make(n)
    local k=AH.MakeItemKey(n,43,701)
    local id=F.keyID(k)
    local o={key=k,id=id,name="Probe"..n.." des Bären",state="delivery",cost=20000,target=51000,owner=buyer}
    F.record(bank,id,1,o.cost,false) bank.orders[id]=o
    return o,{k=k,itemID=n,quality=2,stackCount=1,guid="delayed"..n,
      hyperlink="|Hitem:"..n..":0:0:0:0:0:701:0|h["..o.name.."]|h"}
  end
  local o,x=make(9290)
  x.isLocked=true inventory={x} mails={}
  fire("AUCTION_HOUSE_SHOW") tick(1.2) tick(1.2)
  check(F.running)
  x.isLocked=false fire("BAG_UPDATE_DELAYED") tick()
  check(not F.running) eq(F.primary.action,"prepare") eq(F.primary.saleID,o.id)
  fire("AUCTION_HOUSE_CLOSED")
  o.guid=x.guid o.state="listed" o.deposit=300 o.posted=3256
  inventory={} mails={{link=x.hyperlink,subject=AUCTION_EXPIRED_MAIL_SUBJECT:format(o.name)}}
  fire("MAIL_SHOW") inventory={x} fire("BAG_UPDATE_DELAYED") eq(o.state,"listed")
  mails={} fire("MAIL_INBOX_UPDATE") fire("BAG_UPDATE_DELAYED") fire("MAIL_INBOX_UPDATE")
  fire("MAIL_CLOSED") fire("AUCTION_HOUSE_SHOW")
  eq(o.state,"delivery") eq(F.primary.action,"prepare") eq(bank.ledger[o.id].earned,-300)
  eq(#bank.journal,2) eq(o.target,51000)
  fire("AUCTION_HOUSE_CLOSED")
  F.cfg.autoScan=false
  for i=1,7 do
    local a,b=make(9290+i)
    inventory[#inventory+1]=b
    if i==4 then a.target=nil end
    if i==5 then b.isLocked=true end
  end
  fire("AUCTION_HOUSE_SHOW") click("Verkaufen")
  local lines,overview=F.saleInfo()
  eq(#overview,8) eq(overview[5].price,"fehlt") check(not overview[5].canSelect)
  eq(overview[6].price,F.money(51000)) check(not overview[6].canSelect)
  check(lines[7]:find("gesperrt")) check(lines[7]:find("5g"))
  local _,spare=make(9390)
  bank.orders["9390:43:701"]=nil bank.ledger["9390:43:701"]=nil
  table.remove(bank.journal)
  inventory[#inventory+1]=spare
  local _,withExtra=F.saleInfo()
  eq(#withExtra,9) eq(withExtra[9].price,"-") check(not withExtra[9].canSelect)
  check(withExtra[9].msg:find("kein offener Kauf"))
  eq(F.primary.saleID,o.id)
  click(">") eq(F.salePage,2) click("Wählen")
  eq(F.salePage,1) eq(F.primary.saleID,"9296:43:701") eq(F.primary.action,"prepare")
  click("Später") eq(F.primary.saleID,o.id)
  fire("AUCTION_HOUSE_CLOSED")
  -- A pre-existing item plus a disappeared return is not a new return.
  o.state="listed" mails={{link=x.hyperlink,subject=AUCTION_EXPIRED_MAIL_SUBJECT:format(o.name)}}
  fire("MAIL_SHOW") mails={} fire("MAIL_INBOX_UPDATE") fire("MAIL_CLOSED")
  eq(o.state,"listed") eq(bank.ledger[o.id].earned,-300)
  inventory={} ForeverFlipDB.markets[F.marketName]=saved F.market=saved
end

print("PASS",checks,"checks")
