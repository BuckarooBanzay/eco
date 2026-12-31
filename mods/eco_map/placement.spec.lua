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

local house_pos = {x=44, y=0, z=40}
mtt.emerge_area(
    mapblock_lib.get_mapblock_bounds_from_mapblock(house_pos),
    select(2, mapblock_lib.get_mapblock_bounds_from_mapblock(vector.add(house_pos, {x=1, y=1, z=2})))
)

mtt.register("eco_map whole template placement tracking", function(callback)
    local template = assert(mapblock_template.get_template("eco_nodes_house_simple"))
    local top = vector.add(house_pos, {x=1, y=1, z=2})

    template:place(house_pos):next(function()
        local data = store:get(house_pos)
        assert(data)
        assert(data.type == "plain")
        assert(data.template == "eco_nodes_house_simple")
        assert(data.part == nil)
        assert(vector.equals(data.size, {x=2, y=2, z=3}))
        assert(data.rotation == 0)

        -- every other mapblock of the template links to the origin
        for pos in mapblock_lib.pos_iterator(house_pos, top) do
            if not vector.equals(pos, house_pos) then
                local linked, target = mapblock_lib.resolve_data_link(store, pos)
                assert(linked and linked.template == "eco_nodes_house_simple", core.pos_to_string(pos))
                assert(vector.equals(target, house_pos))
            end
        end

        -- inspector covers the whole template
        local origin, inspector_top, text = eco_map.get_inspector_info(top)
        assert(vector.equals(origin, house_pos))
        assert(vector.equals(inspector_top, top))
        assert(string.find(text, "plain / eco_nodes_house_simple, 0°", 1, true), text)

        -- removing any mapblock removes the whole entry
        mapblock_template.remove_mapblock(vector.add(house_pos, {x=1, y=0, z=1}))
        for pos in mapblock_lib.pos_iterator(house_pos, top) do
            assert(store:get(pos) == nil, core.pos_to_string(pos))
        end
        callback()
    end):catch(callback) -- errors thrown in a promise handler are swallowed, report them to mtt
end)

mtt.register("eco_map part placement tracking", function(callback)
    local template = assert(mapblock_template.get_template("eco_nodes_street_simple"))
    local above = vector.add(slope_pos, {x=0, y=1, z=0})
    local above_straight = vector.add(straight_pos, {x=0, y=1, z=0})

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

        -- the mapgen tracks its terrain too and the terrain height depends on the random world seed:
        -- clear the mapblock above to ensure that a leftover entry there comes from the part
        mapblock_template.remove_mapblock(above_straight)
        return template:place_part("street_straight", straight_pos)
    end):next(function()
        local data = store:get(straight_pos)
        assert(data)
        assert(data.type == "street_v1")
        assert(data.part == "street_straight")
        assert(data.rotation == 0)
        assert(store:get(above_straight) == nil)

        mapblock_template.remove_mapblock(straight_pos)
        assert(store:get(straight_pos) == nil)
        callback()
    end):catch(callback) -- errors thrown in a promise handler are swallowed, report them to mtt
end)
