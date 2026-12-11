local MP = core.get_modpath(core.get_current_modname())
local EP = MP .. "/editor"

-- the editor frame template
mapblock_template.register_template_path(MP .. "/templates")

mapblock_template.editor = {
    button_base_texture = "mapblock_template_base.png",

    -- origin-pos-string -> bool
    operation_active = {},

    button_offsets = {
        exit = {x=10, y=20, z=0},
        save = {x=12, y=20, z=0},
        toggle_light = {x=14, y=20, z=0}
    }
}

dofile(EP .. "/ui.lua")
dofile(EP .. "/frame.lua")
dofile(EP .. "/config_node.lua")
dofile(EP .. "/setup.lua")
dofile(EP .. "/save.lua")
dofile(EP .. "/chatcommands.lua")
dofile(EP .. "/buttons/exit.lua")
dofile(EP .. "/buttons/save.lua")
dofile(EP .. "/buttons/toggle_light.lua")
dofile(EP .. "/aliases.lua")

if core.get_modpath("mtt") and mtt.enabled then
    dofile(EP .. "/init.spec.lua")
end
