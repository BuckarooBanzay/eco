--[[
Part markers

A template is a set of mapblocks, each mapblock can be annotated with a part type by placing
the marker node (mapblock_template:part) anywhere inside it in the editor and selecting the part type
with a right-click (stored in the node metadata as "part").
On save the markers are indexed into `manifest.parts` (part-name -> mapblock offset).
The markers stay in the saved mapblocks and are replaced with air on placement, or with the node
in the marker's "replacement" inventory slot (saved with the node metadata in the zip file).

Parts are organized in groups (for example "mapgen" or "9slice"), the group is only used for
presentation: part names are globally unique and stored without their group.
Parts registered without a group end up in the "other" group.

A part can span multiple mapblocks vertically (`height`, default 1): the marker is placed in the
lowest mapblock, the mapblocks above it belong to the part too and must not contain other markers.
--]]

local nodename = "mapblock_template:part"
mapblock_template.part_nodename = nodename

local default_group = "other"

-- name -> { name = @string, description = @string|nil }
local part_groups = {}

-- name -> { name = @string, group = @string, description = @string|nil, height = @number }
local parts = {}

local function check_name(kind, name)
    assert(type(name) == "string" and string.match(name, "^[%w_]+$"),
        "invalid " .. kind .. " name: '" .. tostring(name) .. "'")
end

function mapblock_template.register_part_group(name, def)
    check_name("part group", name)
    assert(not part_groups[name], "part group already registered: '" .. name .. "'")
    def = def or {}
    part_groups[name] = {
        name = name,
        description = def.description
    }
end

function mapblock_template.get_part_groups()
    return part_groups
end

mapblock_template.register_part_group(default_group, { description = "ungrouped parts" })

function mapblock_template.register_part(name, def)
    check_name("part", name)
    assert(not parts[name], "part already registered: '" .. name .. "'")
    def = def or {}
    local group = def.group or default_group
    assert(part_groups[group], "unknown part group '" .. tostring(group) .. "' for part '" .. name .. "'")
    local height = def.height or 1
    assert(type(height) == "number" and height >= 1 and height == math.floor(height),
        "invalid height for part '" .. name .. "': " .. tostring(def.height))
    parts[name] = {
        name = name,
        group = group,
        description = def.description,
        height = height
    }
end

function mapblock_template.get_parts()
    return parts
end

-- returns the height of the given part in mapblocks (1 for unknown parts)
function mapblock_template.get_part_height(name)
    local part = parts[name]
    return part and part.height or 1
end

-- returns the sorted names of all groups with at least one part
local function get_sorted_group_names()
    local seen = {}
    local names = {}
    for _, part in pairs(parts) do
        if not seen[part.group] then
            seen[part.group] = true
            table.insert(names, part.group)
        end
    end
    table.sort(names)
    return names
end

-- returns the sorted part names of the given group
local function get_sorted_part_names(group)
    local names = {}
    for name, part in pairs(parts) do
        if part.group == group then
            table.insert(names, name)
        end
    end
    table.sort(names)
    return names
end

local replacement_list = "replacement"

-- returns the node to place instead of air for the given marker metadata or nil
function mapblock_template.get_part_replacement(meta)
    local stack = meta:get_inventory():get_stack(replacement_list, 1)
    local name = stack:get_name()
    if name ~= "" and core.registered_nodes[name] then
        return name
    end
end

local function update_infotext(meta)
    local partname = meta:get_string("part")
    local part = parts[partname]
    local infotext
    if not part then
        infotext = "Part: (unset), right-click to configure"
    else
        local description = part.description and (" (" .. part.description .. ")") or ""
        infotext = "Part: " .. part.group .. "/" .. partname .. description
        if part.height > 1 then
            infotext = infotext .. "\nHeight: " .. part.height .. " mapblocks (this one and the ones above)"
        end
    end
    local replacement = mapblock_template.get_part_replacement(meta)
    if replacement then
        infotext = infotext .. "\nPlaced as: " .. replacement
    end
    meta:set_string("infotext", infotext)
end

-- creates the replacement slot (missing on markers placed before it existed)
local function ensure_inventory(meta)
    local inv = meta:get_inventory()
    if inv:get_size(replacement_list) == 0 then
        inv:set_size(replacement_list, 1)
    end
end

-- returns the dropdown items and the selected index (1 if not found)
local function get_dropdown(names, selected_name)
    local selected = 1
    local items = {}
    for i, name in ipairs(names) do
        table.insert(items, core.formspec_escape(name))
        if name == selected_name then
            selected = i
        end
    end
    return table.concat(items, ","), selected
end

local function get_formspec(pos, group, partname)
    local group_items, group_selected = get_dropdown(get_sorted_group_names(), group)
    local part_names = get_sorted_part_names(group)
    local part_items, part_selected = get_dropdown(part_names, partname)

    local group_def = part_groups[group]
    local group_description = group_def and group_def.description or ""
    local part = parts[part_names[part_selected]]
    local part_description = part and part.description or ""

    local nodemeta = "nodemeta:" .. pos.x .. "," .. pos.y .. "," .. pos.z

    return "formspec_version[4]" ..
        "size[10.75,12]" ..
        "label[0.5,0.6;Part group:]" ..
        "dropdown[0.5,1;4.5,0.8;group;" .. group_items .. ";" .. group_selected .. ";false]" ..
        "label[5.2,1.4;" .. core.formspec_escape(group_description) .. "]" ..
        "label[0.5,2.4;Part type of this mapblock:]" ..
        "dropdown[0.5,2.8;9.75,0.8;part;" .. part_items .. ";" .. part_selected .. ";false]" ..
        "label[0.5,4.1;" .. core.formspec_escape(part_description) .. "]" ..
        "label[0.5,4.9;Node placed instead of air (optional):]" ..
        "list[" .. nodemeta .. ";" .. replacement_list .. ";0.5,5.3;1,1;]" ..
        "button_exit[6.5,5.4;2,0.8;save;Save]" ..
        "button_exit[8.65,5.4;1.6,0.8;cancel;Cancel]" ..
        "list[current_player;main;0.5,6.8;8,4;]" ..
        "listring[]"
end

-- playername -> { pos = marker position, group = shown group }
local open_formspecs = {}

local function show_formspec(playername, pos, group, partname)
    open_formspecs[playername] = { pos = pos, group = group }
    core.show_formspec(playername, nodename, get_formspec(pos, group, partname))
end

core.register_node(nodename, {
    description = "Template part marker (right-click to configure)",
    tiles = {"mapblock_template_base.png^[colorize:#ff00ff:180"},
    groups = { mapblock_template_part = 1, cracky = 1 },
    on_construct = function(pos)
        local meta = core.get_meta(pos)
        ensure_inventory(meta)
        update_infotext(meta)
    end,
    allow_metadata_inventory_put = function(_, _, _, stack, player)
        if not core.check_player_privs(player, mapblock_template.priv) then
            return 0
        end
        -- only nodes can be placed, a single one is enough
        return core.registered_nodes[stack:get_name()] and 1 or 0
    end,
    allow_metadata_inventory_take = function(_, _, _, stack, player)
        if not core.check_player_privs(player, mapblock_template.priv) then
            return 0
        end
        return stack:get_count()
    end,
    allow_metadata_inventory_move = function()
        return 0
    end,
    on_metadata_inventory_put = function(pos)
        update_infotext(core.get_meta(pos))
    end,
    on_metadata_inventory_take = function(pos)
        update_infotext(core.get_meta(pos))
    end,
    on_rightclick = function(pos, _, player)
        if not mapblock_template.check_priv(player) then
            return
        end
        local playername = player:get_player_name()
        local meta = core.get_meta(pos)
        ensure_inventory(meta)
        local partname = meta:get_string("part")
        local part = parts[partname]
        local group = part and part.group or get_sorted_group_names()[1]
        show_formspec(playername, pos, group, partname)
    end
})

-- name before the merge into mapblock_template, still used in older templates
core.register_alias("eco_template:part", nodename)

core.register_on_player_receive_fields(function(player, formname, fields)
    if formname ~= nodename then
        return
    end

    local playername = player:get_player_name()
    local state = open_formspecs[playername]
    if fields.quit then
        open_formspecs[playername] = nil
    end

    if not state then
        return true
    end

    if not fields.save then
        -- group selection changed: show the parts of the new group
        if not fields.quit and fields.group and fields.group ~= state.group and part_groups[fields.group] then
            show_formspec(playername, state.pos, fields.group)
        end
        return true
    end

    -- the privilege could have been revoked in the meantime
    if not mapblock_template.check_priv(player) then
        return true
    end

    local pos = state.pos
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
    update_infotext(meta)
    return true
end)

core.register_on_leaveplayer(function(player)
    open_formspecs[player:get_player_name()] = nil
end)
