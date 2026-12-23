-- OYUN: egim cubuguyla ucagi kapilardan gecir. Dron bagliyken calismaz.
local NAME, NAMES = "OYUN", {}
local options = {}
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
local function init(w) w.best, w.state, w.last = 0, 0, getTime() end
local function tick(w) end

local function start(w, b)
  w.y, w.vy, w.score, w.state, w.g = b.h / 2, 0, 0, 1, {}
  for i = 1, 3 do w.g[i] = { x = b.w + (i - 1) * 190, c = math.random(90, floor(b.h - 90)) } end
end

local function draw(w, b)
  local now = getTime()
  local dt = clamp(now - w.last, 0, 12) / 100
  w.last = now
  rect(b.x, b.y, b.w, b.h, C.sky)
  if getRSSI() ~= 0 then
    w.state = 0
    banner(b, "OYUN KAPALI", C.red)
    text(b.x + b.w / 2, b.y + b.h / 2 - 10, "Dron bağlı. Çubuklar dronu oynatır.", SMLSIZE + CENTER + C.white)
    return
  end
  local e, a = stick(MIXSRC_Ele, "ele"), stick(MIXSRC_Ail, "ail")
  if w.state ~= 1 then
    if abs(a) < 0.3 then w.armed = true end
    if w.armed and a > 0.8 then w.armed = false start(w, b) end
  end
  local px, gap, pw = 90, clamp(130 - (w.score or 0) * 2, 84, 130), 34
  if w.state == 1 then
    w.vy = w.vy + (e * 260 - w.vy) * clamp(dt * 6, 0, 1)
    w.y = w.y + w.vy * dt
    local sp = 110 + clamp(w.score * 5, 0, 130)
    if w.y < 14 or w.y > b.h - 14 then w.state = 2 end
    for _, g in ipairs(w.g) do
      local ox = g.x
      g.x = g.x - sp * dt
      if ox >= px and g.x < px then
        w.score = w.score + 1
        if w.score > w.best then w.best = w.score end
      end
      if g.x < px + 24 and g.x + pw > px - 24 and abs(w.y - g.c) > gap / 2 - 9 then w.state = 2 end
      if g.x < -pw then g.x = g.x + 570 g.c = math.random(80, floor(b.h - 80)) end
    end
    if w.state == 2 then playTone(300, 300, 0) end
  end
  if w.g then
    for _, g in ipairs(w.g) do
      local x1, x2 = clamp(g.x, 0, b.w), clamp(g.x + pw, 0, b.w)
      if x2 - x1 >= 1 then
        local top = g.c - gap / 2
        rect(b.x + x1, b.y, x2 - x1, top, C.grn)
        rect(b.x + x1, b.y + g.c + gap / 2, x2 - x1, b.h - g.c - gap / 2, C.grn)
      end
    end
  end
  local y = clamp(w.y or b.h / 2, 26, b.h - 27)
  local s = clamp((w.vy or 0) / 26, -9, 9) -- burun yonu
  local X, Y = b.x + px, floor(b.y + y)
  local n, t = floor(s + 0.5), floor(-s + 0.5)
  lcd.drawFilledTriangle(X + 26, Y + n, X - 24, Y + t - 6, X - 24, Y + t + 5, C.white)
  lcd.drawFilledTriangle(X - 24, Y + t, X - 12, Y + t, X - 26, Y + t - 15, C.org)
  lcd.drawFilledTriangle(X + 6, Y, X - 8, Y, X - 14, Y + 13, C.red)
  if w.state == 1 then
    text(b.x + b.w / 2, b.y + 4, tostring(w.score), DBLSIZE + CENTER + C.white)
  else
    banner(b, w.state == 2 and "ÇARPTIN! PUAN " .. w.score or "KAPILARDAN GEÇ", w.state == 2 and C.red or C.panel)
    rect(b.x + b.w / 2 - 150, b.y + b.h - 62, 300, 54, C.panel)
    text(b.x + b.w / 2, b.y + b.h - 58, "Başlamak için yatış çubuğunu sağa it", SMLSIZE + CENTER + C.white)
    text(b.x + b.w / 2, b.y + b.h - 36, "Eğim çubuğu: yukarı aşağı    Rekor " .. w.best, SMLSIZE + CENTER + C.grey)
  end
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
