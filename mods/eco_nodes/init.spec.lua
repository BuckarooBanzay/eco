mtt.register("eco_nodes street template", function(callback)
    local template = assert(mapblock_template.get_template("eco_nodes_street_simple"))
    assert(template:validate())
    assert(template:get_type() == "street_v1")
    for _, part in ipairs({"street_straight", "street_corner", "street_all_sides", "street_three_sides",
            "street_slope"}) do
        assert(template:has_part(part), part)
    end
    assert(mapblock_template.get_part_height("street_slope") == 2)
    callback()
end)

mtt.emerge_area({x=0,y=0,z=0}, {x=47,y=31,z=15})

mtt.register("eco_nodes street slope placement", function(callback)
    local template = assert(mapblock_template.get_template("eco_nodes_street_simple"))
    template:place_part("street_slope", {x=0, y=0, z=0}):next(function()
        -- lower end of the ramp in the lower mapblock, upper end in the mapblock above
        assert(core.get_node({x=8, y=1, z=0}).name == "eco:stone_block")
        assert(core.get_node({x=8, y=2, z=0}).name == "eco:slope_stone_block")
        assert(core.get_node({x=8, y=17, z=15}).name == "eco:slope_stone_block")
        assert(core.get_node({x=8, y=18, z=15}).name == "air")
        callback()
    end):catch(function(err)
        error(err)
    end)
end)

mtt.register("eco_nodes house template", function(callback)
    local template = assert(mapblock_template.get_template("eco_nodes_house_simple"))
    assert(template:validate())
    assert(template:get_type() == "plain")
    local plain = assert(mapblock_template.get_template_types().plain)
    assert(plain.part_group == nil)
    callback()
end)

mtt.emerge_area({x=64,y=0,z=0}, {x=95,y=31,z=47})

mtt.register("eco_nodes house placement", function(callback)
    local template = assert(mapblock_template.get_template("eco_nodes_house_simple"))
    template:place({x=4, y=0, z=0}):next(function(result)
        assert(vector.equals(result.size, {x=2, y=2, z=3}))
        local o = {x=64, y=0, z=0}
        local function get(x, y, z)
            return core.get_node(vector.add(o, {x=x, y=y, z=z})).name
        end
        assert(get(0, 0, 0) == "eco:grass")
        assert(get(15, 0, 0) == "eco:cobble")
        assert(get(10, 1, 20) == "eco:stone_block")
        assert(get(4, 2, 20) == "eco:stone_brick")
        assert(get(4, 3, 16) == "eco:clean_glass")
        assert(get(4, 2, 6) == "eco:oak_tree")
        assert(get(15, 2, 6) == "air") -- door
        assert(get(10, 3, 20) == "air") -- inside
        assert(get(10, 7, 20) == "eco:oak_wood") -- ceiling
        assert(get(15, 19, 20) == "eco:slope_baked_clay_red") -- ridge, upper mapblock
        assert(get(15, 20, 20) == "air")
        callback()
    end):catch(function(err)
        error(err)
    end)
end)
