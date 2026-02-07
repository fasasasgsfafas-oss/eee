local sx, sy = guiGetScreenSize()

local panel = {
    width = 560,
    height = 280,
    marginBottom = 24,
    smoothSpeed = 0,
    smoothRPM = 0,
    smoothTemp = 70,
    smoothFuel = 100,
    currentFuel = {},
    blinkClock = 0,
    leftSignal = false,
    rightSignal = false,
}

local colors = {
    bg = tocolor(6, 10, 20, 185),
    ring = tocolor(27, 37, 58, 220),
    tick = tocolor(170, 183, 210, 220),
    text = tocolor(232, 240, 255, 235),
    danger = tocolor(244, 70, 87, 255),
    warn = tocolor(255, 190, 55, 255),
    ok = tocolor(76, 220, 128, 255),
    needle = tocolor(255, 90, 90, 240),
    secondaryNeedle = tocolor(115, 185, 255, 240),
    glass = tocolor(255, 255, 255, 18),
    shadow = tocolor(0, 0, 0, 90),
    muted = tocolor(108, 124, 154, 255),
}

local function clamp(value, min, max)
    if value < min then
        return min
    end

    if value > max then
        return max
    end

    return value
end

local function lerp(from, to, alpha)
    return from + (to - from) * alpha
end

local function getVehicleSpeed(vehicle)
    local vx, vy, vz = getElementVelocity(vehicle)
    return (vx * vx + vy * vy + vz * vz) ^ 0.5 * 180
end

local function getFuel(vehicle)
    local id = tostring(vehicle)
    if not panel.currentFuel[id] then
        local sharedFuel = getElementData(vehicle, "hud:fuel")
        panel.currentFuel[id] = tonumber(sharedFuel) or 100
    end

    return panel.currentFuel[id]
end

local function updateFuel(vehicle, speed)
    local id = tostring(vehicle)
    local fuel = getFuel(vehicle)
    local engineOn = getVehicleEngineState(vehicle)

    if engineOn then
        local consumption = 0.0022 + (speed / 36000)
        fuel = clamp(fuel - consumption, 0, 100)
        panel.currentFuel[id] = fuel
        setElementData(vehicle, "hud:fuel", fuel, false)
    end

    return fuel
end

local function drawGauge(cx, cy, radius, minValue, maxValue, value, title, unit, startAngle, endAngle, dangerThreshold)
    local span = endAngle - startAngle
    dxDrawCircle(cx, cy, radius, startAngle, endAngle, colors.ring, colors.ring, 42, 2)
    dxDrawCircle(cx, cy, radius - 18, startAngle, endAngle, tocolor(15, 20, 34, 230), tocolor(15, 20, 34, 230), 42, 2)

    for i = 0, 10 do
        local p = i / 10
        local angle = startAngle + span * p
        local rad = math.rad(angle)
        local outer = radius - 2
        local inner = radius - (i % 2 == 0 and 20 or 12)
        local x1 = cx + math.cos(rad) * outer
        local y1 = cy + math.sin(rad) * outer
        local x2 = cx + math.cos(rad) * inner
        local y2 = cy + math.sin(rad) * inner
        dxDrawLine(x1, y1, x2, y2, colors.tick, i % 2 == 0 and 2 or 1)
    end

    local normalized = clamp((value - minValue) / (maxValue - minValue), 0, 1)
    local angle = startAngle + span * normalized
    local needleColor = dangerThreshold and value >= dangerThreshold and colors.danger or colors.needle
    local rad = math.rad(angle)
    local nx = cx + math.cos(rad) * (radius - 34)
    local ny = cy + math.sin(rad) * (radius - 34)

    dxDrawLine(cx, cy, nx, ny, needleColor, 4)
    dxDrawCircle(cx, cy, 7, 0, 360, colors.secondaryNeedle, colors.secondaryNeedle, 18, 1)

    dxDrawText(title, cx - 90, cy + radius * 0.25, cx + 90, cy + radius * 0.25 + 22, colors.muted, 1, "default-bold", "center", "top")
    dxDrawText(string.format("%03d %s", math.floor(value + 0.5), unit), cx - 95, cy + radius * 0.42, cx + 95, cy + radius * 0.42 + 32, colors.text, 1.2, "default-bold", "center", "top")
end

local function drawBar(x, y, width, height, label, value, maxValue, color)
    local normalized = clamp(value / maxValue, 0, 1)
    dxDrawRectangle(x, y, width, height, tocolor(12, 16, 28, 205))
    dxDrawRectangle(x + 2, y + 2, (width - 4) * normalized, height - 4, color)
    dxDrawText(label, x, y - 16, x + width, y, colors.text, 1, "default-bold", "left", "bottom")
    dxDrawText(string.format("%d%%", math.floor(normalized * 100 + 0.5)), x, y, x + width - 4, y + height, colors.text, 0.95, "default-bold", "right", "center")
end

local function drawIndicators(x, y, width, height, vehicle, speed)
    local engineOn = getVehicleEngineState(vehicle)
    local batteryOn = not engineOn
    local handbrakeOn = getControlState("handbrake")

    panel.blinkClock = panel.blinkClock + (getTickCount() % 1000)
    local blink = math.floor(getTickCount() / 400) % 2 == 0

    local signals = {
        { label = "BATT", active = batteryOn, color = colors.danger },
        { label = "<", active = panel.leftSignal and blink, color = colors.ok },
        { label = ">", active = panel.rightSignal and blink, color = colors.ok },
        { label = "P", active = handbrakeOn, color = colors.warn },
        { label = "ENG", active = speed > 140, color = colors.warn },
    }

    local itemWidth = (width - 10) / #signals
    for i, item in ipairs(signals) do
        local ix = x + (i - 1) * itemWidth
        local boxColor = item.active and item.color or tocolor(35, 45, 68, 190)
        dxDrawRectangle(ix, y, itemWidth - 2, height, boxColor)
        dxDrawText(item.label, ix, y, ix + itemWidth - 2, y + height, tocolor(8, 10, 15, 235), 1, "default-bold", "center", "center")
    end
end

bindKey("q", "down", function()
    panel.leftSignal = not panel.leftSignal
    if panel.leftSignal then
        panel.rightSignal = false
    end
end)

bindKey("e", "down", function()
    panel.rightSignal = not panel.rightSignal
    if panel.rightSignal then
        panel.leftSignal = false
    end
end)

bindKey("l", "down", function()
    panel.leftSignal = false
    panel.rightSignal = false
end)

addEventHandler("onClientRender", root, function()
    local vehicle = getPedOccupiedVehicle(localPlayer)
    if not vehicle or getVehicleController(vehicle) ~= localPlayer then
        return
    end

    local speed = clamp(getVehicleSpeed(vehicle), 0, 320)
    local gear = getVehicleCurrentGear(vehicle)
    local rpmTarget = clamp((speed * 42) + (gear * 750), 0, 9000)

    panel.smoothSpeed = lerp(panel.smoothSpeed, speed, 0.12)
    panel.smoothRPM = lerp(panel.smoothRPM, rpmTarget, 0.12)

    local tempTarget = 70 + clamp(speed / 7, 0, 50)
    if not getVehicleEngineState(vehicle) then
        tempTarget = clamp(tempTarget - 15, 50, 120)
    end

    panel.smoothTemp = lerp(panel.smoothTemp, tempTarget, 0.02)

    local fuel = updateFuel(vehicle, panel.smoothSpeed)
    panel.smoothFuel = lerp(panel.smoothFuel, fuel, 0.015)

    local panelX = (sx - panel.width) / 2
    local panelY = sy - panel.height - panel.marginBottom
    local speedCX = panelX + 170
    local rpmCX = panelX + 390
    local gaugeCY = panelY + 135

    dxDrawRectangle(panelX, panelY, panel.width, panel.height, colors.bg)
    dxDrawRectangle(panelX + 8, panelY + 8, panel.width - 16, panel.height - 16, tocolor(8, 12, 25, 210))
    dxDrawRectangle(panelX + 8, panelY + 8, panel.width - 16, 2, colors.glass)

    drawGauge(speedCX, gaugeCY, 108, 0, 320, panel.smoothSpeed, "VELOCIDADE", "KM/H", 145, 395, 260)
    drawGauge(rpmCX, gaugeCY, 108, 0, 9000, panel.smoothRPM, "RPM", "RPM", 145, 395, 7800)

    drawBar(panelX + 40, panelY + 235, 220, 20, "TEMPERATURA", panel.smoothTemp, 120, panel.smoothTemp > 100 and colors.danger or colors.secondaryNeedle)
    drawBar(panelX + 300, panelY + 235, 220, 20, "COMBUSTÍVEL", panel.smoothFuel, 100, panel.smoothFuel < 20 and colors.warn or colors.ok)

    drawIndicators(panelX + 34, panelY + 198, panel.width - 68, 26, vehicle, panel.smoothSpeed)

    dxDrawText(string.format("MARCHA %s", gear > 0 and tostring(gear) or "R/N"), panelX + 10, panelY + 10, panelX + panel.width - 10, panelY + 42, colors.text, 1.1, "default-bold", "center", "center")
end)
