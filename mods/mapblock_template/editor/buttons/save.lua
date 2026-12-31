
core.register_node("mapblock_template:button_save", {
    tiles = {mapblock_template.editor.button_base_texture .. "^mapblock_template_save.png"},
    groups = { not_in_creative_inventory = 1 },
    light_source = 10,
    on_construct = function(pos)
        local meta = core.get_meta(pos)
        meta:set_string("infotext", "Save")
    end,
    on_punch = function(pos, _, player)
        if not mapblock_template.check_priv(player) then
            return
        end
        local meta = core.get_meta(pos)

        local editor_origin_pos = core.string_to_pos(meta:get_string("editor_origin_pos"))
        mapblock_template.editor.save(editor_origin_pos, player)
    end
})
