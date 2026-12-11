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
