local MP = core.get_modpath(core.get_current_modname())

dofile(MP .. "/parts.lua")
dofile(MP .. "/on_generated.lua")

-- register mapgen templates
mapblock_template.register_template_path(MP .. "/templates")

if core.get_modpath("mtt") and mtt.enabled then
    dofile(MP .. "/init.spec.lua")
end