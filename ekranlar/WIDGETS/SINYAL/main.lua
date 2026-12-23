-- SINYAL: ELRS baglanti kalitesinin son 2 dakikasi
local NAME, NAMES = "SINYAL", { "RQly", "1RSS", "2RSS", "RSNR", "TPWR" }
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
local N = 120
local function init(w) w.h, w.pos, w.next = {}, 0, 0 end
local function tick(w)
  local now = getTime()
  if now < w.next then return end
  w.next = now + 100
  local q = val(w, "RQly")
  if getRSSI() == 0 then
    if not w.seen then return end
    q = 0
  elseif q then w.seen = true end
  if not q then return end
  w.pos = w.pos % N + 1
  w.h[w.pos] = q
end

local function draw(w, b)
  local link = getRSSI() ~= 0
  local q = link and val(w, "RQly") or nil
  local c, t = C.grn, "SİNYAL İYİ"
  if not link then c, t = C.red, "BAĞLANTI YOK"
  elseif not q then c, t = C.red, "SİNYAL SENSÖRÜ YOK"
  elseif q < 50 then c, t = C.red, "SİNYAL ÇOK ZAYIF"
  elseif q < 80 then c, t = C.org, "SİNYAL ZAYIF" end
  banner(b, t, c)
  local x, y, W, H = b.x + 40, b.y + 52, b.w - 56, b.h - 138
  rect(x, y, W, H, C.panel)
  for p = 0, 100, 25 do
    local yy = floor(y + (H - 1) * (1 - p / 100))
    line(x, yy, x + W - 1, yy, C.dim)
    text(x - 5, yy - 8, tostring(p), SMLSIZE + RIGHT + C.grey)
  end
  local px, py
  local n = #w.h
  for i = 1, n do
    local v = w.h[n < N and i or (w.pos + i - 1) % N + 1]
    local gx = x + (N - n + i - 1) * (W - 1) / (N - 1)
    local gy = y + (H - 2) * (1 - clamp(v, 0, 100) / 100)
    if px then
      local lc = v < 50 and C.red or v < 80 and C.org or C.grn
      line(px, py, gx, gy, lc)
      line(px, py + 1, gx, gy + 1, lc)
    end
    px, py = gx, gy
  end
  text(x, y + H + 4, "2 dk önce", SMLSIZE + C.grey)
  text(x + W, y + H + 4, "şimdi", SMLSIZE + RIGHT + C.grey)
  local function live(k, f) return link and fmt(val(w, k), f) or "--" end
  local cells = { { "KALİTE %", fmt(q, "%.0f") }, { "ANTEN 1 dBm", live("1RSS", "%.0f") }, { "ANTEN 2 dBm", live("2RSS", "%.0f") },
    { "SNR dB", live("RSNR", "%.0f") }, { "GÜÇ mW", live("TPWR", "%.0f") } }
  local cw = b.w / #cells
  for i, e in ipairs(cells) do
    local cx = b.x + (i - 0.5) * cw
    text(cx, b.y + b.h - 54, e[1], SMLSIZE + CENTER + C.grey)
    text(cx, b.y + b.h - 36, e[2], MIDSIZE + CENTER + C.white)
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
