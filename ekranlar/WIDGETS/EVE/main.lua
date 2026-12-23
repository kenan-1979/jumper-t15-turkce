-- EVE: kalkis noktasina yon/uzaklik ve son konumun karekodu (GPS ister)
local NAME, NAMES = "EVE", { "GPS", "Sats", "Hdg", "Alt" }
local options = { { "MinUydu", VALUE, 6, 4, 15 } }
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
local FILE = "/WIDGETS/EVE/son.txt"

-- ---- karekod: surum 3-L, bayt kipi, maske 0; is adim adim yapilir ----
local S = 29
local function bxor(a, b) return bit32.bxor(a, b) end
local EXP, LOG
local function qrStart(txt)
  if not EXP then
    EXP, LOG = {}, {}
    local x = 1
    for i = 0, 254 do
      EXP[i] = x LOG[x] = i
      x = x * 2
      if x > 255 then x = bxor(x, 0x11D) end
    end
  end
  return { step = 1, txt = txt }
end

local function mul(a, b) if a == 0 or b == 0 then return 0 end return EXP[(LOG[a] + LOG[b]) % 255] end

local function qrStep(q)
  if q.step == 1 then
    -- veri: 0100 + uzunluk + metin + 0000, sonra dolgu
    local d, prev = {}, 4
    local src = { #q.txt }
    for i = 1, #q.txt do src[#src + 1] = string.byte(q.txt, i) end
    for i = 1, #src do
      d[#d + 1] = prev * 16 + floor(src[i] / 16)
      prev = src[i] % 16
    end
    d[#d + 1] = prev * 16
    local p = 0
    while #d < 55 do d[#d + 1] = p == 0 and 236 or 17 p = 1 - p end
    local g = { 1 }
    for i = 0, 14 do
      g[#g + 1] = 0
      for j = #g, 2, -1 do g[j] = bxor(g[j], mul(g[j - 1], EXP[i])) end
    end
    q.d, q.g, q.r, q.i = d, g, {}, 1
    for i = 1, 15 do q.r[i] = 0 end
    q.step = 2
  elseif q.step == 2 then
    for _ = 1, 12 do
      if q.i > 55 then break end
      local f = bxor(q.d[q.i], q.r[1])
      for j = 1, 14 do q.r[j] = bxor(q.r[j + 1], mul(q.g[j + 1], f)) end
      q.r[15] = mul(q.g[16], f)
      q.i = q.i + 1
    end
    if q.i > 55 then
      for i = 1, 15 do q.d[55 + i] = q.r[i] end
      q.step = 3
    end
  elseif q.step == 3 then
    -- sabit desenler; m[satir][sutun] = 0/1
    local m = {}
    for r = 0, S - 1 do m[r] = {} end
    local function finder(r0, c0)
      for r = -1, 7 do
        for c = -1, 7 do
          local R, K = r0 + r, c0 + c
          if m[R] and K >= 0 and K < S then
            local e = r >= 0 and r <= 6 and c >= 0 and c <= 6 and (r == 0 or r == 6 or c == 0 or c == 6 or (r > 1 and r < 5 and c > 1 and c < 5))
            m[R][K] = e and 1 or 0
          end
        end
      end
    end
    finder(0, 0) finder(0, S - 7) finder(S - 7, 0)
    for r = -2, 2 do
      for c = -2, 2 do
        local k = abs(r) > abs(c) and abs(r) or abs(c)
        m[22 + r][22 + c] = k == 1 and 0 or 1
      end
    end
    for i = 8, S - 9 do m[6][i] = (i + 1) % 2 m[i][6] = (i + 1) % 2 end
    -- bicim bilgisi (L, maske 0)
    local f = { 1, 1, 1, 0, 1, 1, 1, 1, 1, 0, 0, 0, 1, 0, 0 }
    local a = { { 8, 0 }, { 8, 1 }, { 8, 2 }, { 8, 3 }, { 8, 4 }, { 8, 5 }, { 8, 7 }, { 8, 8 }, { 7, 8 }, { 5, 8 }, { 4, 8 }, { 3, 8 }, { 2, 8 }, { 1, 8 }, { 0, 8 } }
    for i = 1, 15 do
      m[a[i][1]][a[i][2]] = f[i]
      if i <= 7 then m[S - i][8] = f[i] else m[8][S - 16 + i] = f[i] end
    end
    m[S - 8][8] = 1
    q.m, q.c, q.up, q.bit, q.step = m, S - 1, true, 0, 4
  elseif q.step == 4 then
    for _ = 1, 3 do
      if q.c < 1 then break end
      for k = 0, S - 1 do
        local r = q.up and S - 1 - k or k
        for c = q.c, q.c - 1, -1 do
          if q.m[r][c] == nil then
            local by = q.d[floor(q.bit / 8) + 1]
            local v = by and floor(by / 2 ^ (7 - q.bit % 8)) % 2 or 0
            q.bit = q.bit + 1
            if (r + c) % 2 == 0 then v = 1 - v end
            q.m[r][c] = v
          end
        end
      end
      q.up = not q.up
      q.c = q.c - 2
      if q.c == 6 then q.c = 5 end
    end
    if q.c < 1 then q.step, q.runs, q.row = 5, {}, 0 end
  elseif q.step == 5 then
    for _ = 1, 10 do
      if q.row >= S then break end
      local c = 0
      while c < S do
        if q.m[q.row][c] == 1 then
          local s = c
          while c < S and q.m[q.row][c] == 1 do c = c + 1 end
          q.runs[#q.runs + 1] = { s, q.row, c - s }
        else c = c + 1 end
      end
      q.row = q.row + 1
    end
    if q.row >= S then q.m, q.d, q.step = nil, nil, 6 end
  end
end

local function qrDraw(q, x, y, k)
  rect(x, y, (S + 8) * k, (S + 8) * k, C.white)
  for _, r in ipairs(q.runs) do lcd.drawFilledRectangle(x + (r[1] + 4) * k, y + (r[2] + 4) * k, r[3] * k, k, C.black) end
end
-- ----------------------------------------------------------------------

local function save(p)
  pcall(function()
    local f = io.open(FILE, "w")
    if f then
      local s = string.format("%.6f,%.6f", p.lat, p.lon)
      io.write(f, s)
      io.close(f)
    end
  end)
end

local function init(w)
  pcall(function()
    local f = io.open(FILE, "r")
    if f then
      local s = io.read(f, 40)
      io.close(f)
      local a, o = string.match(s or "", "^(-?[%d%.]+),(-?[%d%.]+)")
      if a and o then w.pos = { lat = tonumber(a), lon = tonumber(o) } w.old = true end
    end
  end)
end

local function tick(w)
  local link = getRSSI() ~= 0
  if link then
    local f = w.ids.GPS
    local g = f and getValue(f.id)
    local sats = val(w, "Sats") or 0
    if type(g) == "table" and g.lat and g.lon and (g.lat ~= 0 or g.lon ~= 0) and sats >= w.options.MinUydu then
      w.pos = { lat = g.lat, lon = g.lon }
      w.old = false
      w.dirty = true
      if not w.home then w.home = w.pos end
    end
  elseif w.dirty then
    w.dirty = false
    save(w.pos)
  end
  w.link = link
end

local function draw(w, b, event)
  if event ~= 0 and (event == EVT_TOUCH_TAP or event == EVT_VIRTUAL_ENTER) and w.link and w.pos and not w.old then w.home = w.pos end
  -- karekod: konum degistikce, en cok 10 saniyede bir
  if w.pos then
    local now = getTime()
    local s = string.format("%.6f,%.6f", w.pos.lat, w.pos.lon)
    if s ~= w.key and (not w.job) and (not w.made or now - w.made > 1000 or not w.link) then
      w.key, w.made = s, now
      w.job = qrStart("https://maps.google.com/?q=" .. s)
    end
  end
  if w.job then
    qrStep(w.job)
    if w.job.step == 6 then w.qr = w.job w.job = nil end
  end

  local cx, cy, R = b.x + 118, b.y + 146, 84
  local dist, brg
  if w.pos and w.home then
    local k = 111320
    local dy = (w.home.lat - w.pos.lat) * k
    local dx = (w.home.lon - w.pos.lon) * k * cos(rad(w.home.lat))
    dist = sqrt(dx * dx + dy * dy)
    brg = deg(math.atan2(dx, dy)) % 360
  end
  if w.link and w.pos and not w.old then banner(b, "EVE DÖNÜŞ", C.grn)
  elseif w.link then banner(b, w.ids.GPS and "UYDU BEKLENİYOR" or "GPS SENSÖRÜ YOK", C.org)
  elseif w.pos then banner(b, "SON BİLİNEN KONUM", C.red)
  else banner(b, "BAĞLANTI YOK", C.red) end

  lcd.drawFilledCircle(cx, cy, R, C.panel)
  lcd.drawCircle(cx, cy, R, C.grey)
  local hdg = val(w, "Hdg")
  if brg and w.link and hdg and dist > 3 then
    local a = rad(brg - hdg)
    local s, c = sin(a), cos(a)
    local function p(x, y) return floor(cx + x * c - y * s + 0.5), floor(cy + x * s + y * c + 0.5) end
    local x1, y1 = p(0, -70)
    local x2, y2 = p(-40, 42)
    local x3, y3 = p(40, 42)
    local x4, y4 = p(0, 18)
    lcd.drawFilledTriangle(x1, y1, x2, y2, x4, y4, C.yel)
    lcd.drawFilledTriangle(x1, y1, x3, y3, x4, y4, C.org)
  else
    text(cx, cy - 18, (w.link and dist and dist <= 3) and "EVDE" or "--", DBLSIZE + CENTER + C.white)
  end
  text(cx, cy + R + 4, fmt(dist, "%.0f") .. " m", DBLSIZE + CENTER + C.white)
  text(cx, b.y + b.h - 40, "Ok, dronun burnuna göredir", SMLSIZE + CENTER + C.grey)
  text(cx, b.y + b.h - 22, "Uydu " .. (w.link and fmt(val(w, "Sats"), "%.0f") or "--"), SMLSIZE + CENTER + C.grey)

  local k = 6
  local qs = (S + 8) * k
  local qx, qy = b.x + b.w - qs - 14, b.y + 44
  if w.qr then
    qrDraw(w.qr, qx, qy, k)
    text(qx + qs / 2, qy + qs + 2, fmt(w.pos.lat, "%.6f") .. ", " .. fmt(w.pos.lon, "%.6f"), SMLSIZE + CENTER + C.white)
    text(qx + qs / 2, qy + qs + 20, "Telefonla okut, haritada aç", SMLSIZE + CENTER + C.grey)
  else
    rect(qx, qy, qs, qs, C.panel)
    text(qx + qs / 2, qy + qs / 2 - 20, "Konum gelince", SMLSIZE + CENTER + C.grey)
    text(qx + qs / 2, qy + qs / 2, "karekod burada çıkar", SMLSIZE + CENTER + C.grey)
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
