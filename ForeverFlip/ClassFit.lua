local _,F=...
-- W Warrior, P Paladin, H Hunter, R Rogue, T Priest, S Shaman,
-- M Mage, L Warlock, D Druid. A fit is a hypothesis, never a price.
local names={W="Krieger",P="Paladin",H="Jäger",R="Schurke",T="Priester",
  S="Schamane",M="Magier",L="Hexenmeister",D="Druide"}
local tokens={W="WARRIOR",P="PALADIN",H="HUNTER",R="ROGUE",T="PRIEST",
  S="SHAMAN",M="MAGE",L="WARLOCK",D="DRUID"}
local all="WPHRTSMLD"
local weapons={
  [0]="WPHRS",[1]="WPHS",[2]="HWR",[3]="HWR",[4]="WPRTSD",[5]="WPSD",
  [6]="WPHD",[7]="WPHRML",[8]="WPH",[10]="WHSTMLD",[13]="WHRSD",
  [15]="WHRTSMLD",[16]="HWR",[18]="HWR",[19]="TLM"
}
local kinds={[0]="Axt",[1]="Zweihandaxt",[2]="Bogen",[3]="Gewehr",[4]="Streitkolben",
  [5]="Zweihandkolben",[6]="Stangenwaffe",[7]="Schwert",[8]="Zweihandschwert",
  [10]="Stab",[13]="Faustwaffe",[15]="Dolch",[16]="Wurfwaffe",[18]="Armbrust",[19]="Zauberstab"}
local armor={[1]="Stoff",[2]="Leder",[3]="Kette",[4]="Platte",[6]="Schild"}
local generic={INVTYPE_CLOAK="Umhang",INVTYPE_NECK="Hals",INVTYPE_FINGER="Ring",
  INVTYPE_TRINKET="Schmuck",INVTYPE_HOLDABLE="Nebenhand"}
local roles={
  shadow="LT",frost="MS",fire="MLS",nature="DS",arcane="MD",holy="PT",
  healing="TPDS",magic="MLTDSP",eagle="MLTDSPH",knight="P",
  bear="WPDS",tiger="RWDSP",monkey="HRDS",protection="WPD",spirit="TDPSML",
  intellect="MTLDSHP",agility="HRDS",strength="WPDSR",power="HRWDSP",owl="MTLDSP"
}
local function has(list,k) return list and list:find(k,1,true) end
local function wear(v)
  local sub,level=v.sub,v.req or 0
  if v.class==2 then
    local primary=weapons[sub]
    if sub==2 or sub==3 or sub==18 then primary="H" end
    return weapons[sub],primary,kinds[sub]
  end
  if generic[v.slot] then return all,all,generic[v.slot] end
  if sub==6 then return "WPS","WPS",armor[sub] end
  if sub==4 then return "WP","WP",armor[sub] end
  if sub==3 then return level>=40 and "WPHS" or "WP",level>=40 and "HS" or "WP",armor[sub] end
  if sub==2 then return "WPHRSD",level>=40 and "RD" or "RHDS",armor[sub] end
  if sub==1 then return all,"TML",armor[sub] end
end
local function plain(s)
  if type(s)~="string" then return "" end
  return s:gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r","")
end
local function restriction(s)
  local list=s:match("^%s*Klassen?%s*:%s*(.+)") or s:match("^%s*Classes%s*:%s*(.+)")
  if not list then return end
  local found=""
  for key,token in pairs(tokens) do
    local male=(LOCALIZED_CLASS_NAMES_MALE or {})[token]
    local female=(LOCALIZED_CLASS_NAMES_FEMALE or {})[token]
    if has(list,names[key]) or has(list:upper(),token) or (male and has(list,male))
      or (female and has(list,female)) then found=found..key end
  end
  return found
end
-- Use the weapon DPS line only. A damage school on the wand's attack
-- does not imply a bonus to player spells.
function F.inspectGear(v,link)
  if not link or not C_TooltipInfo or not C_TooltipInfo.GetHyperlink then return end
  local ok,tip=pcall(C_TooltipInfo.GetHyperlink,link)
  if not ok or not tip or not tip.lines then return end
  for _,line in ipairs(tip.lines) do
    local s=plain(line.leftText)
    local limit=restriction(s)
    if limit then v.allow=limit end
    if v.class==2 then
      local text=s:lower()
      local n=text:match("(%d+[.,]?%d*)%s+schaden pro sekunde")
        or text:match("(%d+[.,]?%d*)%s+damage per second")
        or text:match("(%d+[.,]?%d*)%s+dps%f[%A]")
      local d=n and tonumber((n:gsub(",",".")))
      if d and d>0 then v.dps=d end
    end
  end
end
function F.classFit(v)
  local can,preferred,label=wear(v)
  v.kind=label or "Ausrüstung"
  v.wand=v.class==2 and v.sub==19
  local profile=roles[v.profile]
  local preferredNames,otherNames={},{}
  if can then
    for key in (profile or can):gmatch(".") do
      if has(can,key) and (not v.allow or has(v.allow,key)) then
        local list=has(preferred,key) and preferredNames or otherNames
        list[#list+1]=names[key]
      end
    end
  end
  local best=#preferredNames>0 and preferredNames or otherNames
  v.excluded=can and #best==0 or false
  v.buyers=table.concat(best,", ")
  v.fit=0
  if not v.excluded and #best>0 then
    if profile then v.fit=#preferredNames>0 and 2 or 1 end
    if v.wand then
      v.fit=v.fit+1
      if v.req>0 and v.req<=30 then v.fit=v.fit+1 end
      if v.dps and v.dpsRef then
        if v.dps<v.dpsRef*0.9 then v.fit=v.fit-2
        elseif v.dps>v.dpsRef*1.1 then v.fit=v.fit+1 end
      end
    elseif v.class==2 and #preferredNames>0 and profile then v.fit=v.fit+1 end
    if v.slow then v.fit=v.fit-3 elseif v.fast then v.fit=v.fit+1 end
  end
  return not v.excluded
end
function F.fitLabel(v)
  local t=v.kind or "Ausrüstung"
  if v.dps then t=t..(" · %.1f DPS"):format(v.dps) end
  if not v.buyers or v.buyers=="" then return t.." · Klasse unklar" end
  if not roles[v.profile] and not v.wand then return t.." · Attributprofil unklar" end
  return t.." · Passend für "..v.buyers..(v.slow and " · Langsamer Absatz" or "")
end
-- The same ordering is used before the 30-query limit and in the UI.
function F.priority(v,d,now)
  local p,daily,confidence=F.opportunity(v,d)
  local learned=0
  if daily and confidence>0 then
    -- Rank by conservative gold/day relative to tied-up capital.
    -- Bounded influence preserves safe prior ranking with sparse data.
    learned=math.max(-6,math.min(6,(p-0.5)*8+daily/math.max(1,d.cost)*6))*confidence
  end
  return (v.fit or 0)+(F.special(v,d) and 2 or 0)+(v.soldMedian and 2 or 0)+learned
    -(F.risk(v.id,now) and 10 or 0)
end
