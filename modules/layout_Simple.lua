-- =========================================================================
-- RBCT Widget - Simple Mode Layout
-- A low-noise telemetry summary inspired by post-flight debrief panels.
-- This module only renders data already produced by main.lua; it does not
-- change flight detection, counters, alarms, logging, or telemetry services.
-- =========================================================================

local PALETTES = {
  graphite = {
    bg = { 14, 15, 18 },
    panel = { 27, 29, 34 },
    panel2 = { 34, 37, 43 },
    line = { 88, 94, 105 },
    text = { 242, 244, 248 },
    dim = { 155, 160, 170 },
    accent = { 202, 211, 224 },
    good = { 65, 205, 120 },
    warn = { 255, 174, 66 },
    bad = { 255, 76, 86 }
  }
}

local SIMPLE_SKINS = {
  [13] = { accent = { 255, 45, 65 },  bg = { 46, 5, 9 },    panel = { 72, 10, 16 }, panel2 = { 96, 16, 24 } }, -- Red
  [14] = { accent = { 255, 135, 0 },  bg = { 46, 23, 3 },   panel = { 76, 38, 7 }, panel2 = { 102, 52, 10 } }, -- Orange
  [15] = { accent = { 255, 205, 0 },  bg = { 42, 36, 3 },   panel = { 70, 60, 7 }, panel2 = { 94, 82, 10 } }, -- Yellow
  [16] = { accent = { 40, 205, 90 },  bg = { 4, 42, 14 },   panel = { 8, 70, 26 }, panel2 = { 12, 94, 36 } }, -- Green
  [17] = { accent = { 0, 126, 255 },  bg = { 7, 22, 72 },   panel = { 15, 48, 122 }, panel2 = { 22, 61, 143 } }, -- Blue
  [18] = { accent = { 0, 220, 255 },  bg = { 3, 38, 48 },   panel = { 6, 68, 84 }, panel2 = { 10, 92, 112 } }, -- Cyan
  [19] = { accent = { 175, 70, 235 }, bg = { 38, 6, 52 },   panel = { 66, 12, 88 }, panel2 = { 90, 18, 118 } }, -- Violet
  [20] = { accent = { 96, 96, 96 },   bg = { 0, 0, 0 },     panel = { 20, 20, 20 }, panel2 = { 35, 35, 35 } }, -- Black
  [21] = { accent = { 176, 184, 196 },bg = { 50, 54, 60 },  panel = { 70, 75, 84 }, panel2 = { 88, 94, 104 } }, -- Gray
  [23] = { accent = { 255, 105, 180 },bg = { 48, 7, 25 },   panel = { 80, 14, 44 }, panel2 = { 108, 22, 60 } } -- Pink
}

-- Build color skins once when the module is loaded. Every Simple variant
-- shares the same layout and differs only by this palette selection.
for idx, skin in pairs(SIMPLE_SKINS) do
  PALETTES[idx] = {
    bg = skin.bg,
    panel = skin.panel,
    panel2 = skin.panel2,
    line = skin.accent,
    text = { 242, 244, 248 },
    dim = { 155, 160, 170 },
    accent = skin.accent,
    good = { 65, 205, 120 },
    warn = { 255, 174, 66 },
    bad = { 255, 76, 86 }
  }
end

PALETTES[22] = { -- Simple-TRN
  bg = { 0, 0, 0 }, panel = { 0, 0, 0 }, panel2 = { 0, 0, 0 },
  line = { 255, 255, 255 }, text = { 255, 255, 255 }, dim = { 205, 205, 205 },
  accent = { 255, 255, 255 }, good = { 65, 225, 120 }, warn = { 255, 190, 70 },
  bad = { 255, 76, 86 }, transparent = true
}

PALETTES[24] = { -- Simple-LCD
  bg = { 210, 218, 205 }, panel = { 190, 200, 185 }, panel2 = { 175, 185, 170 },
  line = { 20, 25, 20 }, text = { 10, 15, 10 }, dim = { 50, 60, 50 },
  accent = { 20, 25, 20 }, good = { 0, 120, 30 }, warn = { 180, 90, 0 },
  bad = { 190, 20, 20 }
}

local function color(lcd, rgb)
  return lcd.RGB(rgb[1], rgb[2], rgb[3])
end

local function drawBitmap(lcd, bmp, px, py, scale)
  if not bmp then return end
  if lcd.drawBitmap then
    local ok = pcall(lcd.drawBitmap, bmp, px, py, scale or 100)
    if not ok then pcall(lcd.drawBitmap, px, py, bmp, scale or 100) end
  elseif lcd.drawImage then
    pcall(lcd.drawImage, px, py, bmp)
  end
end

local function draw(w, data, ctx)
  local lcd = ctx.lcd
  local X, Y, W, H = ctx.X, ctx.Y, ctx.W, ctx.H
  local CENTER, RIGHT = ctx.CENTER, ctx.RIGHT
  local f_dbl, f_mid = ctx.f_dbl, ctx.f_mid
  local f_sml, f_0 = ctx.f_sml, ctx.f_0
  local f_bold = rawget(_G, "BOLD") or 0
  local bold_font = (f_bold ~= 0) and f_bold or f_sml
  local sw = ctx.sw or 800
  local is_small = sw < 600
  local p = PALETTES[(w and w.active_theme_idx) or 21] or PALETTES.graphite
  -- Simple-TRN remains the legacy white wireframe.  For every coloured
  -- Simple skin, Transp BG hides fills while preserving that skin's accent
  -- as the line colour (e.g. Simple-Red -> red transparent wireframe).
  local is_trn = (p.transparent == true) or (ctx.is_transp == true)

  local C_BG = color(lcd, p.bg)
  local C_PANEL = color(lcd, p.panel)
  local C_PANEL2 = color(lcd, p.panel2)
  local C_LINE = color(lcd, p.line)
  local C_TEXT = color(lcd, p.text)
  local C_DIM = color(lcd, p.dim)
  local C_ACCENT = color(lcd, p.accent)
  local C_GOOD = color(lcd, p.good)
  local C_WARN = color(lcd, p.warn)
  local C_BAD = color(lcd, p.bad)
  local C_SHADOW = lcd.RGB(0, 0, 0)

  local function text(px, py, str, flags, col)
    local dx, dy = X(px), Y(py)
    local fg = (is_trn and col == C_DIM) and C_TEXT or col
    if is_trn then
      lcd.drawText(dx + 2, dy + 2, str, flags + C_SHADOW)
      lcd.drawText(dx + 1, dy + 1, str, flags + C_SHADOW)
    end
    lcd.drawText(dx, dy, str, flags + fg)
  end

  local lang = (w and w.ui_lang) or ctx.ui_lang or "en"
  local function tr(en, tw, cn)
    if lang == "tw" then return tw end
    if lang == "cn" then return cn end
    return en
  end

  -- Prefer the shared dictionary, but retain complete local translations so
  -- this independently loaded module never exposes a key or English fallback
  -- while main.lua/i18n.lua is still cached in radio memory.
  local function label(key, en, tw, cn)
    if ctx.T then
      local ok, translated = pcall(ctx.T, key)
      if ok and translated and translated ~= key then return translated end
    end
    return tr(en, tw, cn)
  end

  local last = (w and w.log_entries and w.log_entries[1]) or nil
  local function lastNum(idx)
    return last and tonumber(last[idx]) or 0
  end
  local function positive(v, fallback)
    v = tonumber(v) or 0
    if v > 0 then return v end
    return tonumber(fallback) or 0
  end
  local function fmtOrDash(v, fmt, suffix)
    v = tonumber(v) or 0
    if v <= 0 then return "--" .. (suffix or "") end
    return string.format(fmt, v) .. (suffix or "")
  end

  local max_rpm = positive(ctx.stat(3, "max"), lastNum(3))
  local max_amp = positive(ctx.amps(ctx.stat(2, "max")), lastNum(4))
  local min_cell = positive(ctx.volts(ctx.stat(15, "min")), lastNum(5))
  local min_bec = positive(ctx.volts(ctx.stat(12, "min")), lastNum(6))
  local used_mah = positive(ctx.stat(4, "max"), lastNum(8))
  local max_power = positive(data.max_power, lastNum(9))
  local hspd_now = tonumber(data.hspd) or 0
  local tspd_now = tonumber(data.tspd) or 0
  local tspd_max = positive(data.max_tspd, ctx.stat(17, "max"))
  local esc_temp = tonumber(data.tesc) or 0
  local mcu_temp = tonumber(ctx.sensor(7)) or 0
  local cell_now = positive(data.vcel, min_cell)
  local bec_now = positive(data.vbec, min_bec)
  local max_engine_temp = positive(ctx.stat(6, "max"), lastNum(7))
  local turbine_fuel = math.max(0, math.min(100, tonumber(ctx.sensor(5)) or 0))
  local turbine_pump = tonumber(ctx.sensor(12)) or 0
  local turbine_ecu = tonumber(ctx.sensor(16)) or 0

  local duration = data.timer or "00:00"
  if (not data.telemetry) and last and last[2] then duration = tostring(last[2]) end

  local status_text = data.arm_on and tr("ARMED", "已解鎖", "已解锁") or tr("SAFE", "鎖定", "锁定")
  local status_col = data.arm_on and C_BAD or C_GOOD
  local bat_idx = (w and w.last_bat_idx and w.last_bat_idx > 0) and w.last_bat_idx or 1
  local model_name = (data.modelName and data.modelName ~= "") and data.modelName or "MODEL"
  local bat_stat = w and w.fleet_stats and w.fleet_stats[bat_idx]
  local bat_cycles = string.format("%d / %d c", bat_stat and bat_stat.today_count or 0, bat_stat and bat_stat.lifetime_cycles or 0)

  if not is_trn then lcd.drawFilledRectangle(ctx.x, ctx.y, ctx.sw, ctx.sh, C_BG) end

  -- Header: keep the model at left and group flight status immediately before
  -- the right-aligned bank indicator, leaving the physical center unobstructed.
  local status_font = (is_small and f_0 or f_mid) + f_bold
  local status_y = is_small and 14 or 8
  text(22, status_y, model_name, status_font, C_ACCENT)
  text(625, status_y, status_text, RIGHT + status_font, status_col)

  local light_val = data.light_val
  local show_light = (light_val ~= nil) or data.is_mk3
  if show_light then
    local light_str = (light_val ~= nil) and tostring(light_val) or "---"
    if type(light_val) == "boolean" then light_str = light_val and "ON" or "OFF" end
    local light_x = (data.is_nitro_mode or data.is_turbine_mode) and 250 or 378
    local light_label = tr("LGT", "光感值", "LGT")
    text(light_x, 207, light_label .. ": " .. light_str, RIGHT + f_sml, data.light_active and C_ACCENT or C_DIM)
  end

  local tx_v = tonumber(data.txVoltage) or 0
  local tx_min, tx_max = 6.0, 8.4
  if tx_v > 0 and tx_v < 5.0 then tx_min, tx_max = 3.0, 4.2 end
  local tx_pct = math.max(0, math.min(100, math.floor(((tx_v - tx_min) / math.max(0.1, tx_max - tx_min)) * 100)))
  local tx_col = C_GOOD
  if tx_pct <= 20 then tx_col = C_BAD
  elseif tx_pct <= 45 then tx_col = C_WARN end

  local bx, by, bw, bh = 700, 198, 72, 27
  if not is_trn then lcd.drawFilledRectangle(X(bx), Y(by), W(bw), H(bh), C_PANEL2) end
  lcd.drawRectangle(X(bx), Y(by), W(bw), H(bh), C_LINE)
  lcd.drawFilledRectangle(X(bx + bw), Y(by + 8), W(4), H(11), C_LINE)
  local tx_fill = math.max(tx_pct > 0 and 2 or 0, math.min(bw - 6, math.floor((tx_pct / 100) * (bw - 6))))
  if tx_fill > 0 then lcd.drawFilledRectangle(X(bx + 3), Y(by + 3), W(tx_fill), H(bh - 6), tx_col) end
  local tx_str = tx_v > 0 and string.format("%.1fV", tx_v) or "--.-V"
  text(bx + bw / 2, by + 4, tx_str, CENTER + f_sml, C_TEXT)

  text(778, status_y, data.bank_str or "BANK --", RIGHT + status_font, C_DIM)
  lcd.drawLine(X(20), Y(48), X(780), Y(48), SOLID, C_LINE)

  -- Model card and identity
  if ctx.heli_pic then
    local frame_x, frame_y = X(22), Y(66)
    local frame_w, frame_h = W(216), H(112)
    local image_w = ctx.heli_draw_w or W(208)
    local image_h = ctx.heli_draw_h or H(104)
    local image_x = frame_x + math.floor((frame_w - image_w) / 2)
    local image_y = frame_y + math.floor((frame_h - image_h) / 2)
    drawBitmap(lcd, ctx.heli_pic, image_x, image_y, ctx.heli_scale or 100)
  else
    text(116, 105, "RBCT", CENTER + f_mid, C_DIM)
  end
  text(252, 78, string.format("BAT %d", bat_idx), bold_font, C_DIM)
  text(252, 104, bat_cycles, bold_font, C_TEXT)
  text(252, 130, ctx.VERSION or "v 1.10.01", bold_font, C_DIM)

  -- Three high-priority flight facts.
  local top_x = { 420, 570, 720 }
  local top_labels = {
    tr("FLIGHT TIME", "飛行時間", "飞行时间"),
    tr("TOTAL", "總計", "总计"),
    tr("USED mAh", "已消耗量", "已消耗量")
  }
  local top_values = {
    duration,
    tostring((w and w.lifetime_count) or 0),
    fmtOrDash(used_mah, "%.0f", "")
  }
  for i = 1, 3 do
    text(top_x[i], 68, top_labels[i], CENTER + f_sml, C_DIM)
    local top_value_font = is_small and f_0 or f_dbl
    if i == 1 then top_value_font = top_value_font + f_bold end
    text(top_x[i], 101, top_values[i], CENTER + top_value_font, C_TEXT)
  end
  text(778, 158, "SIMPLE MODE", RIGHT + bold_font, C_ACCENT)

  lcd.drawLine(X(20), Y(188), X(780), Y(188), SOLID, C_LINE)

  local function metricRow(x1, x2, y, row_label, value, value_color, value_font, label_font, value_y_offset, unit, unit_y_offset)
    local row_color = value_color or C_TEXT
    local value_x = unit and (x2 - 36) or x2
    text(x1, y, row_label, label_font or bold_font, C_TEXT)
    text(value_x, y + (value_y_offset or -3), value, RIGHT + (value_font or bold_font), row_color)
    if unit then
      text(x2, y + (unit_y_offset or value_y_offset or -3), unit, RIGHT + bold_font, row_color)
    end
  end

  local live_value_font = is_small and f_dbl or f_mid
  if data.is_nitro_mode then
    -- Nitro has no ESC/current/power/tail-speed data. Keep only the rotor,
    -- engine temperature and receiver-pack values used by modules/nitro.lua.
    text(400, 203, "NITRO", CENTER + bold_font, C_ACCENT)
    lcd.drawLine(X(273), Y(232), X(273), Y(430), SOLID, C_LINE)
    lcd.drawLine(X(527), Y(232), X(527), Y(430), SOLID, C_LINE)

    text(147, 246, "HSPD RPM", CENTER + bold_font, C_DIM)
    text(147, 285, fmtOrDash(hspd_now, "%.0f", ""), CENTER + live_value_font, C_TEXT)
    text(147, 359, "HSPD Max", CENTER + bold_font, C_DIM)
    text(147, 390, fmtOrDash(max_rpm, "%.0f", ""), CENTER + bold_font, C_TEXT)

    text(400, 246, "ENGINE TEMP", CENTER + bold_font, C_DIM)
    text(400, 285, fmtOrDash(esc_temp, "%.0f", " °C"), CENTER + live_value_font, C_TEXT)
    text(400, 359, "TEMP Max", CENTER + bold_font, C_DIM)
    text(400, 390, fmtOrDash(max_engine_temp, "%.0f", " °C"), CENTER + bold_font, C_TEXT)

    text(653, 246, "RX PACK", CENTER + bold_font, C_DIM)
    text(653, 285, fmtOrDash(bec_now, "%.1f", " V"), CENTER + live_value_font, C_TEXT)
    text(653, 359, "RX Min", CENTER + bold_font, C_DIM)
    text(653, 390, fmtOrDash(min_bec, "%.1f", " V"), CENTER + bold_font, C_TEXT)
  elseif data.is_turbine_mode then
    -- Turbine reuses the established ECU/EGT/core RPM/fuel/pump mappings.
    local ecu_names = { [0] = "READY", [1] = "IGNITION", [2] = "STARTER", [3] = "RUNNING", [4] = "COOLING" }
    local ecu_text = ecu_names[turbine_ecu] or "OFF"
    text(400, 203, "ECU STATUS: " .. ecu_text, CENTER + bold_font, C_ACCENT)

    local function turbineRow(y, label, value, pct, fill_col)
      text(35, y, label, bold_font, C_TEXT)
      if not is_trn then lcd.drawFilledRectangle(X(155), Y(y + 2), W(470), H(19), C_PANEL2) end
      lcd.drawRectangle(X(155), Y(y + 2), W(470), H(19), C_LINE)
      local fill_w = math.floor(466 * math.max(0, math.min(1, pct)))
      if fill_w > 0 then lcd.drawFilledRectangle(X(157), Y(y + 4), W(fill_w), H(15), fill_col) end
      text(765, y - 2, value, RIGHT + bold_font, C_TEXT)
    end

    turbineRow(245, "EGT", fmtOrDash(esc_temp, "%.0f", " °C"), esc_temp / 1000, esc_temp > 800 and C_BAD or C_WARN)
    turbineRow(291, "CORE RPM", fmtOrDash(hspd_now, "%.0f", ""), hspd_now / 200000, C_TEXT)
    turbineRow(337, "FUEL", string.format("%d%%", math.floor(turbine_fuel + 0.5)), turbine_fuel / 100,
      turbine_fuel < 20 and C_BAD or (turbine_fuel < 40 and C_WARN or C_GOOD))
    turbineRow(383, "PUMP", fmtOrDash(turbine_pump, "%.1f", " V"), turbine_pump / 10,
      turbine_pump > 0 and turbine_pump < 4.0 and C_BAD or C_TEXT)
  else
    -- Electric summary uses balanced 50/50 columns. Right-aligned values keep
    -- five-digit live RPM readings clear of the CJK labels.
    -- EdgeTX has no native font step between the standard 16 px face and
    -- MIDSIZE (about 24 px). Use the lighter MIDSIZE face for the four rows,
    -- while keeping the section heading at its original compact bold size.
    local left_label_font = is_small and f_0 or f_mid
    local data_font = left_label_font + f_bold
    text(22, 203, label("simple_flight", "FLIGHT", "飛行", "飞行"), bold_font, C_ACCENT)
    metricRow(22, 378, 238, label("simple_hspd", "HSPD RPM", "主旋翼轉速", "主旋翼转速"), fmtOrDash(hspd_now, "%.0f", ""), C_TEXT, data_font, left_label_font, 0)
    metricRow(22, 378, 291, label("simple_hspd_max", "HSPD Max", "主旋翼最高", "主旋翼最高"), fmtOrDash(max_rpm, "%.0f", ""), nil, data_font, left_label_font, 0)
    metricRow(22, 378, 344, label("simple_tspd", "TSPD RPM", "尾旋翼轉速", "尾旋翼转速"), fmtOrDash(tspd_now, "%.0f", ""), C_TEXT, data_font, left_label_font, 0)
    metricRow(22, 378, 397, label("simple_tspd_max", "TSPD Max", "尾旋翼最高", "尾旋翼最高"), fmtOrDash(tspd_max, "%.0f", ""), nil, data_font, left_label_font, 0)

    lcd.drawLine(X(400), Y(205), X(400), Y(430), SOLID, C_LINE)

    text(422, 203, label("simple_power", "POWER", "電流 / 功率", "电流 / 功率"), bold_font, C_ACCENT)
    metricRow(422, 778, 238, label("col_esc_t", "ESC Temp", "電變溫度", "电调温度"), fmtOrDash(esc_temp, "%.0f", ""), esc_temp >= 60 and C_WARN or C_TEXT, data_font, left_label_font, 0, "°C", 14)
    metricRow(422, 778, 291, label("simple_mcu_t", "MCU Temp", "飛控溫度", "飞控温度"), fmtOrDash(mcu_temp, "%.0f", ""), nil, data_font, left_label_font, 0, "°C", 14)
    metricRow(422, 778, 344, label("simple_amps_max", "Amps Max", "最高電流", "最高电流"), fmtOrDash(max_amp, "%.1f", ""), nil, data_font, left_label_font, 0, "A", 14)
    metricRow(422, 778, 397, label("simple_peak_w", "Peak Watts", "最高功率", "最高功率"), fmtOrDash(max_power, "%.0f", ""), nil, data_font, left_label_font, 0, "W", 14)
  end

  -- Bottom status bar: electric packs are normalized by detected cell count;
  -- turbine uses fuel percentage; nitro shows receiver-pack voltage only.
  local pack_v = tonumber(data.vbat) or 0
  local pack_cells = math.floor((tonumber(data.cells) or 0) + 0.5)
  local bar_cell = 0
  if pack_v > 0 and pack_cells > 0 then
    bar_cell = pack_v / pack_cells
  else
    -- Keep the Cell telemetry value as a safe fallback when pack voltage or
    -- cell count has not arrived yet.
    bar_cell = tonumber(cell_now) or 0
  end
  local bar_pct = 0
  local bar_has_fill = false
  local pct_text = "--%"
  if data.is_turbine_mode then
    bar_pct = math.floor(turbine_fuel + 0.5)
    bar_has_fill = true
    pct_text = "FUEL " .. string.format("%d%%", bar_pct)
  elseif data.is_nitro_mode then
    -- Receiver-pack chemistry/cell count is not known, so do not invent a
    -- percentage. Show its measured voltage without a misleading fill.
    pct_text = bec_now > 0 and string.format("RX %.1fV", bec_now) or "RX --.-V"
  elseif bar_cell > 0 then
    bar_pct = math.max(0, math.min(100, math.floor((((bar_cell - 3.8) / 0.4) * 100) + 0.5)))
    bar_has_fill = true
    pct_text = string.format("%d%%", bar_pct)
  end
  local bar_col = C_BAD
  if bar_pct >= 67 then bar_col = C_GOOD
  elseif bar_pct >= 25 then bar_col = C_WARN end

  if not is_trn then lcd.drawFilledRectangle(X(20), Y(444), W(760), H(25), C_PANEL) end
  local bar_fill = math.floor(760 * (bar_pct / 100))
  if bar_has_fill then bar_fill = math.max(6, bar_fill) else bar_fill = 0 end
  if bar_fill > 0 then lcd.drawFilledRectangle(X(20), Y(444), W(bar_fill), H(25), bar_col) end
  lcd.drawRectangle(X(20), Y(444), W(760), H(25), C_LINE)

  local left_text = tr("TODAY", "本日", "本日") .. ": " .. tostring((w and w.flight_count) or 0)
  local clock_text = data.timeStr or "--:--"
  text(30, 448, left_text, f_sml, C_TEXT)
  text(400, 448, pct_text, CENTER + f_sml, C_TEXT)
  text(770, 448, clock_text, RIGHT + f_sml, C_TEXT)

  -- Battery-connected banner. Simple layouts return before main.lua's
  -- standard dashboard banner renderer, so mirror it locally. The existing
  -- main touch handler still dismisses this area and opens the battery popup.
  local now_t = getTime and getTime() or 0
  local prompt_t = tonumber(w and w.bat_prompt_timer) or -10000
  local banner_dur = 1000
  local is_banner = prompt_t > 0 and (now_t - prompt_t < banner_dur) and (not data.arm_on)
  if is_banner then
    local active_bat = tonumber(w and w.last_bat_idx) or -1
    local bat_str = active_bat > 0 and ("BAT " .. active_bat) or tr("Default BAT", "預設電池", "默认电池")
    if active_bat > 0 and w.fleet_stats and w.fleet_stats[active_bat] then
      local st = w.fleet_stats[active_bat]
      bat_str = string.format("BAT %d (%d/%dc)", active_bat, st.today_count or 0, st.lifetime_cycles or 0)
    end

    local prompt_txt
    if is_small then
      prompt_txt = tr("BAT CONNECTED: ", "電池連線: ", "电池连接: ") .. bat_str
    else
      prompt_txt = tr(
        "BATTERY CONNECTED: Logging to ",
        "電池已連線: 將記錄於 ",
        "电池已连接: 将记录于 "
      ) .. bat_str .. tr(" (Switch 1~6)", " (不是請按開關 1~6 切換)", " (不是请按开关 1~6 切换)")
    end

    local elapsed = math.max(0, now_t - prompt_t)
    local progress_w = math.floor(W(636) * (1 - (elapsed / banner_dur)))
    local banner_yellow = lcd.RGB(255, 205, 0)
    lcd.drawFilledRectangle(X(80), Y(6), W(640), H(38), banner_yellow)
    lcd.drawRectangle(X(80), Y(6), W(640), H(38), C_SHADOW, 2)
    if progress_w > 0 then lcd.drawFilledRectangle(X(82), Y(40), progress_w, H(4), C_BAD) end
    lcd.drawText(X(400), Y(14), prompt_txt, CENTER + f_sml + C_SHADOW)
  end
end

local function openPopup(w, name)
  w.active_popup = name
  w.popup_open_t = getTime()
  w.popup_open_seq = w.touch_seq
  w.wait_release = true
end

local function handleTouch(w, tx, ty, ctx)
  local X, Y = ctx.X, ctx.Y
  if ty >= Y(55) and ty <= Y(185) then
    openPopup(w, "telemetry_info")
    if playTone then pcall(playTone, 1600, 80, 50, 0) end
    return true
  elseif tx < X(400) and ty > Y(185) and ty < Y(440) then
    openPopup(w, "power_stats")
    if playTone then pcall(playTone, 2200, 80, 50, 0) end
    return true
  elseif tx >= X(400) and ty > Y(185) and ty < Y(440) then
    w.viewing_bat_idx = (w.last_bat_idx and w.last_bat_idx > 0) and w.last_bat_idx or 1
    openPopup(w, "battery")
    if playTone then pcall(playTone, 2000, 80, 50, 0) end
    return true
  elseif ty >= Y(440) then
    openPopup(w, "session_stats")
    if playTone then pcall(playTone, 1500, 80, 50, 0) end
    return true
  end
  return false
end

return {
  draw = draw,
  handleTouch = handleTouch
}
