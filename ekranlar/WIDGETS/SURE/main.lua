-- SURE: gaz acikken sayan ucus suresi
local NAME, NAMES = "SURE", {}
local options = { { "Dakika", VALUE, 5, 1, 30 }, { "Ses", BOOL, 1 } }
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
local function init(w) w.cs, w.last, w.warn = 0, getTime(), 0 end
local function tick(w)
  local now = getTime()
  local d = now - w.last
  w.last = now
  w.run = stick(MIXSRC_Thr, "thr") > -0.9
  if w.run and d > 0 and d < 200 then w.cs = w.cs + d end
  local left = w.options.Dakika * 60 - w.cs / 100
  local lvl = left <= 0 and 2 or left <= 60 and 1 or 0
  if lvl > w.warn and w.options.Ses ~= 0 then playTone(lvl == 2 and 1200 or 800, 500, 0) end
  w.warn = lvl
end

local function mmss(s)
  s = floor(s)
  return fmt(floor(s / 60), "%02d") .. ":" .. fmt(s % 60, "%02d")
end

local function draw(w, b, event)
  if event ~= 0 and (event == EVT_TOUCH_TAP or event == EVT_VIRTUAL_ENTER) then w.cs = 0 end
  local total = w.options.Dakika * 60
  local t = w.cs / 100
  local left = total - t
  local c = left <= 0 and C.red or left <= 60 and C.org or C.grn
  banner(b, left <= 0 and "SÜRE BİTTİ - İN" or left <= 60 and "SON DAKİKA" or w.run and "UÇUŞ SÜRÜYOR" or "BEKLİYOR", (w.run or left <= 60) and c or C.panel)
  local cx = b.x + b.w / 2
  text(cx, b.y + 66, mmss(t), XXLSIZE + CENTER + C.white)
  local y = b.y + 168
  rect(b.x + 30, y, b.w - 60, 34, C.panel)
  local f = clamp(left / total, 0, 1)
  if f > 0 then rect(b.x + 30, y, (b.w - 60) * f, 34, c) end
  text(cx, y + 44, (left >= 0 and "KALAN " or "AŞILDI ") .. mmss(abs(left)), MIDSIZE + CENTER + c)
  text(cx, b.y + b.h - 40, "Gaz açıkken sayar.", SMLSIZE + CENTER + C.grey)
  text(cx, b.y + b.h - 22, b.full and "Sıfırlamak için ekrana dokun" or "Sıfırlamak için: uzun bas, tam ekran, dokun", SMLSIZE + CENTER + C.grey)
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
