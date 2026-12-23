-- UFUK: yapay ufuk + telemetri (EdgeTX renkli ekran, 480x320 Jumper T15)
-- Telemetri: CRSF / ELRS (Betaflight, INAV). Ptch / Roll sensorleri gerekir.
-- Ptch sensoru yoksa ve Demo aciksa ufuk aileron ve elevator cubuklariyla hareket eder.

local floor, sin, cos, rad, deg = math.floor, math.sin, math.cos, math.rad, math.deg
local UNIT_DEG = 20

local options = {
  { "Demo", BOOL, 1 },
  { "PitchTers", BOOL, 0 },
  { "RollTers", BOOL, 0 },
}

local C
local function colors()
  C = {
    sky = lcd.RGB(30, 110, 200), gnd = lcd.RGB(125, 80, 35),
    white = lcd.RGB(255, 255, 255), yel = lcd.RGB(255, 210, 0),
    red = lcd.RGB(230, 40, 40), grn = lcd.RGB(70, 220, 90),
    panel = lcd.RGB(18, 22, 28), grey = lcd.RGB(165, 175, 185),
  }
end

local function create(zone, opts)
  colors()
  return { zone = zone, options = opts, ids = {}, nextScan = 0 }
end

local function update(w, opts) w.options = opts end

local NAMES = { "Ptch", "Roll", "Yaw", "Hdg", "Alt", "VSpd", "GSpd", "RxBt", "Curr", "Capa", "Bat%", "RQly", "Sats", "FM" }

local function scan(w)
  local now = getTime()
  if now < w.nextScan then return end
  w.nextScan = now + 200
  for _, n in ipairs(NAMES) do
    w.ids[n] = getFieldInfo(n) or false
  end
end

local function val(w, n)
  local f = w.ids[n]
  if not f then return nil end
  local v = getValue(f.id)
  if n ~= "FM" and type(v) ~= "number" then return nil end
  return v
end

-- aci sensoru: birim derece degilse radyan kabul edilir
local function angle(w, n)
  local v = val(w, n)
  if not v then return nil end
  if w.ids[n].unit == UNIT_DEG then return v end
  return deg(v)
end

-- negatif koordinat gondermemek icin cizgiyi dikdortgene kirp (Liang-Barsky)
local function line(b, x1, y1, x2, y2, col)
  local t0, t1, dx, dy = 0, 1, x2 - x1, y2 - y1
  local p = { -dx, dx, -dy, dy }
  local q = { x1 - b.x, b.x + b.w - 1 - x1, y1 - b.y, b.y + b.h - 1 - y1 }
  for i = 1, 4 do
    if p[i] == 0 then
      if q[i] < 0 then return end
    else
      local r = q[i] / p[i]
      if p[i] < 0 then
        if r > t1 then return end
        if r > t0 then t0 = r end
      else
        if r < t0 then return end
        if r < t1 then t1 = r end
      end
    end
  end
  lcd.drawLine(floor(x1 + t0 * dx + 0.5), floor(y1 + t0 * dy + 0.5),
               floor(x1 + t1 * dx + 0.5), floor(y1 + t1 * dy + 0.5), SOLID, col)
end

local function thick(b, x1, y1, x2, y2, col)
  line(b, x1, y1, x2, y2, col)
  line(b, x1, y1 + 1, x2, y2 + 1, col)
end

local function ground(b, hx, hy, nx, ny)
  local r, d = b.x + b.w - 1, b.y + b.h - 1
  local c = { { b.x, b.y }, { r, b.y }, { r, d }, { b.x, d } }
  local out = {}
  for i = 1, 4 do
    local a, e = c[i], c[i % 4 + 1]
    local da = (a[1] - hx) * nx + (a[2] - hy) * ny
    local de = (e[1] - hx) * nx + (e[2] - hy) * ny
    if da >= 0 then out[#out + 1] = a end
    if (da >= 0) ~= (de >= 0) then
      local t = da / (da - de)
      out[#out + 1] = { floor(a[1] + t * (e[1] - a[1]) + 0.5), floor(a[2] + t * (e[2] - a[2]) + 0.5) }
    end
  end
  for i = 2, #out - 1 do
    lcd.drawFilledTriangle(out[1][1], out[1][2], out[i][1], out[i][2], out[i + 1][1], out[i + 1][2], C.gnd)
  end
end

-- EdgeTX'in string.format'i fazladan deger dondurebiliyor; tek degere indir
local function fmt(v, f)
  if not v then return "--" end
  local s = string.format(f, v)
  return s
end

local function box(x, y, w, h, label, value, col)
  lcd.drawFilledRectangle(x, y, w, h, C.panel)
  lcd.drawText(x + 5, y + 2, label, SMLSIZE + C.grey)
  lcd.drawText(x + w - 5, y + h - 27, value, MIDSIZE + RIGHT + (col or C.white))
end

-- Bazi EdgeTX derlemelerinde (Jumper 2.10.1) cubuklarin "ail"/"ele" adi bos;
-- once MIXSRC kimligi, yoksa ad kullanilir.
local function stick(id, name)
  local v = getValue(id or name)
  if type(v) ~= "number" then return 0 end
  return v
end

local function draw(w, b)
  scan(w)
  local link = getRSSI() ~= 0
  local pitch, roll = angle(w, "Ptch"), angle(w, "Roll")
  local sensors = pitch ~= nil and roll ~= nil
  local demo = not sensors and w.options.Demo ~= 0

  if sensors then
    pitch = -pitch -- Betaflight/INAV: arti deger burun asagi
  elseif demo then
    roll = stick(MIXSRC_Ail, "ail") / 1024 * 60
    pitch = -stick(MIXSRC_Ele, "ele") / 1024 * 30
  else
    pitch, roll = 0, 0
  end
  if w.options.PitchTers == 1 then pitch = -pitch end
  if w.options.RollTers == 1 then roll = -roll end
  -- burun dikeyi gecerse ekran tasmasin
  if pitch > 90 then pitch = 90 elseif pitch < -90 then pitch = -90 end

  local small = b.w < 300 or b.h < 180
  local bar = small and 0 or 46
  local a = { x = b.x, y = b.y, w = b.w, h = b.h - bar }
  local cx, cy = floor(a.x + a.w / 2), floor(a.y + a.h / 2)
  local ppd = a.h / 60 -- ekran boyu 60 derece
  local s, c = sin(rad(roll)), cos(rad(roll))
  local hx, hy = cx + pitch * ppd * s, cy + pitch * ppd * c

  lcd.drawFilledRectangle(a.x, a.y, a.w, a.h, C.sky)
  ground(a, hx, hy, s, c)
  thick(a, hx - 700 * c, hy + 700 * s, hx + 700 * c, hy - 700 * s, C.white)

  -- egim merdiveni: orta alana kirpilir ki kutularla cakismasin
  local lad = { x = cx - floor(a.w * 0.22), y = a.y + (small and 2 or 52), w = floor(a.w * 0.44), h = a.h - (small and 4 or 60) }
  for p = -80, 80, 10 do
    if p ~= 0 then
      local d = (pitch - p) * ppd
      if d > -a.h and d < a.h then
        local mx, my = cx + d * s, cy + d * c
        local l = a.w * ((p % 20 == 0) and 0.09 or 0.05)
        line(lad, mx - l * c, my + l * s, mx + l * c, my - l * s, C.white)
        local tx, ty = floor(mx + (l + 14) * c), floor(my - (l + 14) * s)
        if not small and p % 20 == 0 and tx > lad.x and tx < lad.x + lad.w - 14 and ty > lad.y + 8 and ty < lad.y + lad.h - 10 then
          lcd.drawText(tx, ty - 8, tostring(math.abs(p)), SMLSIZE + CENTER + C.white)
        end
      end
    end
  end

  -- sabit ucak simgesi: arkadan gorunus (kanatlar, govde, kuyruk)
  local k = floor(a.w * (small and 0.2 or 0.17))
  local u = small and 1 or 2
  local function ucak(g, col)
    lcd.drawFilledTriangle(cx - k - g, cy - g, cx, cy - 3 * u - g, cx, cy + 3 * u + g, col)
    lcd.drawFilledTriangle(cx + k + g, cy - g, cx, cy - 3 * u - g, cx, cy + 3 * u + g, col)
    lcd.drawFilledTriangle(cx - 2 * u - g, cy, cx + 2 * u + g, cy, cx, cy - 15 * u - g, col)
    lcd.drawFilledRectangle(cx - floor(k * 0.38) - g, cy - 11 * u - g, 2 * (floor(k * 0.38) + g) + 1, 2 * u + 2 * g, col)
    lcd.drawFilledCircle(cx, cy, 5 * u + g, col)
  end
  ucak(2, C.panel)
  ucak(0, C.yel)

  if not small then
    -- yatis skalasi
    local R = a.h * 0.5 - 8
    for _, t in ipairs({ -60, -45, -30, -20, -10, 0, 10, 20, 30, 45, 60 }) do
      local st, ct = sin(rad(t)), cos(rad(t))
      local len = (t % 30 == 0) and 11 or 6
      line(a, cx + R * st, cy - R * ct, cx + (R - len) * st, cy - (R - len) * ct, C.white)
    end
    local rr = roll
    if rr > 60 then rr = 60 elseif rr < -60 then rr = -60 end
    local sp, cp = sin(rad(rr)), cos(rad(rr))
    local R1, R2 = R - 13, R - 25
    lcd.drawFilledTriangle(floor(cx + R1 * sp), floor(cy - R1 * cp),
      floor(cx + R2 * sp - 7 * cp), floor(cy - R2 * cp - 7 * sp),
      floor(cx + R2 * sp + 7 * cp), floor(cy - R2 * cp + 7 * sp), C.yel)

    -- yan kutular
    local bw, bh = 92, 48
    local rx = a.x + a.w - bw - 6
    local hdg = angle(w, "Yaw")
    if hdg then hdg = hdg % 360 end
    if not hdg then hdg = val(w, "Hdg") end
    box(a.x + 6, a.y + 6, bw, bh, "YATIŞ", fmt(roll, "%.0f"))
    box(rx, a.y + 6, bw, bh, "EĞİM", fmt(pitch, "%.0f"))
    box(a.x + 6, cy - 24, bw, bh, "HIZ km/sa", fmt(val(w, "GSpd"), "%.0f"))
    box(rx, cy - 24, bw, bh, "İRTİFA m", fmt(val(w, "Alt"), "%.0f"))
    box(a.x + 6, a.y + a.h - bh - 6, bw, bh, "YÖN", fmt(hdg, "%.0f"))
    box(rx, a.y + a.h - bh - 6, bw, bh, "UYDU", fmt(val(w, "Sats"), "%.0f"))

    -- alt serit
    local y = b.y + b.h - bar
    lcd.drawFilledRectangle(b.x, y, b.w, bar, C.panel)
    local lq = val(w, "RQly")
    local lqc = C.grn
    if lq and lq < 50 then lqc = C.red elseif lq and lq < 70 then lqc = C.yel end
    local fm = val(w, "FM")
    if type(fm) ~= "string" or fm == "" then fm = "--" end
    local cells = {
      { "PİL V", fmt(val(w, "RxBt"), "%.1f") },
      { "AKIM A", fmt(val(w, "Curr"), "%.1f") },
      { "mAh", fmt(val(w, "Capa"), "%.0f") },
      { "LQ %", fmt(lq, "%.0f"), lq and lqc },
      { "MOD", fm },
      { "KUMANDA V", fmt(getValue("tx-voltage"), "%.1f") },
    }
    local cw = b.w / #cells
    for i, e in ipairs(cells) do
      local x = floor(b.x + (i - 0.5) * cw)
      lcd.drawText(x, y + 1, e[1], SMLSIZE + CENTER + C.grey)
      lcd.drawText(x, y + 17, e[2], MIDSIZE + CENTER + (e[3] or C.white))
    end
  end

  -- durum uyarisi: donmus veriyi canli gibi gosterme
  local msg, mc
  if demo then msg, mc = "DEMO - çubuklar", C.panel
  elseif not link then msg, mc = "BAĞLANTI YOK", C.red
  elseif not sensors then msg, mc = "AÇI VERİSİ YOK", C.red end
  if msg then
    local mw = small and 130 or 170
    local my = a.y + a.h - 28
    lcd.drawFilledRectangle(cx - floor(mw / 2), my, mw, 22, mc)
    lcd.drawText(cx, my + 2, msg, SMLSIZE + CENTER + C.white)
  end
end

local function refresh(w, event, touchState)
  if event ~= nil then
    draw(w, { x = 0, y = 0, w = LCD_W, h = LCD_H })
  else
    draw(w, { x = w.zone.x or 0, y = w.zone.y or 0, w = w.zone.w, h = w.zone.h })
  end
end

return { name = "UFUK", options = options, create = create, update = update, refresh = refresh }
