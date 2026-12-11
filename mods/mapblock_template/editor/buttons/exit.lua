
-- removes the editor and the template in it
function mapblock_template.editor.exit(mapblock_pos1, template_size, player)
    if mapblock_template.editor.operation_active[core.pos_to_string(mapblock_pos1)] then
        core.chat_send_player(player:get_player_name(),"Operation still in progress, please await completion first")
        return
    end

    local mapblock_pos2 = vector.add(mapblock_pos1, vector.add(template_size, 1))

    for mapblock_pos in mapblock_lib.pos_iterator(mapblock_pos1, mapblock_pos2) do
        mapblock_lib.clear_mapblock(mapblock_pos)
        player:send_mapblock(mapblock_pos)
    end

    -- reset light override
    player:override_day_night_ratio()

    -- TODO: teleport player(s) back to pre-editor positions
end

local function get_confirm_formspec()
    local ui = mapblock_template.editor.ui
    return ui.formspec(8, 3) ..
        ui.label(0.5, 0.6, "Exit the editor? Unsaved changes are lost.") ..
        ui.button_exit(0.5, 1.5, 3.4, 0.8, "exit", "Exit") ..
        ui.button_exit(4.1, 1.5, 3.4, 0.8, "cancel", "Cancel")
end

core.register_node("mapblock_template:button_exit", {
    tiles = {mapblock_template.editor.button_base_texture .. "^mapblock_template_exit.png"},
    groups = { not_in_creative_inventory = 1 },
    light_source = 10,
    on_construct = function(pos)
        local meta = core.get_meta(pos)
        meta:set_string("infotext", "Exit")
    end,
    on_punch = function(pos, _, player)
        if not mapblock_template.check_priv(player) then
            return
        end
        local meta = core.get_meta(pos)
        local playername = player:get_player_name()

        local mapblock_pos1 = core.string_to_pos(meta:get_string("origin_mapblock_pos"))
        local template_size = core.string_to_pos(meta:get_string("template_size"))

        if mapblock_template.editor.operation_active[core.pos_to_string(mapblock_pos1)] then
            core.chat_send_player(playername,"Operation still in progress, please await completion first")
            return
        end

        Promise.formspec(playername, get_confirm_formspec()):next(function(fields)
            if not fields.exit then
                return
            end
            -- player could have left in the meantime
            player = core.get_player_by_name(playername)
            -- the privilege could have been revoked in the meantime
            if player and mapblock_template.check_priv(player) then
                -- re-checks for running operations (a save could have been started in the meantime)
                mapblock_template.editor.exit(mapblock_pos1, template_size, player)
            end
        end)
    end
})
