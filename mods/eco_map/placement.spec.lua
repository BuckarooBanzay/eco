if not minetest.get_modpath("eco_nodes") then
    return
end

local store = eco_map.data_storage
local slope_pos = {x=40, y=0, z=40}
local straight_pos = {x=42, y=0, z=40}

mtt.emerge_area(
    mapblock_lib.get_mapblock_bounds_from_mapblock(slope_pos),
    select(2, mapblock_lib.get_mapblock_bounds_from_mapblock({x=42, y=1, z=40}))
)

mtt.register("eco_map part placement tracking", function(callback)
    local template = assert(mapblock_template.get_template("eco_nodes_street_simple"))
    local above = vector.add(slope_pos, {x=0, y=1, z=0})

    template:place_part("street_slope", slope_pos, { rotation = 90 }):next(function()
        -- origin entry
        local data = store:get(slope_pos)
        assert(data)
        assert(data.type == "street_v1")
        assert(data.part == "street_slope")
        assert(data.rotation == 90)

        -- the mapblock above links to the origin
        assert(mapblock_lib.is_data_link(store:get(above)))
        local linked, target = mapblock_lib.resolve_data_link(store, above)
        assert(linked.part == "street_slope")
        assert(vector.equals(target, slope_pos))

        -- inspector info covers the whole part from the origin and the linked mapblock
        local origin, top, text = eco_map.get_inspector_info(slope_pos)
        assert(vector.equals(origin, slope_pos))
        assert(vector.equals(top, above))
        assert(text == "street_v1 / street_slope, 90°", text)
        origin, top, text = eco_map.get_inspector_info(above)
        assert(vector.equals(origin, slope_pos))
        assert(vector.equals(top, above))
        assert(string.find(text, "origin", 1, true), text)

        -- removing the upper mapblock removes the whole entry
        mapblock_template.remove_mapblock(above)
        assert(store:get(slope_pos) == nil)
        assert(store:get(above) == nil)
        local _, _, empty_text = eco_map.get_inspector_info(above)
        assert(empty_text == "no entry")

        return template:place_part("street_straight", straight_pos)
    end):next(function()
        local data = store:get(straight_pos)
        assert(data)
        assert(data.type == "street_v1")
        assert(data.part == "street_straight")
        assert(data.rotation == 0)
        assert(store:get(vector.add(straight_pos, {x=0, y=1, z=0})) == nil)

        mapblock_template.remove_mapblock(straight_pos)
        assert(store:get(straight_pos) == nil)
        callback()
    end):catch(function(err)
        error(err)
    end)
end)
