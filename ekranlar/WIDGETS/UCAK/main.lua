-- UCAK: 3 boyutlu ucak gorunumu (EdgeTX renkli ekran, 480x320 Jumper T15)
-- Ucak, Ptch/Roll telemetrisine gore yatar ve burnunu kaldirir/indirir.
-- Sensor yoksa ve Demo aciksa cubuklarla hareket eder.

local floor, sin, cos, rad, deg, abs, sqrt = math.floor, math.sin, math.cos, math.rad, math.deg, math.abs, math.sqrt
local UNIT_DEG = 20

local options = {
  { "Demo", BOOL, 1 },
  { "PitchTers", BOOL, 0 },
  { "RollTers", BOOL, 0 },
  { "Hucre", VALUE, 0, 0, 8 },
  { "Ses", BOOL, 1 },
}

-- govde koordinatlari: x sag, y yukari, z ileri
local V = {}
local E = {} -- ay yildiz: { merkez, u ucu, v ucu, yuz }
local F = {} -- { renk, kose1, kose2, kose3[, kose4] }

local function build()
  local function v(x, y, z) V[#V + 1] = { x, y, z } return #V end
  local function ring(r, h, y, z)
    local t = {}
    for i = 0, 5 do
      local a = rad(i * 60)
      t[i + 1] = v(r * sin(a), y + h * cos(a), z)
    end
    return t
  end
  local a = ring(0.07, 0.07, 0.06, -1.45)
  local b = ring(0.21, 0.22, 0, -0.1)
  local c = ring(0.19, 0.19, 0, 0.85)
  local n = v(0, -0.03, 1.45)
  for i = 1, 6 do
    local j = i % 6 + 1
    F[#F + 1] = { 1, a[i], a[j], b[j], b[i] }
    F[#F + 1] = { 1, b[i], b[j], c[j], c[i] }
    F[#F + 1] = { 2, c[i], c[j], n }
  end
  F[#F + 1] = { 2, a[1], a[2], a[3], a[4] }
  F[#F + 1] = { 2, a[4], a[5], a[6], a[1] }
  for s = -1, 1, 2 do
    -- kanat: ic bolum + kirmizi uc, ustunde ay yildiz
    local r1, r2 = v(s * 0.15, 0.02, 0.5), v(s * 0.15, 0.02, -0.2)
    local m1, m2 = v(s * 0.98, 0.09, 0.33), v(s * 0.98, 0.09, -0.21)
    local t1, t2 = v(s * 1.65, 0.16, 0.15), v(s * 1.65, 0.16, -0.2)
    F[#F + 1] = { 1, r1, m1, m2, r2 }
    F[#F + 1] = { 3, m1, t1, t2, m2, 0 }
    E[#F] = { v(s * 1.29, 0.123, 0.02), v(s * 1.29 + 0.2, 0.123 + s * 0.022, 0.02), v(s * 1.29, 0.123, 0.22) }
    -- yatay kuyruk
    F[#F + 1] = { 3, v(s * 0.05, 0.08, -1.0), v(s * 0.6, 0.12, -1.25), v(s * 0.6, 0.12, -1.5), v(s * 0.05, 0.08, -1.45) }
  end
  -- dikey kuyruk
  F[#F + 1] = { 3, v(0, 0.1, -0.85), v(0, 0.75, -1.25), v(0, 0.75, -1.62), v(0, 0.1, -1.5), 0 }
  E[#F] = { v(0, 0.42, -1.29), v(0, 0.42, -1.09), v(0, 0.62, -1.29) }
  -- kokpit
  local k1, k2 = v(0, 0.18, 0.75), v(0, 0.2, 0.0)
  local kt = v(0, 0.36, 0.35)
  local kl, kr = v(-0.14, 0.14, 0.35), v(0.14, 0.14, 0.35)
  F[#F + 1] = { 5, k1, kt, kl }
  F[#F + 1] = { 5, k1, kt, kr }
  F[#F + 1] = { 5, k2, kt, kl }
  F[#F + 1] = { 5, k2, kt, kr }
end
build()

local BASE = { { 235, 238, 242 }, { 240, 140, 30 }, { 225, 45, 45 }, { 40, 190, 80 }, { 45, 70, 110 } }
local LEVELS = 6
local C, SH

local function colors()
  C = {
    sky = lcd.RGB(75, 150, 225), gnd = lcd.RGB(75, 125, 60), grid = lcd.RGB(100, 150, 85),
    white = lcd.RGB(255, 255, 255), yel = lcd.RGB(255, 210, 0), red = lcd.RGB(215, 40, 40),
    grn = lcd.RGB(30, 140, 60), org = lcd.RGB(205, 110, 10), panel = lcd.RGB(18, 22, 28),
    grey = lcd.RGB(165, 175, 185),
  }
  SH = {}
  for i, b in ipairs(BASE) do
    SH[i] = {}
    for l = 1, LEVELS do
      local k = 0.45 + 0.55 * (l - 1) / (LEVELS - 1)
      SH[i][l] = lcd.RGB(floor(b[1] * k), floor(b[2] * k), floor(b[3] * k))
    end
  end
end

local function create(zone, opts)
  colors()
  return { zone = zone, options = opts, ids = {}, nextScan = 0 }
end

local function update(w, opts) w.options = opts end

local NAMES = { "Ptch", "Roll", "Yaw", "Hdg", "Alt", "GSpd", "RxBt", "Curr", "Capa", "RQly", "FM", "GPS", "Sats" }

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
  if n ~= "FM" and type(v) ~= "number" then return nil end
  return v
end

local function angle(w, n)
  local v = val(w, n)
  if not v then return nil end
  if w.ids[n].unit == UNIT_DEG then return v end
  return deg(v)
end

-- EdgeTX'in string.format'i fazladan deger dondurebiliyor; tek degere indir
local function fmt(v, f)
  if not v then return "--" end
  local s = string.format(f, v)
  return s
end

-- hilal ve yildiz, birim karede (u saga, v yukari); 3 kose izdusumunden dogrusal cizilir
local MOON, STAR = {}, {}
for i = 0, 6 do
  local t = rad(40 + i * 280 / 6)
  local q = rad(52 + i * 256 / 6)
  MOON[#MOON + 1] = { -0.3 + 0.62 * cos(t), 0.62 * sin(t), -0.15 + 0.49 * cos(q), 0.49 * sin(q) }
end
for i = 0, 4 do
  local t = rad(180 + i * 72)
  STAR[i + 1] = { 0.52 + 0.32 * cos(t), 0.32 * sin(t) }
end

local function emblem(o, u, v, b)
  local ux, uy, vx, vy = u[1] - o[1], u[2] - o[2], v[1] - o[1], v[2] - o[2]
  if abs(ux * vy - uy * vx) < 30 then return end -- neredeyse yandan: okunmaz
  local ox, oy = o[1] + 0.5, o[2] + 0.5
  local ax, ay, cx, cy
  for i = 1, #MOON do
    local m = MOON[i]
    local px, py = floor(ox + m[1] * ux + m[2] * vx), floor(oy + m[1] * uy + m[2] * vy)
    local qx, qy = floor(ox + m[3] * ux + m[4] * vx), floor(oy + m[3] * uy + m[4] * vy)
    if ax then
      lcd.drawFilledTriangle(ax, ay, px, py, cx, cy, C.white)
      lcd.drawFilledTriangle(px, py, qx, qy, cx, cy, C.white)
    end
    ax, ay, cx, cy = px, py, qx, qy
  end
  local S = {}
  for i = 1, 5 do
    local m = STAR[i]
    S[i] = { ox + m[1] * ux + m[2] * vx, oy + m[1] * uy + m[2] * vy }
  end
  local mx, my = ox + 0.52 * ux, oy + 0.52 * uy
  for i = 1, 5 do
    local a, p, q = S[i], S[(i + 1) % 5 + 1], S[(i + 2) % 5 + 1]
    -- uc ile karsi kenarin ortasi arasinda ince ucgen
    lcd.drawFilledTriangle(floor(a[1]), floor(a[2]), floor(mx + (p[1] - mx) * 0.42), floor(my + (p[2] - my) * 0.42),
      floor(mx + (q[1] - mx) * 0.42), floor(my + (q[2] - my) * 0.42), C.white)
  end
end

local function plane(b, pitch, roll)
  local sr, cr = sin(rad(roll)), cos(rad(roll))
  local sp, cp = sin(rad(pitch)), cos(rad(pitch))
  local sa, ca = 0.309, 0.951 -- kamera 18 derece yukaridan bakar
  local D = 5.2
  local size = b.w < b.h * 1.5 and b.w / 1.5 or b.h
  local scale = size * 1.35
  local cx, cy = b.x + b.w / 2, b.y + b.h * 0.5
  local xr, yb = b.x + b.w - 1, b.y + b.h - 1
  local P = {}
  for i = 1, #V do
    local q = V[i]
    local x = q[1] * cr + q[2] * sr
    local y = -q[1] * sr + q[2] * cr
    local yw = y * cp + q[3] * sp
    local zw = -y * sp + q[3] * cp
    local yv = yw * ca + zw * sa
    local zv = -yw * sa + zw * ca
    local k = scale / (D + zv)
    local px, py = floor(cx + x * k + 0.5), floor(cy - yv * k + 0.5)
    if px < b.x then px = b.x elseif px > xr then px = xr end
    if py < b.y then py = b.y elseif py > yb then py = yb end
    P[i] = { px, py, zv, x, yw, zw }
  end
  -- uzaktan yakina sirala
  local order = {}
  for i = 1, #F do
    local f = F[i]
    local z = P[f[2]][3] + P[f[3]][3] + P[f[4]][3]
    if f[5] then z = (z + P[f[5]][3]) / 4 else z = z / 3 end
    local j = #order
    while j > 0 and order[j][1] < z do
      order[j + 1] = order[j]
      j = j - 1
    end
    order[j + 1] = { z, f, i }
  end
  for i = 1, #order do
    local f = order[i][2]
    local a, q, r = P[f[2]], P[f[3]], P[f[4]]
    -- yuzey normali ile isik (yukaridan)
    local ux, uy, uz = q[4] - a[4], q[5] - a[5], q[6] - a[6]
    local wx, wy, wz = r[4] - a[4], r[5] - a[5], r[6] - a[6]
    local nx, ny, nz = uy * wz - uz * wy, uz * wx - ux * wz, ux * wy - uy * wx
    local len = sqrt(nx * nx + ny * ny + nz * nz)
    local l = 1
    if len > 0 then l = 1 + floor(abs(ny * 0.85 - nz * 0.35 + nx * 0.3) / len * (LEVELS - 1) + 0.5) end
    if l > LEVELS then l = LEVELS end
    local col = SH[f[1]][l]
    lcd.drawFilledTriangle(a[1], a[2], q[1], q[2], r[1], r[2], col)
    if f[5] then
      local d = P[f[5]]
      lcd.drawFilledTriangle(a[1], a[2], r[1], r[2], d[1], d[2], col)
    end
    local e = E[order[i][3]]
    if e then emblem(P[e[1]], P[e[2]], P[e[3]], b) end
  end
end

local function scene(b)
  local hy = b.y + floor(b.h * 0.42)
  lcd.drawFilledRectangle(b.x, b.y, b.w, hy - b.y, C.sky)
  lcd.drawFilledRectangle(b.x, hy, b.w, b.y + b.h - hy, C.gnd)
  -- akan yer cizgileri: ileri hareket hissi
  local ph = (getTime() % 60) / 60
  local depth = b.y + b.h - hy
  for i = 1, 6 do
    local y = hy + floor(depth / (i - ph + 0.35) * 0.6)
    if y > hy and y < b.y + b.h then
      lcd.drawLine(b.x, y, b.x + b.w - 1, y, SOLID, C.grid)
    end
  end
  lcd.drawLine(b.x, hy, b.x + b.w - 1, hy, SOLID, C.white)
end

local function state(pitch, roll)
  local ar = abs(roll)
  if ar > 120 then return "TERS DÖNDÜ", C.red end
  if ar > 60 then return roll > 0 and "SAĞA ÇOK YATIK" or "SOLA ÇOK YATIK", C.red end
  if pitch > 50 then return "BURUN DİK YUKARI", C.red end
  if pitch < -50 then return "BURUN DİK AŞAĞI", C.red end
  if ar > 10 then return roll > 0 and "SAĞA YATIK" or "SOLA YATIK", C.org end
  if pitch > 10 then return "BURUN YUKARI", C.org end
  if pitch < -10 then return "BURUN AŞAĞI", C.org end
  return "DÜZ", C.grn
end

local function box(x, y, w, label, value)
  lcd.drawFilledRectangle(x, y, w, 46, C.panel)
  lcd.drawText(x + 5, y + 1, label, SMLSIZE + C.grey)
  lcd.drawText(x + w - 5, y + 19, value, MIDSIZE + RIGHT + C.white)
end

-- saat gibi ibreli gosterge; frac: 0..1 konum, a0..a1 derece (0 = yukari)
local function dial(x, y, r, label, value, frac, a0, a1, ticks)
  lcd.drawFilledCircle(x, y, r, C.panel)
  lcd.drawCircle(x, y, r, C.white)
  for i = 0, ticks do
    local t = rad(a0 + (a1 - a0) * i / ticks)
    local st, ct = sin(t), cos(t)
    lcd.drawLine(floor(x + (r - 7) * st + 0.5), floor(y - (r - 7) * ct + 0.5),
                 floor(x + (r - 2) * st + 0.5), floor(y - (r - 2) * ct + 0.5), SOLID, C.grey)
  end
  if frac then
    local t = rad(a0 + (a1 - a0) * frac)
    local st, ct = sin(t), cos(t)
    lcd.drawFilledTriangle(floor(x + (r - 8) * st + 0.5), floor(y - (r - 8) * ct + 0.5),
      floor(x + 3 * ct + 0.5), floor(y + 3 * st + 0.5), floor(x - 3 * ct + 0.5), floor(y - 3 * st + 0.5), C.yel)
  end
  lcd.drawFilledCircle(x, y, 4, C.yel)
  lcd.drawText(x, y - 26, label, SMLSIZE + CENTER + C.grey)
  lcd.drawText(x, y + 10, value, SMLSIZE + CENTER + C.white)
end

-- yatis kadrani
local function bank(cx, cy, R, roll)
  for _, t in ipairs({ -60, -45, -30, -20, -10, 0, 10, 20, 30, 45, 60 }) do
    local st, ct = sin(rad(t)), cos(rad(t))
    local len = (t % 30 == 0) and 11 or 6
    lcd.drawLine(floor(cx + R * st), floor(cy - R * ct), floor(cx + (R - len) * st), floor(cy - (R - len) * ct), SOLID, C.white)
  end
  if roll > 60 then roll = 60 elseif roll < -60 then roll = -60 end
  local s, c = sin(rad(roll)), cos(rad(roll))
  lcd.drawFilledTriangle(floor(cx + (R - 13) * s), floor(cy - (R - 13) * c),
    floor(cx + (R - 25) * s - 7 * c), floor(cy - (R - 25) * c - 7 * s),
    floor(cx + (R - 25) * s + 7 * c), floor(cy - (R - 25) * c + 7 * s), C.yel)
end

-- kalkis noktasi: yeterli uyduyla gelen ilk konum
local function home(w, link)
  local f = w.ids.GPS
  local g = link and f and getValue(f.id)
  local n = val(w, "Sats") or 0
  if type(g) ~= "table" or not g.lat or not g.lon or (g.lat == 0 and g.lon == 0) or n < 6 then return nil end
  if not w.home then w.home = { lat = g.lat, lon = g.lon } end
  local dy = (w.home.lat - g.lat) * 111320
  local dx = (w.home.lon - g.lon) * 111320 * cos(rad(w.home.lat))
  return sqrt(dx * dx + dy * dy), deg(math.atan2(dx, dy))
end

local function homeBox(w, link, x, y, bw)
  local dist, brg = home(w, link)
  box(x, y, bw, "EV m", fmt(dist, "%.0f"))
  local hdg = val(w, "Hdg")
  if dist and hdg and dist > 3 then
    local a = rad(brg - hdg)
    local s, c = sin(a), cos(a)
    local cx, cy = x + 15, y + 31
    local function p(px, py) return floor(cx + px * c - py * s + 0.5), floor(cy + px * s + py * c + 0.5) end
    local x1, y1 = p(0, -11)
    local x2, y2 = p(-7, 8)
    local x3, y3 = p(7, 8)
    lcd.drawFilledTriangle(x1, y1, x2, y2, x3, y3, C.yel)
  end
end

local function strip(w, b, bar)
  local y = b.y + b.h - bar
  lcd.drawFilledRectangle(b.x, y, b.w, bar, C.panel)
  local lq, fm = val(w, "RQly"), val(w, "FM")
  if type(fm) ~= "string" or fm == "" then fm = "--" end
  local cells = {
    { "PİL V", fmt(val(w, "RxBt"), "%.1f") },
    { "AKIM A", fmt(val(w, "Curr"), "%.1f") },
    { "SAAT", w.clock },
    { "LQ %", fmt(lq, "%.0f") },
    { "MOD", fm },
    { "KUMANDA V", fmt(getValue("tx-voltage"), "%.1f") },
  }
  local cw = b.w / #cells
  for i, e in ipairs(cells) do
    local x = floor(b.x + (i - 0.5) * cw)
    lcd.drawText(x, y + 1, e[1], SMLSIZE + CENTER + C.grey)
    lcd.drawText(x, y + 17, e[2], MIDSIZE + CENTER + ((i == 4 and lq and lq < 50) and C.red or C.white))
  end
end

-- Bazi EdgeTX derlemelerinde (Jumper 2.10.1) cubuklarin "ail"/"ele" adi bos;
-- once MIXSRC kimligi, yoksa ad kullanilir.
local function stick(id, name)
  local v = getValue(id or name)
  if type(v) ~= "number" then return 0 end
  return v
end

-- dusuk pil: hucre 3.5 V altinda 2 sn kalirsa 1, 3.3 V altinda 2
local function battery(w, link)
  local now, v = getTime(), val(w, "RxBt")
  if not link or not v or v < 2.5 then
    w.lost = w.lost or now
    if now - w.lost > 1500 then w.cells = nil end -- pil degisimi
    w.lowAt = nil
    return 0
  end
  w.lost = nil
  if not w.cells then w.cells = math.ceil(v / 4.4) end
  local n = w.cells
  if (w.options.Hucre or 0) > 0 then n = w.options.Hucre end
  local cell = v / n
  if cell >= 3.5 then w.lowAt = nil return 0 end
  w.lowAt = w.lowAt or now
  if now - w.lowAt < 200 then return 0 end
  local lvl = cell < 3.3 and 2 or 1
  if w.options.Ses ~= 0 and now - (w.beep or 0) > (lvl == 2 and 200 or 500) then
    w.beep = now
    playTone(lvl == 2 and 1500 or 900, 300, 0)
  end
  return lvl
end

-- ucus suresi: gaz acikken sayar
local function flight(w)
  local now = getTime()
  local d = now - (w.tick or now)
  w.tick = now
  if d > 0 and d < 200 and stick(MIXSRC_Thr, "thr") > -920 then w.cs = (w.cs or 0) + d end
  return floor((w.cs or 0) / 100)
end

local function background(w)
  scan(w)
  battery(w, getRSSI() ~= 0)
  flight(w)
end

local function draw(w, b)
  scan(w)
  local secs = flight(w)
  local link = getRSSI() ~= 0
  local pitch, roll = angle(w, "Ptch"), angle(w, "Roll")
  local sensors = pitch ~= nil and roll ~= nil
  local demo = not sensors and w.options.Demo ~= 0
  if sensors then
    pitch = -pitch -- Betaflight/INAV: arti deger burun asagi
  elseif demo then
    roll = stick(MIXSRC_Ail, "ail") / 1024 * 90
    pitch = -stick(MIXSRC_Ele, "ele") / 1024 * 60
  else
    pitch, roll = 0, 0
  end
  if w.options.PitchTers == 1 then pitch = -pitch end
  if w.options.RollTers == 1 then roll = -roll end

  local small = b.w < 300 or b.h < 180
  local cx = b.x + floor(b.w / 2)
  local live = demo or (sensors and link)
  local full = b
  local bar = small and 0 or 46
  b = { x = b.x, y = b.y, w = b.w, h = b.h - bar }

  scene(b)
  if not small then bank(cx, b.y + 150, 105, roll) end
  plane(b, pitch, roll)

  if not small then
    local spd, alt = val(w, "GSpd"), val(w, "Alt")
    local sf = spd and spd / 120
    if sf then if sf > 1 then sf = 1 elseif sf < 0 then sf = 0 end end
    -- hiz: 0-120 km/h kadran; irtifa: ibrenin bir turu 100 m
    dial(b.x + 50, b.y + 50, 44, "HIZ", fmt(spd, "%.0f"), sf, -135, 135, 6)
    dial(b.x + b.w - 51, b.y + 50, 44, "İRTİFA", fmt(alt, "%.0f"), alt and (alt % 100) / 100, 0, 360, 10)
    local hdg = angle(w, "Yaw")
    if hdg then hdg = hdg % 360 else hdg = val(w, "Hdg") end
    local dt = getDateTime()
    w.clock = fmt(dt.hour, "%02d") .. ":" .. fmt(dt.min, "%02d")
    local by, rx = b.y + b.h - 52, b.x + b.w - 92
    box(b.x + 6, by - 52, 86, "YÖN", fmt(hdg, "%.0f"))
    homeBox(w, link, rx, by - 52, 86)
    box(b.x + 6, by, 86, "YATIŞ", fmt(floor(roll + 0.5), "%.0f"))
    box(rx, by, 86, "EĞİM", fmt(floor(pitch + 0.5), "%.0f"))
    box(cx - 46, by, 92, "SÜRE", fmt(floor(secs / 60), "%02d") .. ":" .. fmt(secs % 60, "%02d"))
    strip(w, full, bar)
  end

  -- durum yazisi; baglanti yoksa donmus veriyi canli gibi gosterme
  local t, col
  if live then t, col = state(pitch, roll)
  elseif not link then t, col = "BAĞLANTI YOK", C.red
  else t, col = "AÇI VERİSİ YOK", C.red end
  local bat = battery(w, link)
  if bat > 0 then
    t, col = bat == 2 and "PİL BİTİYOR - İN" or "PİL AZ - GERİ DÖN", bat == 2 and C.red or C.org
    if getTime() % 100 < 50 then
      for i = 0, 5 do
        lcd.drawRectangle(full.x + i, full.y + i, full.w - 2 * i, full.h - 2 * i, C.red)
      end
    end
  end
  if small then
    lcd.drawFilledRectangle(cx - 70, b.y + 2, 140, 20, col)
    lcd.drawText(cx, b.y + 3, t, SMLSIZE + CENTER + C.white)
  else
    lcd.drawFilledRectangle(cx - 118, b.y + 6, 236, 32, col)
    lcd.drawText(cx, b.y + 8, t, MIDSIZE + CENTER + C.white)
    if demo then
      lcd.drawText(cx - 52, b.y + b.h - 22, "DEMO", SMLSIZE + RIGHT + C.white)
    end
  end
end

local function refresh(w, event, touchState)
  if event ~= nil then
    draw(w, { x = 0, y = 0, w = LCD_W, h = LCD_H })
  else
    draw(w, { x = w.zone.x or 0, y = w.zone.y or 0, w = w.zone.w, h = w.zone.h })
  end
end

return { name = "UCAK", options = options, create = create, update = update, background = background, refresh = refresh }
