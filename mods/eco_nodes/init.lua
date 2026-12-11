local MP = minetest.get_modpath(minetest.get_current_modname())

-- namespace
eco_nodes = {}
dofile(MP .. "/api.lua")

-- edit mode
dofile(MP .. "/edit.lua")

-- sounds
dofile(MP .. "/sounds.lua")

-- nodes, items, etc
dofile(MP .. "/nodes.lua")
dofile(MP .. "/glass.lua")
dofile(MP .. "/natural_nodes.lua")
dofile(MP .. "/bakedclay.lua")
dofile(MP .. "/trees.lua")
dofile(MP .. "/stones.lua")
dofile(MP .. "/liquids.lua")
dofile(MP .. "/plants.lua")

-- templates
dofile(MP .. "/templates.lua")

if minetest.get_modpath("mtt") and mtt.enabled then
    dofile(MP .. "/init.spec.lua")
end
