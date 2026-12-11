local MP = core.get_modpath(core.get_current_modname())

mapblock_template = {
    world_template_path = core.get_worldpath() .. "/templates",
    -- template manifest in the zip file
    manifest_filename = "template.json"
}
dofile(MP .. "/privs.lua")
dofile(MP .. "/registry.lua")
dofile(MP .. "/parts.lua")
dofile(MP .. "/hooks.lua")
dofile(MP .. "/types.lua")
dofile(MP .. "/template.lua")
dofile(MP .. "/discover.lua")
dofile(MP .. "/common.lua")
dofile(MP .. "/preview.lua")
dofile(MP .. "/tool.lua")
dofile(MP .. "/editor/init.lua")

if core.get_modpath("mtt") and mtt.enabled then
    dofile(MP .. "/template.spec.lua")
    dofile(MP .. "/common.spec.lua")
    dofile(MP .. "/parts.spec.lua")
    dofile(MP .. "/types.spec.lua")
    dofile(MP .. "/privs.spec.lua")
    dofile(MP .. "/tool.spec.lua")
    dofile(MP .. "/hooks.spec.lua")
end