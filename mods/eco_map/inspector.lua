--[[
Data storage inspector tool

Shows the data storage entry of the pointed mapblock as a preview:
* green: the area of the tracked part or whole template with "<type> / <part or template>, <rotation>°"
* grey: no entry
* left-click: print the raw entry to the chat
--]]

local toolname = "eco_map:inspector"

-- distance to the pointed mapblock in mapblocks
local pointed_distance = 2

-- returns the lowest and highest mapblock of the entry at the given mapblock, a description and the raw data
function eco_map.get_inspector_info(mapblock_pos)
    local data, origin = mapblock_lib.resolve_data_link(eco_map.data_storage, mapblock_pos)
    if not data then
        return mapblock_pos, mapblock_pos, "no entry"
    end

    local top = vector.add(origin, vector.subtract(eco_map.get_entry_size(data), 1))
    local text = string.format("%s / %s, %d°", data.type or "untyped", tostring(data.part or data.template),
        data.rotation or 0)
    if not vector.equals(origin, mapblock_pos) then
        text = text .. " (origin " .. core.pos_to_string(origin) .. ")"
    end
    return origin, top, text, data
end

local function get_pointed_mapblock(player)
    return mapblock_lib.get_pointed_position(player, pointed_distance)
end

core.register_tool(toolname, {
    description = "Map data inspector",
    inventory_image = "mapblock_template_part_tool.png^[colorize:#00ffff:120",
    stack_max = 1,
    range = 0,
    groups = { not_in_creative_inventory = 1 },
    on_use = function(_, player)
        if not mapblock_template.check_priv(player) then
            return
        end
        local pointed = get_pointed_mapblock(player)
        local origin, _, text, data = eco_map.get_inspector_info(pointed)
        core.chat_send_player(player:get_player_name(), string.format("Mapblock %s: %s\nOrigin: %s, data: %s",
            core.pos_to_string(pointed), text, core.pos_to_string(origin), dump(data)))
    end,
    on_step = function(_, player)
        local origin, top, text, data = eco_map.get_inspector_info(get_pointed_mapblock(player))
        local pos1 = mapblock_lib.get_mapblock_bounds_from_mapblock(origin)
        local _, pos2 = mapblock_lib.get_mapblock_bounds_from_mapblock(top)
        local color = data and "#00ff00" or "#888888"
        mapblock_template.show_preview(player:get_player_name(), "mapblock_template_plus.png", color, pos1, pos2,
            text)
    end,
    on_deselect = function(_, player)
        mapblock_template.clear_preview(player:get_player_name())
    end
})

core.register_chatcommand("map_inspector", {
    description = "Gives you the map data inspector tool",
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
        return true, "Map data inspector added, point at a mapblock to inspect it"
    end
})
