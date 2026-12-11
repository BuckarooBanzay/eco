local MP = minetest.get_modpath(minetest.get_current_modname())

-- namespace
eco_map = {}

-- position-dependent data storage
dofile(MP .. "/data.lua")

if minetest.get_modpath("mtt") and mtt.enabled then
    dofile(MP .. "/data.spec.lua")
end
