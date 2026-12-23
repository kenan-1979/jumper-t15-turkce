-- CUBUK: cubuklarin ve anahtarlarin canli gorunumu
local NAME, NAMES = "CUBUK", {}
local options = { { "Mod", VALUE, 4, 1, 4 } }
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
local function init(w) end
local function tick(w) end

local function pad(cx, cy, r, h, v, lh, lv)
  rect(cx - r, cy - r, 2 * r + 1, 2 * r + 1, C.panel)
  lcd.drawRectangle(cx - r, cy - r, 2 * r + 1, 2 * r + 1, C.grey)
  line(cx, cy - r, cx, cy + r, C.dim)
  line(cx - r, cy, cx + r, cy, C.dim)
  local px, py = floor(cx + clamp(h, -1, 1) * (r - 11)), floor(cy - clamp(v, -1, 1) * (r - 11))
  line(cx, cy, px, py, C.blue)
  lcd.drawFilledCircle(px, py, 10, C.yel)
  text(cx, cy + r + 4, lh .. " " .. fmt(floor(h * 100 + 0.5), "%.0f") .. "   " .. lv .. " " .. fmt(floor(v * 100 + 0.5), "%.0f"), SMLSIZE + CENTER + C.white)
end

local function draw(w, b)
  local s = {
    A = { stick(MIXSRC_Ail, "ail"), "YATIŞ" }, E = { stick(MIXSRC_Ele, "ele"), "EĞİM" },
    T = { stick(MIXSRC_Thr, "thr"), "GAZ" }, R = { stick(MIXSRC_Rud, "rud"), "DÖNÜŞ" },
  }
  -- mod: sol yatay, sol dikey, sag yatay, sag dikey
  local map = ({ { "R", "E", "A", "T" }, { "R", "T", "A", "E" }, { "A", "E", "R", "T" }, { "A", "T", "R", "E" } })[w.options.Mod]
    or { "A", "T", "R", "E" }
  local r = floor((b.h - 110) / 2)
  local cy = b.y + 12 + r
  local lh, lv, rh, rv = s[map[1]], s[map[2]], s[map[3]], s[map[4]]
  pad(floor(b.x + b.w * 0.26), cy, r, lh[1], lv[1], lh[2], lv[2])
  pad(floor(b.x + b.w * 0.74), cy, r, rh[1], rv[1], rh[2], rv[2])
  local sw = { { "SA", MIXSRC_SA }, { "SB", MIXSRC_SB }, { "SC", MIXSRC_SC }, { "SD", MIXSRC_SD }, { "SE", MIXSRC_SE }, { "SF", MIXSRC_SF } }
  local cw = b.w / #sw
  local y = b.y + b.h - 58
  for i, e in ipairs(sw) do
    local x = b.x + (i - 1) * cw
    local v = e[2] and getValue(e[2]) or 0
    local t, c = "ORTA", C.org
    if v < -300 then t, c = "YUKARI", C.dim elseif v > 300 then t, c = "AŞAĞI", C.grn end
    rect(x + 4, y, cw - 8, 52, c)
    text(x + cw / 2, y + 2, e[1], MIDSIZE + CENTER + C.white)
    text(x + cw / 2, y + 31, t, SMLSIZE + CENTER + C.white)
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
