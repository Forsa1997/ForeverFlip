local _,F=...
local floor,max,min=math.floor,math.max,math.min
local cachedMarket,stats,greenSales,ratios,openGroups
local function reset() cachedMarket=nil end

-- Copy the model output at the time the booking dialog opens. Do not retain
-- a mutable result row or guess which quote a manual trade belonged to.
function F.quote(r)
  if not r or not r.deal or r.pending then return end
  local d,v=r.deal,r.item
  return {scan=r.time,ref=r.ref,samples=r.samples or 0,low=r.low,planQty=d.qty,
    planCost=d.cost,target=d.target,fee=d.fees,deposit=d.dep,forecast=d.net,
    ask=d.ask,depth=d.depth,roi=d.roi,stale=r.stale and 1 or 0,
    category="gear",buyers=v.buyers,fit=v.fit,dps=v.dps,quick=v.quick,waiting=v.waiting,profile=v.profile,profileKey=v.profileKey,points=v.points,
    basis=v.basis,source=v.source,model=v.model,seed=v.seed,factor=v.factor,factorSales=v.factorSales,
    suffix=v and not v.bag and v.suffix or nil, level=v and v.level,
    group=v and not v.bag and v.group or nil, required=v and v.req,
    siblings=v and v.normal, learned=v and v.soldMedian, completed=v and v.soldCount,
    budget=F.cfg.budget,minProfit=F.cfg.profit,minROI=F.cfg.roi,maxQty=F.cfg.quantity}
end

-- Journal entries include the before/after amounts for the original weighted
-- cost ledger. No 1.0.0 transaction timestamps or trade counts are inferred.
function F.record(market,id,units,total,isSale,quote)
  local kind=isSale=="fee" and "fee" or (isSale and "sell" or "buy")
  if type(units)~="number" or units~=floor(units) or units>1000000
    or (kind=="fee" and units~=0) or (kind~="fee" and units<1)
    or type(total)~="number" or total<0 or total~=floor(total) or total>100000000000
    or (kind~="sell" and total==0) then return nil,"Ungültige Menge oder Summe" end
  local old=market.ledger[id]
  local p=old or {qty=0,cost=0,earned=0}
  if (kind=="sell" and units>p.qty) or (kind=="fee" and p.qty==0) then
    return nil,"Zu wenig gebuchter Bestand"
  end
  local log=market.journal or {}
  local e={id=id,kind=kind,at=GetServerTime(),qty=units,amount=total,
    oldQty=p.qty,oldCost=p.cost,oldEarned=p.earned,created=not old,
    name=F.name(id),version="1.9.1",cut=F.cut}
  local gain=0
  if kind=="buy" then
    if quote then
      for k,v in pairs(quote) do e[k]=v end
      -- A prediction for a different lot size is not a comparable forecast.
      if e.planQty==units then e.expected=e.forecast+e.planCost-total end
    end
    p.qty,p.cost=p.qty+units,p.cost+total
  elseif kind=="sell" then
    local basis=units==p.qty and p.cost or floor(p.cost*units/p.qty)
    gain=total-basis
    p.qty,p.cost=p.qty-units,p.cost-basis
  else
    gain=-total
  end
  p.earned=p.earned+gain
  e.afterQty,e.afterCost,e.gain=p.qty,p.cost,gain
  market.ledger[id]=p
  if p.qty==0 and market.orders and market.orders[id] then
    e.closedOrder=market.orders[id] market.orders[id]=nil
  end
  log[#log+1]=e
  market.journal=log
  reset()
  return gain
end

function F.undo(m)
  local log=m.journal
  local e=log and log[#log]
  if not e then return nil,"Keine neue Buchung vorhanden." end
  local p=m.ledger[e.id]
  if not p or p.qty~=e.afterQty or p.cost~=e.afterCost or p.earned~=e.oldEarned+e.gain then
    return nil,"Buchung passt nicht zum Bestand."
  end
  if e.created then m.ledger[e.id]=nil
  else p.qty,p.cost,p.earned=e.oldQty,e.oldCost,e.oldEarned end
  if e.closedOrder then m.orders[e.id]=e.closedOrder
  elseif e.kind=="buy" and e.oldQty==0 and m.orders then m.orders[e.id]=nil end
  table.remove(log)
  reset()
  return e
end

-- A cycle starts at zero stock and ends when the last unit is booked out.
-- Rebuys and partial sales never create duplicate learning observations.
local function rebuild(m)
  stats={} greenSales={} ratios={}
  for id,p in pairs(m.ledger) do
    stats[id]={n=0,wins=0,profit=0,cost=0,seconds=0,compared=0,delta=0,
      recent={},stock=p.qty}
  end
  for _,e in ipairs(m.journal or {}) do
    local s=stats[e.id]
    if s then
      local c=s.open
      if not c then
        c={start=e.at,legacy=e.oldQty>0,spent=0,net=0,expected=0,fees=0}
        s.open=c
      end
      c.net=c.net+e.gain
      if e.kind=="buy" then
        if c.spent==0 and e.category=="gear" and e.qty==1 and e.group then
          c.group,c.level,c.req=e.group,e.level,e.required
          c.profileKey,c.basis=e.profileKey,e.basis
        else
          c.group=nil
        end
        c.spent=c.spent+e.amount
        if c.expected and e.expected then c.expected=c.expected+e.expected else c.expected=nil end
      elseif e.kind=="fee" then c.fees=c.fees+e.amount end
      if e.afterQty==0 then
        s.open=nil
        if not c.legacy and c.spent>0 then
          c.duration=max(0,e.at-c.start)
          c.finish=e.at
          if c.group and c.level and c.req then
            local sales=greenSales[c.group] or {}
            greenSales[c.group]=sales
            sales[#sales+1]=c
            if c.profileKey and c.basis and c.basis>0 and e.kind=="sell" and e.qty==1 then
              local t=ratios[c.profileKey] or {}
              ratios[c.profileKey]=t
              -- Convert a net payout back to an approximate gross price.
              t[#t+1]={at=e.at,value=e.amount*100/((100-e.cut)*c.basis)}
            end
          end
          s.n=s.n+1
          s.wins=s.wins+(c.net>0 and 1 or 0)
          s.profit=s.profit+c.net
          s.cost=s.cost+c.spent
          s.seconds=s.seconds+c.duration
          if c.expected then
            s.delta=s.delta+c.net-c.expected
            s.compared=s.compared+1
          end
          s.last=c
          local t=s.recent
          t[#t+1]=c
          if #t>20 then table.remove(t,1) end
        end
      end
    end
  end
  openGroups={}
  for _,s in pairs(stats) do
    local c=s.open
    if c and c.group and c.level and c.req and not c.legacy then
      local t=openGroups[c.group] or {}
      openGroups[c.group]=t
      t[#t+1]=c
    end
  end
  cachedMarket=m
end
-- Blend the lower median of our own completed sales into the initial
-- estimate. A single high resale cannot raise it. Zero receipts count.
function F.multiplier(v,now)
  if cachedMarket~=F.market then rebuild(F.market) end
  local t=ratios[v.profileKey] or {}
  local values={}
  for i=#t,1,-1 do
    if t[i].at<=now and now-t[i].at<=60*86400 then
      values[#values+1]=t[i].value
      if #values==20 then break end
    end
  end
  local n=#values
  local initial=v.seed<1 and v.seed or min(3,1+(v.seed-1)*0.5)
  if n<3 then return initial,n end
  table.sort(values)
  local weight=min(n/8,1)
  return initial*(1-weight)+min(5,values[math.ceil(n/2)])*weight,n
end
function F.stats(id)
  if cachedMarket~=F.market then rebuild(F.market) end
  return stats[id]
end
-- Keep zero-return and losing trades in the sample. Net receipts after
-- actual costs form a conservative upper bound for a gross listing price.
function F.greenReference(v,now)
  if cachedMarket~=F.market then rebuild(F.market) end
  local t=greenSales[v.group] or {}
  local values,quick,durations,profits={},0,{},{}
  for i=#t,1,-1 do
    local c=t[i]
    if c.finish<=now and now-c.finish<=60*86400 and math.abs(c.level-v.level)<=4
      and math.abs(c.req-v.req)<=4 then
      values[#values+1]=max(0,c.spent+c.net)
      durations[#durations+1]=max(1,c.duration)
      profits[#profits+1]=c.net
      if c.net>0 and c.duration<=48*3600 then quick=quick+1 end
      if #values==20 then break end
    end
  end
  table.sort(values)
  local waiting=0
  for _,c in ipairs(openGroups[v.group] or {}) do
    if now-c.start>=48*3600 and math.abs(c.level-v.level)<=4 and math.abs(c.req-v.req)<=4 then
      waiting=waiting+1
    end
  end
  table.sort(durations) table.sort(profits)
  local n=#values
  return n>=3 and values[math.ceil(n/2)] or nil,n,quick,waiting,
    durations[math.ceil(n/2)],profits[math.ceil(n/2)]
end
-- Prior of two successes and two failures prevents a single lucky/unlucky
-- trade from dominating. Only confirmed profitable 48h flips count as
-- successes; an unsold item is counted only after 48h, never as a sale.
function F.opportunity(v,d)
  local n,waiting=v.soldCount or 0,v.waiting or 0
  local quick=min(n,v.quick or 0)
  local p=(quick+2)/(n+waiting+4)
  if not d then return p,nil,nil end
  local horizon=48*3600
  local median=v.medianDuration or horizon
  local confidence=min((n+waiting)/8,1)
  local seconds=max(4*3600,min(7*86400,horizon*(1-confidence)+median*confidence))
  -- A failed attempt loses a deposit, not the whole purchase price.
  -- This is a conservative ranking signal, not a promised cash flow.
  local expected=p*d.net-(1-p)*d.dep
  return p,floor(expected*86400/seconds),confidence
end
function F.duration(seconds)
  if not seconds then return "-" end
  if seconds<3600 then return floor(seconds/60).." min" end
  if seconds<172800 then return ("%.1f h"):format(seconds/3600) end
  return ("%.1f T"):format(seconds/86400)
end

-- This only changes sorting. Preserve the raw quote and all budget limits.
function F.risk(id,now)
  local s=F.stats(id)
  if not s then return end
  if s.open and not s.open.legacy and now-s.open.start>=172800 then
    return "Bestand seit mindestens 48 h offen"
  end
  local n,gain,wins=0,0,0
  for _,c in ipairs(s.recent) do
    if now-c.finish<=60*86400 then
      n=n+1 gain=gain+c.net wins=wins+(c.net>0 and 1 or 0)
    end
  end
  if n>=5 and (gain<=0 or wins*2<n) then
    return ("%d von %d im Plus, gesamt %s"):format(wins,n,F.money(gain))
  end
end

-- Spreadsheet-friendly, semicolon-separated, timestamps in Unix seconds.
-- No player / account / seller names. The current market is exported alone.
local columns={"version","at","id","name","kind","qty","amount","gain","oldQty","oldCost",
  "afterQty","afterCost","cut","category","suffix","level","scan","stale","ref","samples","low",
  "planQty","planCost","target","fee","deposit","forecast","expected","ask","depth","roi",
  "budget","minProfit","minROI","maxQty","group","required","siblings","learned","completed",
  "profile","profileKey","points","basis","source","model","seed","factor","factorSales","buyers","fit","dps","quick","waiting"}
local function field(x)
  if x==nil then return "" end
  if type(x)=="number" then return x==floor(x) and ("%.0f"):format(x) or ("%.3f"):format(x) end
  local raw=tostring(x):gsub("[%c|]"," ")
  if raw:match("^%s*[-=+@]") then raw="'"..raw end
  return '"'..raw:gsub('"','""')..'"'
end
function F.csv(m,page)
  local log=m.journal or {}
  local per=40
  local pages=max(1,math.ceil(#log/per))
  page=max(1,min(pages,page or 1))
  local lines={"market;entry;"..table.concat(columns,";")}
  for i=(page-1)*per+1,min(page*per,#log) do
    local row={field(F.marketName),tostring(i)}
    for _,col in ipairs(columns) do row[#row+1]=field(log[i][col]) end
    lines[#lines+1]=table.concat(row,";")
  end
  return table.concat(lines,"\n"),page,pages
end
