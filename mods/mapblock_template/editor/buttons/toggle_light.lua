
core.register_node("mapblock_template:button_toggle_light", {
    tiles = {mapblock_template.editor.button_base_texture .. "^mapblock_template_toggle_light.png"},
    groups = { not_in_creative_inventory = 1 },
    light_source = 10,
    on_construct = function(pos)
        local meta = core.get_meta(pos)
        meta:set_string("infotext", "Toggle light")
    end,
    on_punch = function(_, _, player)
        local ratio = player:get_day_night_ratio()
        -- no override (nil) or dark: full brightness, otherwise: dark
        if not ratio or ratio > 0 then
            ratio = 0
        else
            ratio = 1
        end
        player:override_day_night_ratio(ratio)
    end
})