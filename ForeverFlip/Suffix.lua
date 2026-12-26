local _,F=...
-- Auctioneer Salary, 04:29. Tenths, indexed by armor subclass.
-- A blank cell means unknown. Never apply cloth prices to weapons or jewelry.
local matrix={
  shadow={105}, magic={53}, healing={41,17,16,20}, frost={38},
  knight={[3]=20,[4]=32}, holy={[3]=28,[4]=31},
  bear={[2]=14,[3]=31,[4]=20}, tiger={[2]=25,[3]=21,[4]=19},
  monkey={[2]=22,[3]=12}, protection={9,6,8,9}, spirit={9,6,8,9}
}
local aliases={
  intellect={"of intellect","der intelligenz"},agility={"of agility","der beweglichkeit"},
  strength={"of strength","der stärke"},power={"of power","der angriffskraft"},
  owl={"of the owl","der eule"},
  shadow={"shadow wrath","schattenzorn","schattigen zorn","schattenschaden","schattenwut","schattenfuror"},
  magic={"of magic","der magie","zaubermacht","zauberkraft"},
  healing={"of healing","der heilung","heilkraft"},
  frost={"frozen wrath","frostigen zorn","gefrorenen zorn","frostzorn","eiszorn","frostschaden","frostwut","frostfuror"},
  knight={"of the knight","des ritters"}, holy={"holy wrath","heiligen zorns","heiligen zorn","heiligzorn","heiligschaden","heiligen wut"},
  bear={"of the bear","des bären","des baeren"}, tiger={"of the tiger","des tigers"},
  monkey={"of the monkey","des affen"}, protection={"of protection","des schutzes","des schutz"},
  spirit={"of spirit","der willenskraft"}, eagle={"of the eagle","des adlers"},
  fire={"fiery wrath","feurigen zorn","feuerzorn","feuerschaden"}, nature={"nature's wrath","naturzorn","naturschaden"},
  arcane={"arcane wrath","arkanen zorn","arkanschaden"}
}
local function byName(s)
  s=s:lower():gsub("Ä","ä")
  for id,words in pairs(aliases) do
    for _,word in ipairs(words) do if s:find(word,1,true) then return id end end
  end
end
local function readStats(link)
  local get=C_Item.GetItemStats or GetItemStats
  if not link or not get then return end
  local ok,s=pcall(get,link)
  if not ok or type(s)~="table" then return end
  local function value(key)
    return tonumber(s["ITEM_MOD_"..key.."_SHORT"] or s["ITEM_MOD_"..key]) or 0
  end
  for _,school in ipairs({"shadow","frost","holy","fire","nature","arcane"}) do
    local x=math.max(value("DAMAGE_DONE_"..school:upper()),value(school:upper().."_DAMAGE"))
    if x>0 then return school,x end
  end
  local heal=value("SPELL_HEALING_DONE")
  local spell=math.max(value("SPELL_POWER"),value("SPELL_DAMAGE_DONE"))
  if heal>spell then return "healing",heal end
  if spell>0 then return "magic",spell end
  local a,b,c,i=value("AGILITY"),value("STAMINA"),value("STRENGTH"),value("INTELLECT")
  if a>0 and b>0 and c+i==0 then return "monkey",a+b end
  if c>0 and b>0 and a+i==0 then return "bear",c+b end
  if c>0 and a>0 and b+i==0 then return "tiger",c+a end
  if b>0 and i>0 and a+c==0 then return "eagle",b+i end
  if i>0 and a+b+c==0 then return "intellect",i end
  if a>0 and b+c+i==0 then return "agility",a end
  if c>0 and a+b+i==0 then return "strength",c end
end
function F.profile(suffix,link,class,sub)
  local named=byName(suffix)
  local measured,amount=readStats(link)
  -- A named random property takes precedence over innate secondary stats.
  local id=named or measured
  if not id then return end
  local row=class==4 and matrix[id]
  return id,row and row[sub] and row[sub]/10 or nil,id==measured and amount or nil
end
function F.linkMatches(v,link)
  return link and tonumber(link:match("item:(%d+)"))==v.key.itemID and link:match("%[(.-)%]")==v.name
end

-- Normalize other suffixes down, never up. Don't use the proposed purchase
-- to price itself. Keep one observation per sibling or unrelated base item.
local function baseline(list,v,same)
  local low,values={},{}
  for _,o in ipairs(list) do
    local other=o.key.itemID~=v.key.itemID
    local usable=same and not other and o.level==v.level and o.req==v.req
      or not same and other and math.abs(o.level-v.level)<=4 and math.abs(o.req-v.req)<=4
    if usable and o.suffix~=v.suffix and o.profile~=v.profile then
      local key=same and o.suffix or o.key.itemID
      low[key]=math.min(low[key] or math.huge,math.floor(o.price/math.max(1,o.seed or 1)))
    end
  end
  for _,price in pairs(low) do values[#values+1]=price end
  table.sort(values)
  return values[math.ceil(#values/2)],#values
end
function F.estimate(scan,v,now)
  if not v.seed then return end
  local base,n=baseline(scan.bases[v.key.itemID],v,true)
  local near,count=baseline(scan.slots[v.slotGroup],v,false)
  local source="Grunditem"
  if not base and count>=3 then base,n,source=near,count,"Vergleichsgruppe" end
  if not base or base<=0 then return end
  if count>=3 then base=math.min(base,near) end
  local factor,sales=F.multiplier(v,now)
  v.basis,v.basisN,v.source=base,n,source
  v.factor,v.factorSales=factor,sales
  return math.floor(base*factor)
end
