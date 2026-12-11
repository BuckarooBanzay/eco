local MP = minetest.get_modpath(minetest.get_current_modname())

-- namespace
eco_map = {}

-- position-dependent data storage
dofile(MP .. "/data.lua")

-- template part placement tracking
dofile(MP .. "/placement.lua")

-- data storage inspector tool
dofile(MP .. "/inspector.lua")

if minetest.get_modpath("mtt") and mtt.enabled then
    dofile(MP .. "/data.spec.lua")
    dofile(MP .. "/placement.spec.lua")
end
