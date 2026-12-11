
mtt.register("eco_mapgen template registration", function(callback)
    local template = mapblock_template.get_template("eco_mapgen_terrain_simple")
    assert(template)
    assert(template.manifest)
    assert(template.zip_filename)
    assert(template:has_part("surface"))
    assert(template:validate())
    callback()
end)

mtt.register("eco_mapgen template types", function(callback)
    for _, name in ipairs({"eco_mapgen_terrain_simple", "eco_mapgen_terrain_dry"}) do
        local template = assert(mapblock_template.get_template(name))
        assert(template:get_type() == "mapgen_v1", name)
        local params = template:get_params()
        local parsed, err = mapblock_template.parse_template_params("mapgen_v1", params)
        assert(parsed, name .. ": " .. tostring(err))
        for _, key in ipairs({"temperature", "humidity", "min_y", "max_y"}) do
            assert(type(params[key]) == "number", name .. ": " .. key)
        end
    end
    callback()
end)

mtt.emerge_area({x=0,y=0,z=0}, {x=100,y=0,z=0})