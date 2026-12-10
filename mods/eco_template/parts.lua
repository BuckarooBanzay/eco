--[[
Part markers

A template is a set of mapblocks, each mapblock can be annotated with a part type by placing
the marker node (eco_template:part) anywhere inside it in the editor and selecting the part type
with a right-click (stored in the node metadata as "part").
On save the markers are indexed into `manifest.parts` (part-name -> mapblock offset).
The markers stay in the saved mapblocks and are replaced with air on placement.
--]]

local nodename = "eco_template:part"
eco_template.part_nodename = nodename

-- name -> { name = @string, description = @string|nil }
local parts = {}

function eco_template.register_part(name, def)
    assert(type(name) == "string" and string.match(name, "^[%w_]+$"), "invalid part name: '" .. tostring(name) .. "'")
    assert(not parts[name], "part already registered: '" .. name .. "'")
    def = def or {}
    parts[name] = {
        name = name,
        description = def.description
    }
end

function eco_template.get_parts()
    return parts
end

local function get_sorted_part_names()
    local names = {}
    for name in pairs(parts) do
        table.insert(names, name)
    end
    table.sort(names)
    return names
end

local function get_infotext(partname)
    if partname == "" then
        return "Part: (unset), right-click to configure"
    end
    local part = parts[partname]
    local description = part and part.description and (" (" .. part.description .. ")") or ""
    return "Part: " .. partname .. description
end

local function get_formspec(partname)
    local names = get_sorted_part_names()
    local selected = 1
    local items = {}
    for i, name in ipairs(names) do
        table.insert(items, core.formspec_escape(name))
        if name == partname then
            selected = i
        end
    end

    local description = ""
    local part = parts[names[selected]]
    if part and part.description then
        description = part.description
    end

    return "formspec_version[4]" ..
        "size[8,4.5]" ..
        "label[0.5,0.6;Part type of this mapblock:]" ..
        "dropdown[0.5,1;7,0.8;part;" .. table.concat(items, ",") .. ";" .. selected .. ";false]" ..
        "label[0.5,2.3;" .. core.formspec_escape(description) .. "]" ..
        "button_exit[3.8,3.3;2,0.8;save;Save]" ..
        "button_exit[5.9,3.3;1.6,0.8;cancel;Cancel]"
end

-- playername -> pos of the marker being configured
local open_formspecs = {}

core.register_node(":" .. nodename, {
    description = "Template part marker (right-click to configure)",
    tiles = {"eco_steel_block.png^[colorize:#ff00ff:180"},
    groups = { eco_template_part = 1, cracky = 3 },
    on_construct = function(pos)
        core.get_meta(pos):set_string("infotext", get_infotext(""))
    end,
    on_rightclick = function(pos, _, player)
        local playername = player and player:get_player_name()
        if not playername or playername == "" then
            return
        end
        open_formspecs[playername] = pos
        local partname = core.get_meta(pos):get_string("part")
        core.show_formspec(playername, nodename, get_formspec(partname))
    end
})

core.register_on_player_receive_fields(function(player, formname, fields)
    if formname ~= nodename then
        return
    end

    local playername = player:get_player_name()
    local pos = open_formspecs[playername]
    if fields.quit then
        open_formspecs[playername] = nil
    end

    if not pos or not fields.save then
        return true
    end

    if core.get_node(pos).name ~= nodename then
        core.chat_send_player(playername, "Part marker was removed")
        return true
    end

    local partname = fields.part
    if not partname or not parts[partname] then
        core.chat_send_player(playername, "Unknown part: '" .. tostring(partname) .. "'")
        return true
    end

    local meta = core.get_meta(pos)
    meta:set_string("part", partname)
    meta:set_string("infotext", get_infotext(partname))
    return true
end)

core.register_on_leaveplayer(function(player)
    open_formspecs[player:get_player_name()] = nil
end)
