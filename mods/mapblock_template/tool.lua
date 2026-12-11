--[[
Part palette tool

Places and removes single template parts in-world (design borrowed from the pick_and_place palette tool):
* right-click: select the template, the part and the rotation
* left-click: place the selected part on the pointed mapblock (parts with a height > 1 are centered vertically)
* aux1 (E) + left-click: clear the pointed mapblock(s) to air
--]]

local toolname = "mapblock_template:part_tool"
local formname = toolname

local part_tool = {}
mapblock_template.part_tool = part_tool

-- distance to the pointed mapblock in mapblocks
local pointed_distance = 2

local rotations = { 0, 90, 180, 270 }
local rotation_index = { [0] = 1, [90] = 2, [180] = 3, [270] = 4 }

-- returns the sorted names of all templates with at least one annotated part
function part_tool.get_part_templates()
    local names = {}
    for name, template in pairs(mapblock_template.get_templates()) do
        if next(template.manifest.parts or {}) then
            table.insert(names, name)
        end
    end
    table.sort(names)
    return names
end

-- returns the sorted names of the annotated parts in the given template
function part_tool.get_template_parts(template)
    local names = {}
    for name in pairs(template.manifest.parts or {}) do
        table.insert(names, name)
    end
    table.sort(names)
    return names
end

-- returns the lowest mapblock position and the height of the given part around the pointed mapblock
function part_tool.get_target(pointed_mapblock_pos, partname)
    local height = mapblock_template.get_part_height(partname)
    local offset = math.floor((height - 1) / 2)
    return vector.subtract(pointed_mapblock_pos, {x=0, y=offset, z=0}), height
end

-- returns template, template-name, partname and rotation of the tool or nil if nothing valid is selected
local function get_selection(meta)
    local template_name = meta:get_string("template")
    local template = mapblock_template.get_template(template_name)
    local partname = meta:get_string("part")
    if not template or not template:has_part(partname) then
        return
    end
    local rotation = meta:get_int("rotation")
    if not rotation_index[rotation] then
        rotation = 0
    end
    return template, template_name, partname, rotation
end

-- selects the given template and its first part
local function select_template(meta, template_name)
    local template = mapblock_template.get_template(template_name)
    if not template then
        return
    end
    meta:set_string("template", template_name)
    meta:set_string("part", part_tool.get_template_parts(template)[1] or "")
end

local function update_description(meta)
    local _, template_name, partname, rotation = get_selection(meta)
    local desc = "Template part palette"
    if template_name then
        desc = string.format("%s: '%s' / '%s' (%d°)", desc, template_name, partname, rotation)
    end
    meta:set_string("description", desc)
end

-- returns the lowest and highest mapblock of the pointed target and the selection
local function get_pointed_target(player, meta)
    local template, template_name, partname, rotation = get_selection(meta)
    if not template then
        return
    end
    local pointed = mapblock_lib.get_pointed_position(player, pointed_distance)
    local bottom, height = part_tool.get_target(pointed, partname)
    local top = vector.add(bottom, {x=0, y=height-1, z=0})
    return bottom, top, template, template_name, partname, rotation
end

local function get_info_formspec(template, template_name, partname)
    if not template then
        return "label[10.5,0.5;" .. core.colorize("#FF0000", "No part selected") .. "]"
    end

    local part = mapblock_template.get_parts()[partname]
    local group = part and part.group or "(unregistered part)"
    local description = part and part.description or ""
    local entries = {
        { "Template:", template_name },
        { "Type:", template:get_type() or "untyped" },
        { "Part:", partname },
        { "Group:", group },
        { "Description:", description },
        { "Height:", mapblock_template.get_part_height(partname) .. " mapblock(s)" },
        { "Offset:", core.pos_to_string(template:get_part_pos(partname)) .. " (mapblocks in template)" }
    }

    local fs = ""
    for i, entry in ipairs(entries) do
        local y = i * 0.5
        fs = fs ..
            "label[10.5," .. y .. ";" .. core.formspec_escape(entry[1]) .. "]" ..
            "label[12.5," .. y .. ";" .. core.colorize("#00FF00", core.formspec_escape(entry[2])) .. "]"
    end
    return fs
end

local function get_formspec(meta)
    local template_names = part_tool.get_part_templates()
    local template_name = meta:get_string("template")
    local template_selected = 1
    local template_items = {}
    for i, name in ipairs(template_names) do
        table.insert(template_items, core.formspec_escape(name))
        if name == template_name then
            template_selected = i
        end
    end

    local partname = meta:get_string("part")
    local template = mapblock_template.get_template(template_name)
    local part_selected = 0
    local part_items = {}
    if template then
        local parts = mapblock_template.get_parts()
        for i, name in ipairs(part_tool.get_template_parts(template)) do
            local part = parts[name]
            local label = name .. (part and ("  [" .. part.group .. "]") or "  [unregistered]")
            table.insert(part_items, core.formspec_escape(label))
            if name == partname then
                part_selected = i
            end
        end
    end

    local selected_template, selected_template_name, selected_partname, rotation = get_selection(meta)

    return "formspec_version[4]" ..
        "size[20,10]" ..
        "dropdown[0.1,0.1;9.8,0.9;template;" .. table.concat(template_items, ",") .. ";" ..
            template_selected .. ";true]" ..
        "textlist[0.1,1.1;9.8,8.7;part;" .. table.concat(part_items, ",") .. ";" .. part_selected .. "]" ..
        get_info_formspec(selected_template, selected_template_name, selected_partname) ..
        "image_button_exit[10.1,9;0.8,0.8;mapblock_template_rotate_ccw.png;rotate_ccw;]" ..
        "dropdown[11.1,9;1.1,0.8;rotation;0°,90°,180°,270°;" .. rotation_index[rotation or 0] .. ";true]" ..
        "image_button_exit[12.4,9;0.8,0.8;mapblock_template_rotate_cw.png;rotate_cw;]" ..
        "button_exit[16.7,9;3.1,0.8;exit;Exit]"
end

core.register_tool(toolname, {
    description = "Template part palette",
    inventory_image = "mapblock_template_part_tool.png^[colorize:#ff00ff:120",
    stack_max = 1,
    range = 0,
    groups = { not_in_creative_inventory = 1 },
    on_use = function(itemstack, player)
        if not mapblock_template.check_priv(player) then
            return
        end
        local playername = player:get_player_name()
        local meta = itemstack:get_meta()
        local bottom, top, template, _, partname, rotation = get_pointed_target(player, meta)
        if not bottom then
            core.chat_send_player(playername, "No part selected, right-click to select one")
            return
        end

        if player:get_player_control().aux1 then
            -- removal
            for y = bottom.y, top.y do
                mapblock_template.remove_mapblock({x=bottom.x, y=y, z=bottom.z})
            end
        else
            -- placement
            template:place_part(partname, bottom, { rotation = rotation }):catch(function(err)
                core.chat_send_player(playername, "Placement error: " .. tostring(err))
            end)
        end
    end,
    on_secondary_use = function(itemstack, player)
        if not mapblock_template.check_priv(player) then
            return
        end
        local meta = itemstack:get_meta()
        if not get_selection(meta) then
            -- nothing (valid) selected yet: preselect the first template
            local template_name = part_tool.get_part_templates()[1]
            if template_name then
                select_template(meta, template_name)
                update_description(meta)
            end
        end
        core.show_formspec(player:get_player_name(), formname, get_formspec(meta))
        return itemstack
    end,
    on_step = function(itemstack, player)
        local playername = player:get_player_name()
        local meta = itemstack:get_meta()
        local bottom, top, _, template_name, partname, rotation = get_pointed_target(player, meta)
        if not bottom then
            mapblock_template.clear_preview(playername)
            return
        end

        local pos1 = mapblock_lib.get_mapblock_bounds_from_mapblock(bottom)
        local _, pos2 = mapblock_lib.get_mapblock_bounds_from_mapblock(top)

        if player:get_player_control().aux1 then
            -- removal preview
            mapblock_template.show_preview(playername, "mapblock_template_minus.png", "#ff0000", pos1, pos2)
        else
            -- placement preview
            local text = string.format("'%s' / '%s', %d°", template_name, partname, rotation)
            mapblock_template.show_preview(playername, "mapblock_template_plus.png", "#0000ff", pos1, pos2, text)
        end
    end,
    on_deselect = function(_, player)
        mapblock_template.clear_preview(player:get_player_name())
    end
})

core.register_on_player_receive_fields(function(player, fname, fields)
    if fname ~= formname then
        return false
    end

    local itemstack = player:get_wielded_item()
    if itemstack:get_name() ~= toolname or not mapblock_template.check_priv(player) then
        return true
    end

    local meta = itemstack:get_meta()
    -- show the formspec again after handling the fields
    local refresh_fs = false

    -- template dropdown (sent with every event, only handle actual changes)
    local template_names = part_tool.get_part_templates()
    local template_name = template_names[tonumber(fields.template)]
    if template_name and template_name ~= meta:get_string("template") then
        select_template(meta, template_name)
        refresh_fs = true
    end

    -- part list
    local event = fields.part and core.explode_textlist_event(fields.part)
    if event and (event.type == "CHG" or event.type == "DCL") then
        local template = mapblock_template.get_template(meta:get_string("template"))
        local partname = template and part_tool.get_template_parts(template)[event.index]
        if partname then
            meta:set_string("part", partname)
            refresh_fs = true
        end
    end

    -- rotation
    local rotation = meta:get_int("rotation")
    local selected_rotation = rotations[tonumber(fields.rotation)]
    if fields.rotate_ccw then
        rotation = (rotation + 270) % 360
    elseif fields.rotate_cw then
        rotation = (rotation + 90) % 360
    elseif selected_rotation and selected_rotation ~= rotation then
        rotation = selected_rotation
        refresh_fs = true
    end
    meta:set_int("rotation", rotation)

    if fields.quit or fields.exit then
        refresh_fs = false
    end

    update_description(meta)
    player:set_wielded_item(itemstack)

    if refresh_fs then
        core.show_formspec(player:get_player_name(), formname, get_formspec(meta))
    end
    return true
end)

core.register_chatcommand("template_tool", {
    description = "Gives you the template part palette tool to place and remove parts",
    privs = { [mapblock_template.priv] = true },
    func = function(name)
        local player = core.get_player_by_name(name)
        if not player then
            return false, "Player not found"
        end
        local leftover = player:get_inventory():add_item("main", ItemStack(toolname))
        if not leftover:is_empty() then
            return false, "No free inventory slot"
        end
        return true, "Template part palette added, right-click to select a part"
    end
})
