-- PIL: dron pili. Hucre=0 ise hucre sayisi ilk voltajdan tahmin edilir.
local NAME, NAMES = "PIL", { "RxBt", "Curr", "Capa" }
local options = { { "Hucre", VALUE, 0, 0, 8 }, { "GeriDon", VALUE, 35, 30, 40 }, { "Ses", BOOL, 1 } }
local floor, sin, cos, rad, deg, abs, sqrt = math.floor, math.sin, math.cos, math.rad, math.deg, math.abs, math.sqrt
local C

local function colors()
  C = {
    bg = lcd.RGB(12, 16, 22), panel = lcd.RGB(32, 40, 52), grey = lcd.RGB(165, 175, 185),
    dim = lcd.RGB(70, 82, 98), white = lcd.RGB(255, 255, 255), yel = lcd.RGB(255, 210, 0),
    red = lcd.RGB(225, 45, 45), grn = lcd.RGB(40, 180, 80), org = lcd.RGB(225, 125, 15),
    blue = lcd.RGB(60, 140, 230), black = lcd.RGB(0, 0, 0), sky = lcd.RGB(75, 150, 225),
  }
end

local function scan(w)
  local now = getTime()
  if now < w.nextScan then return end
  w.nextScan = now + 200
  for _, n in ipairs(NAMES) do w.ids[n] = getFieldInfo(n) or false end
end

local function val(w, n)
  local f = w.ids[n]
  if not f then return nil end
  local v = getValue(f.id)
  if type(v) ~= "number" then return nil end
  return v
end

-- EdgeTX'in string.format'i fazladan deger dondurebiliyor; tek degere indir
local function fmt(v, f)
  if not v then return "--" end
  local s = string.format(f, v)
  return s
end

-- Jumper 2.10.1'de cubuk adlari bos; once MIXSRC kimligi kullanilir
local function stick(id, name)
  local v = getValue(id or name)
  if type(v) ~= "number" then return 0 end
  return v / 1024
end

local function clamp(v, a, b) if v < a then return a elseif v > b then return b end return v end
local function rect(x, y, w, h, c) lcd.drawFilledRectangle(floor(x), floor(y), floor(w), floor(h), c) end
local function text(x, y, t, f) lcd.drawText(floor(x), floor(y), t, f) end
local function line(x1, y1, x2, y2, c) lcd.drawLine(floor(x1 + 0.5), floor(y1 + 0.5), floor(x2 + 0.5), floor(y2 + 0.5), SOLID, c) end
local function banner(b, t, c)
  rect(b.x + b.w / 2 - 130, b.y + 6, 260, 32, c)
  text(b.x + b.w / 2, b.y + 8, t, MIDSIZE + CENTER + C.white)
end
-- yaklasik dinlenme voltaji -> yuzde (yuk altinda daha dusuk gorunur)
local CURVE = { { 3.30, 0 }, { 3.50, 8 }, { 3.60, 15 }, { 3.70, 30 }, { 3.80, 50 }, { 3.90, 65 }, { 4.00, 78 }, { 4.10, 90 }, { 4.20, 100 } }
local function pct(v)
  if v <= CURVE[1][1] then return 0 end
  for i = 2, #CURVE do
    if v <= CURVE[i][1] then
      local a, c = CURVE[i - 1], CURVE[i]
      return a[2] + (c[2] - a[2]) * (v - a[1]) / (c[1] - a[1])
    end
  end
  return 100
end

local function init(w) w.low, w.beep, w.lost = 0, 0, 0 end
local function tick(w)
  local now = getTime()
  local v = val(w, "RxBt")
  w.v = nil
  if getRSSI() == 0 or not v or v < 2.5 then
    if w.lost == 0 then w.lost = now end
    if now - w.lost > 1500 then w.auto = nil w.min = nil end -- pil degisimi
    w.low = now
    return
  end
  w.lost = 0
  if not w.auto then w.auto = math.ceil(v / 4.4) end
  w.n = w.options.Hucre > 0 and w.options.Hucre or w.auto
  w.v, w.cell = v, v / w.n
  if not w.min or w.cell < w.min then w.min = w.cell end
  local lim = w.options.GeriDon / 10
  if w.cell >= lim then w.low = now end
  w.alarm = now - w.low > 200 -- 2 saniye surerse uyar
  if w.alarm and w.options.Ses ~= 0 and now - w.beep > 500 then
    w.beep = now
    playTone(w.cell < lim - 0.2 and 1500 or 900, 300, 0)
  end
end

local function draw(w, b)
  local x, y, W, H = b.x + 24, b.y + 62, 190, b.h - 130
  lcd.drawFilledRectangle(x + W, floor(y + H * 0.3), 14, floor(H * 0.4), C.grey)
  rect(x, y, W, H, C.grey)
  rect(x + 4, y + 4, W - 8, H - 8, C.bg)
  local rx = b.x + 252
  if not w.v then
    banner(b, w.ids.RxBt == false and "PİL SENSÖRÜ YOK" or "BAĞLANTI YOK", C.red)
    text(rx, b.y + 100, "Dron bağlanınca", SMLSIZE + C.grey)
    text(rx, b.y + 120, "voltaj burada görünür.", SMLSIZE + C.grey)
    return
  end
  local lim = w.options.GeriDon / 10
  local c, t = C.grn, "PİL İYİ"
  if w.alarm then
    if w.cell < lim - 0.2 then c, t = C.red, "HEMEN İN" else c, t = C.org, "GERİ DÖN" end
  elseif w.cell < lim + 0.1 then c, t = C.yel, "PİL AZALIYOR" end
  banner(b, t, c == C.yel and C.org or c)
  local p = pct(w.cell)
  local fw = floor((W - 12) * p / 100)
  if fw > 0 then rect(x + 6, y + 6, fw, H - 12, c) end
  text(x + W / 2, y + H / 2 - 18, "%" .. fmt(floor(p + 0.5), "%.0f"), DBLSIZE + CENTER + C.white)
  text(rx, y - 6, fmt(w.cell, "%.2f") .. " V", DBLSIZE + C.white)
  text(rx, y + 34, "hücre başına, " .. w.n .. "S", SMLSIZE + C.grey)
  text(rx, y + 58, "Toplam " .. fmt(w.v, "%.1f") .. " V", MIDSIZE + C.white)
  text(rx, y + 88, "En düşük " .. fmt(w.min, "%.2f") .. " V", MIDSIZE + C.white)
  text(rx, y + 118, "Akım " .. fmt(val(w, "Curr"), "%.1f") .. " A", MIDSIZE + C.white)
  text(rx, y + 148, "Harcanan " .. fmt(val(w, "Capa"), "%.0f") .. " mAh", MIDSIZE + C.white)
  text(x + W / 2, b.y + b.h - 56, "Yüzde yaklaşıktır,", SMLSIZE + CENTER + C.grey)
  text(x + W / 2, b.y + b.h - 38, "gazda düşük görünür", SMLSIZE + CENTER + C.grey)
end

local function create(zone, opts)
  colors()
  local w = { zone = zone, options = opts, ids = {}, nextScan = 0 }
  init(w)
  return w
end

local function update(w, opts) w.options = opts end

local function background(w)
  scan(w)
  tick(w)
end

local function refresh(w, event, touchState)
  scan(w)
  tick(w)
  local b
  if event ~= nil then b = { x = 0, y = 0, w = LCD_W, h = LCD_H, full = true }
  else b = { x = w.zone.x or 0, y = w.zone.y or 0, w = w.zone.w, h = w.zone.h } end
  rect(b.x, b.y, b.w, b.h, C.bg)
  if b.w < 300 or b.h < 200 then
    text(b.x + 4, b.y + 4, NAME, SMLSIZE + C.white)
    return
  end
  draw(w, b, event or 0, touchState)
end

return { name = NAME, options = options, create = create, update = update, background = background, refresh = refresh }
