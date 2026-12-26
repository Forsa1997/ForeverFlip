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
  else eq(#q.itemClassFilters,1) eq(q.itemClassFilters[1].classID,1) end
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
-- item after a slot swap, never post below the agreed margin.
F.record(m,gid,1,20000,false)
m.orders[gid]=o o.guid=nil o.state="delivery"
inventory={{k=key,quality=2,stackCount=1,itemID=1,guid="manual"}}
items[1]={{itemKey=key,auctionID=903,buyoutAmount=21000,quantity=1}}
press("prepare") tick() fire("ITEM_SEARCH_RESULTS_UPDATED",key)
eq(o.guid,"manual") eq(F.primary.action,"prepare") eq(posts,2)
items[1]={}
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
    check(x.net>=2000 and x.roi>=35)
    eq(x.net,x.target-math.ceil(x.target*5/100)-pay-300)
  end
end
check(validCount>200)

print("PASS",checks,"checks")
