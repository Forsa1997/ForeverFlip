local _, F = ...
local floor, ceil, min, max = math.floor, math.ceil, math.min, math.max

F.defaults = {capital=1000000, budget=100000, profit=2000, roi=15, quantity=40,easy=true,autoScan=true,rescanSeconds=120,preferredOnly=true}
F.expiry = 120
function F.money(c)
  if not c then return "-" end
  if c < 0 then return "-" .. F.money(-c) end
  local g,s,k = floor(c/10000),floor(c/100)%100,c%100
  if g>0 then return ("%dg %02ds %02dk"):format(g,s,k) end
  if s>0 then return ("%ds %02dk"):format(s,k) end
  return k.."k"
end

-- Keep the lowest ask of each 30-minute window. A flurry of rescans
-- cannot lift a reference or turn a single observation into a history.
function F.history(series, now, ask)
  local prices, last = {}, nil
  while #series>0 and now-series[1][1]>604800 do table.remove(series,1) end
  last = series[#series]
  if last and now-last[1]<1800 then
    last[2] = min(last[2],ask)
  else
    series[#series+1] = {now,ask}
  end
  for i=1,#series-1 do prices[i] = series[i][2] end
  local n = #prices
  if n<3 then return nil,n end
  table.sort(prices)
  return prices[ceil(n/2)],n
end

-- Open positions consume trading capital. Take the smaller of the tracked
-- free capital and the character's actual wallet. Only settled profits count.
function F.funds()
  local capital,earned,bound=F.cfg.capital,0,0
  for _,p in pairs(F.market.ledger) do
    bound=bound+p.cost
    earned=earned+p.earned
  end
  -- Each unlisted purchase needs its own deposit allowance. A posted
  -- auction has already debited the wallet and must not reserve it twice.
  local reserve=0
  for _,o in pairs(F.market.orders or {}) do
    if o.state=="delivery" then reserve=reserve+2*(o.deposit or o.estimate or 0) end
  end
  return math.max(0,math.min(GetMoney(),capital+earned-bound)-reserve),earned,bound,reserve
end
