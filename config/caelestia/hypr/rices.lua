-- Rices: one file per rice in ~/.config/caelestia/rices/<name>.json (config/caelestia/rices, see its
-- README): a Caelestia scheme, a wallpaper, the cursor and fonts, and the windowfx / cursorfx /
-- cursortrail looks and window animations that go with it. A new file there is a new rice.
-- SUPER + SHIFT + R cycles them (by their "order"); `rice <name>` (user-config.fish) or the
-- "Rices" app (tools/rice-picker, which also edits them) picks one.
-- Here: the Hyprland side (plugins, animations, transition). `rice-picker --apply <name>` does the
-- rest (scheme, wallpaper, cursor, fonts).
-- The choice is kept in ~/.local/state/caelestia/rice, so a config reload or a new session keeps it
-- (Caelestia remembers the scheme by itself, only the Hyprland side is reapplied then).
local HOME = os.getenv("HOME") or ""
local RICE_STATE = HOME .. "/.local/state/caelestia/rice"
local RICES_DIR = HOME .. "/.config/caelestia/rices/"
local DEFAULT_RICE = "vampire"

-- Hyprland's Lua has no JSON library: a small decoder, enough for the rice files
local function json_decode(text)
    local pos = 1
    local value
    local function skip()
        pos = text:find("[^ \t\r\n]", pos) or #text + 1
    end
    local function fail(what)
        error("rice json: " .. what .. " at " .. pos)
    end
    local function str()
        local out = {}
        pos = pos + 1
        while true do
            local c = text:sub(pos, pos)
            if c == "" then
                fail("unfinished string")
            elseif c == '"' then
                pos = pos + 1
                return table.concat(out)
            elseif c == "\\" then
                local e = text:sub(pos + 1, pos + 1)
                local map = { b = "\b", f = "\f", n = "\n", r = "\r", t = "\t" }
                if e == "u" then
                    out[#out + 1] = utf8.char(tonumber(text:sub(pos + 2, pos + 5), 16))
                    pos = pos + 6
                else
                    out[#out + 1] = map[e] or e
                    pos = pos + 2
                end
            else
                out[#out + 1] = c
                pos = pos + 1
            end
        end
    end
    function value()
        skip()
        local c = text:sub(pos, pos)
        if c == "{" then
            local obj = {}
            pos = pos + 1
            skip()
            if text:sub(pos, pos) == "}" then
                pos = pos + 1
                return obj
            end
            while true do
                skip()
                if text:sub(pos, pos) ~= '"' then
                    fail("expected a key")
                end
                local k = str()
                skip()
                if text:sub(pos, pos) ~= ":" then
                    fail("expected ':'")
                end
                pos = pos + 1
                obj[k] = value()
                skip()
                c = text:sub(pos, pos)
                pos = pos + 1
                if c == "}" then
                    return obj
                elseif c ~= "," then
                    fail("expected ',' or '}'")
                end
            end
        elseif c == "[" then
            local arr = {}
            pos = pos + 1
            skip()
            if text:sub(pos, pos) == "]" then
                pos = pos + 1
                return arr
            end
            while true do
                arr[#arr + 1] = value()
                skip()
                c = text:sub(pos, pos)
                pos = pos + 1
                if c == "]" then
                    return arr
                elseif c ~= "," then
                    fail("expected ',' or ']'")
                end
            end
        elseif c == '"' then
            return str()
        elseif text:sub(pos, pos + 3) == "true" then
            pos = pos + 4
            return true
        elseif text:sub(pos, pos + 4) == "false" then
            pos = pos + 5
            return false
        elseif text:sub(pos, pos + 3) == "null" then
            pos = pos + 4
            return nil
        end
        local num = text:match("^-?%d+%.?%d*[eE]?[-+]?%d*", pos)
        if not num or num == "" then
            fail("unexpected '" .. c .. "'")
        end
        pos = pos + #num
        return tonumber(num)
    end

    return value()
end

-- Every rice file, by name; a broken file is skipped (and named in the error log)
local function load_rices()
    local rices = {}
    local list = io.popen('ls -1 "' .. RICES_DIR .. '" 2>/dev/null')
    for file in (list and list:lines() or function() end) do
        local name = file:match("^(.+)%.json$")
        local f = name and io.open(RICES_DIR .. file, "r")
        if f then
            local ok, rice = pcall(json_decode, f:read("a"))
            f:close()
            if ok and type(rice) == "table" then
                rices[name] = rice
            else
                print("rice " .. name .. ": " .. tostring(rice))
            end
        end
    end
    if list then
        list:close()
    end
    return rices
end

local function rice_order(rices)
    local names = {}
    for name in pairs(rices) do
        names[#names + 1] = name
    end
    table.sort(names, function(a, b)
        local oa, ob = rices[a].order or math.huge, rices[b].order or math.huge
        if oa ~= ob then
            return oa < ob
        end
        return a < b
    end)
    return names
end

local function read_rice(rices)
    local file = io.open(RICE_STATE, "r")
    local name = file and file:read("l")
    if file then
        file:close()
    end
    if rices[name] then
        return name
    end
    return rices[DEFAULT_RICE] and DEFAULT_RICE or rice_order(rices)[1]
end

-- "#8A0012" -> 0xFF8A0012; nil -> 0 (the plugin then takes the scheme colour)
local function argb(hex)
    local rgb = type(hex) == "string" and hex:match("^#?(%x%x%x%x%x%x)$")
    return rgb and tonumber("FF" .. rgb, 16) or 0
end

-- pcall: the plugins' keys do not exist on the first config pass
local function apply_rice_hypr(rice)
    pcall(hl.config, { plugin = { windowfx = { style = rice.windowfx or "off" } } })
    pcall(hl.config, { plugin = { cursorfx = { style = rice.cursorfx or "off" } } })
    pcall(hl.config, { plugin = { cursortrail = { color = argb(rice.trail) } } })
    for leaf, anim in pairs(rice.animations or {}) do
        pcall(hl.animation, {
            leaf = leaf,
            enabled = anim.enabled ~= false,
            speed = anim.speed,
            bezier = anim.bezier,
            style = anim.style
        })
    end
end

-- The login screen follows the rice (themes/sddm/rice): it can't read the home folder, so leave an
-- empty file named after the rice in /var/lib/login-rice (made by nixos/modules/desktop/default.nix)
local LOGIN_RICE = "/var/lib/login-rice/"
local function sync_login_rice(name)
    local list = io.popen('ls -1 "' .. LOGIN_RICE .. '" 2>/dev/null')
    for file in (list and list:lines() or function() end) do
        if file ~= name then
            os.remove(LOGIN_RICE .. file)
        end
    end
    if list then
        list:close()
    end
    local file = io.open(LOGIN_RICE .. name, "w")
    if file then
        file:close()
    end
end

-- Global, so `hyprctl eval 'set_rice("petals")'` can call it ("next" cycles). The files are read
-- again on every switch, so edits (or new rices) apply without a config reload
function set_rice(name)
    local rices = load_rices()
    if name == "next" then
        local order = rice_order(rices)
        local current = read_rice(rices)
        for i, n in ipairs(order) do
            if n == current then
                name = order[i % #order + 1]
            end
        end
    end
    local rice = rices[name]
    if not rice then
        error("unknown rice " .. tostring(name) .. " (" .. table.concat(rice_order(rices), " | ") .. " | next)")
    end
    local file = io.open(RICE_STATE, "w")
    if file then
        file:write(name, "\n")
        file:close()
    end
    -- The rice's transition effect over the screen while the colours and the wallpaper change
    -- behind it; first, so it is already playing when the scheme switches
    if rice.transition then
        hl.dispatch(hl.dsp.exec_cmd(rice.transition))
    end
    apply_rice_hypr(rice)
    sync_login_rice(name)
    hl.dispatch(hl.dsp.exec_cmd("rice-picker --apply '" .. name:gsub("'", "") .. "'"))
end

do
    local rices = load_rices()
    local current = read_rice(rices)
    if current then
        apply_rice_hypr(rices[current])
        sync_login_rice(current)
    end
end
hl.bind("SUPER + SHIFT + R", function()
    set_rice("next")
end, { description = "Next rice" })
