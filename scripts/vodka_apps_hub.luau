local phone = vise.gameui.phone
local UI = require("phone_app")
local key = "vodka_apps_hub"
local icon, tile
local elapsed = 0
local waitForRelease = false
local pending
local handoff = 0
local displayWait = 0
local hub = UI.create_app({ id = key, title = "Apps" })

local Draw = require("ui_kit_draw")
local Helpers = require("vise_helpers")
local N = vise.native
local surface
local activeRows = {}
local loadedIcons = {}
local iconFiles = {
    PandaMart = "pandamart-icon.png",
    Pandakea = "pandakea-icon.png",
    ["Personal Vessel"] = "nmvi_app_personal_vessel.png",
    ["Brian's Marina"] = "nmvi_app_personal_vessel.png",
}

local function call(name, signature, ...)
    local ok, value = pcall(N.call, name, signature, ...)
    if ok then return value end
    return nil
end

local function handset()
    local ped = Helpers.player_ped()
    if not ped then return end
    local model = call("MOBILE::_GET_MOBILE_PHONE_MODEL_FOR_PED", "h->u64", ped)
    if type(model) ~= "string" then return end
    for _, side in ipairs({ "RIGHT", "LEFT" }) do
        local entity = call("ENTITY::_GET_ENTITY_ATTACHED_TO_PED_" .. side .. "_HAND", "h->h", ped)
        if entity and N.handle_valid(entity)
            and call("ENTITY::DOES_ENTITY_EXIST", "h->b", entity)
            and call("ENTITY::GET_ENTITY_MODEL", "h->u64", entity) == model then
            return entity, model
        end
    end
end

local function currentTarget(entity)
    return call("HUD::_GET_ENTITY_RENDER_TARGET_ID", "h,i32->i32", entity, 0)
end

local function bind(entity, target)
    return call("GRAPHICS::_UPDATE_RENDER_TARGET_ON_ENTITY", "h,i32,i32->i32", entity, 0, target) == 1
end

local function releaseSurface()
    local old = surface
    if not old then return true end
    if old.bound and N.handle_valid(old.entity) then
        local alive = call("ENTITY::DOES_ENTITY_EXIST", "h->b", old.entity)
        if alive == nil then return false end
        if alive then
            local model = call("ENTITY::GET_ENTITY_MODEL", "h->u64", old.entity)
            if model == nil then return false end
            if model == old.model then
                local target = currentTarget(old.entity)
                if type(target) ~= "number" or target <= 0 then return false end
                if (target == old.id or target == old.original) and not bind(old.entity, old.original) then
                    return false
                end
            end
        end
    end
    call("GRAPHICS::_DEALLOCATE_RENDER_TARGET", "i32->", old.id)
    surface = nil
    return true
end

local function paintPage()
    Draw.rect(0, 0, 690, 1206, { 22, 27, 38, 1 })
    Draw.text("Apps", 48, 125, { size = 60, bold = true })
    local first = math.max(1, hub.selected - 5)
    for index = first, math.min(#activeRows, first + 5) do
        local row = activeRows[index]
        local y = 235 + (index - first) * 125
        local selected = index == hub.selected
        Draw.rect(42, y, 606, 108, selected and { 60, 79, 110, 1 } or { 35, 43, 59, 1 })
        local picture = loadedIcons[row.label]
        if picture then
            Draw.image(picture, 62, y + 16, 76, 76)
        else
            Draw.rect(62, y + 16, 76, 76, { 85, 110, 150, 1 })
            Draw.text(row.label:sub(1, 1), 100, y + 33, { size = 36, bold = true, align = "center" })
        end
        Draw.text(row.label, 165, y + 33, { size = 36, max_width = 450 })
    end
    Draw.text("A  Open     B  Back", 345, 1080, { size = 26, align = "center" })
end

local function present(dt)
    local entity, model = handset()
    if not entity then return false end
    if surface and (surface.entity ~= entity or surface.model ~= model) and not releaseSurface() then
        return false
    end
    if not surface then
        local original = currentTarget(entity)
        if type(original) ~= "number" or original <= 0 then return false end
        local id = call("GRAPHICS::_ALLOCATE_RENDER_TARGET", "i32,i32,i32,b->i32", 690, 1206, 28, false)
        if type(id) ~= "number" or id <= 0 or id == original then return false end
        surface = { entity = entity, model = model, id = id, original = original, age = 0 }
    end
    local current = surface
    current.age += 1
    if current.bound and current.selected == hub.selected and current.age ~= 5 and current.age ~= 14 then
        return true
    end
    local default = call("HUD::GET_DEFAULT_SCRIPT_RENDERTARGET_RENDER_ID", "->i32")
    if type(default) ~= "number" or default < 0 then return false end
    Draw.begin_frame(dt)
    if Draw.backend() ~= "game" then
        Draw.end_frame()
        return false
    end
    Draw.set_screen(690, 1206)
    call("HUD::SET_TEXT_RENDER_ID", "i32->", current.id)
    local ok, why = pcall(paintPage)
    call("HUD::SET_TEXT_RENDER_ID", "i32->", default)
    Draw.end_frame()
    if not ok or Draw.count() == 0 then
        if not ok then vise.log("Apps: handset draw failed: " .. tostring(why)) end
        return false
    end
    if not current.bound then
        if not bind(entity, current.id) then return false end
        current.bound = true
        vise.log("Apps: handset page bound")
    end
    current.selected = hub.selected
    return true
end

local function close()
    hub.visible = false
    releaseSurface()
    if tile then phone.overlay_set(tile, false) end
end

local function createIcon()
    local size = 96
    local pixels = buffer.create(size * size * 4)
    local function rect(x, y, w, h, radius, rgba)
        for py = y, y + h - 1 do
            for px = x, x + w - 1 do
                local dx = math.max(x + radius - px, px - (x + w - radius - 1), 0)
                local dy = math.max(y + radius - py, py - (y + h - radius - 1), 0)
                if dx * dx + dy * dy <= radius * radius then
                    buffer.writeu32(pixels, (py * size + px) * 4, rgba)
                end
            end
        end
    end
    rect(5, 5, 86, 86, 20, 0xFF3D414A)
    rect(14, 14, 68, 68, 15, 0xFF565D6A)
    rect(24, 24, 20, 20, 5, 0xFFF9A76F)
    rect(52, 24, 20, 20, 5, 0xFF7BD8FE)
    rect(24, 52, 20, 20, 5, 0xFFC9A1CF)
    rect(52, 52, 20, 20, 5, 0xFF91D3A4)
    return vise.gameui.picture_rgba("vodka_apps_folder_icon", size, size, pixels)
end

local function openHub()
    local apps = phone.home_apps()
    if type(apps) ~= "table" or not phone.overlay_set(tile, true, "Apps") then
        return
    end
    local rows = {}
    for _, app in ipairs(apps) do
        -- The companion core marks hidden, launchable apps with the slot sentinel.
        if app.custom and app.slot == 64 and app.id ~= tile then
            local label = app.display_name or string.format("App %08X", app.id)
            local target = app.id
            table.insert(rows, {
                kind = app.locked and "info" or "action",
                label = label,
                detail = app.locked and "Locked" or nil,
                on_select = function()
                    close()
                    pending = { id = target, label = label, delay = 0.15 }
                end,
            })
        end
    end
    table.sort(rows, function(a, b) return a.label < b.label end)
    if #rows == 0 then
        rows[1] = { kind = "info", label = "No mod apps available" }
    end
    activeRows = rows
    for _, row in ipairs(rows) do
        local path = iconFiles[row.label]
        if path and loadedIcons[row.label] == nil then
            loadedIcons[row.label] = Draw.picture(path, "apps_hub_" .. path) or false
        end
    end
    displayWait = 0
    hub:set_rows(rows)
    hub.visible = true
    waitForRelease = true
    vise.log(string.format("Apps: opened hub with %d rows", #rows))
end

vise.on_tick(function(dt)
    if not tile then
        elapsed = elapsed + dt
        if elapsed < 1 then return end
        elapsed = 0
        if not icon then
            local result = createIcon()
            if type(result) == "string" or type(result) == "number" then icon = result end
        end
        if icon then
            local id = phone.app_add(key, "Apps", icon)
            if type(id) == "number" then
                tile = id
                vise.log("Apps: folder tile registered")
            end
        end
        return
    end

    if not hub.visible and not releaseSurface() then return end
    local state = phone.screen_state()
    local selected = phone.app_poll(tile) == tile
    if pending then
        if type(state) ~= "table" or not state.home_active then
            pending = nil
            return
        end
        if vise.input.pad_is_down("A") or vise.input.is_down("ENTER") or state.home_fill_active then
            return
        end
        pending.delay = pending.delay - dt
        if pending.delay <= 0 then
            local nextApp = pending
            pending = nil
            handoff = 0.5
            local ok, reason = phone.open_app(nextApp.id)
            vise.log("Apps: handoff to " .. nextApp.label .. (ok and " queued" or (": " .. tostring(reason))))
        end
        return
    end
    handoff = math.max(0, handoff - dt)
    if selected and not hub.visible and handoff == 0 and type(state) == "table"
        and state.home_active and not state.native_overlay_busy and state.overlay_token == 0 then
        openHub()
        return
    end
    if not hub.visible then return end
    if type(state) ~= "table" or not state.home_active or state.overlay_token ~= tile then
        close()
        return
    end
    if not present(dt) then
        displayWait += dt
        if displayWait > 2 then
            vise.log("Apps: phone display unavailable")
            close()
        end
        return
    end
    displayWait = 0
    if waitForRelease then
        if not vise.input.pad_is_down("A") and not vise.input.is_down("ENTER") then
            waitForRelease = false
        end
        return
    end
    if hub:handle_input() == "back" then close() end
end)

