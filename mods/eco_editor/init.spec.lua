
local frame_mapblock = {x=10, y=0, z=10}
local frame_size = {x=3, y=3, z=3}
local min_pos = mapblock_lib.get_mapblock_bounds_from_mapblock(frame_mapblock)
local max_mapblock = vector.add(frame_mapblock, vector.add(frame_size, -1))
local _, max_pos = mapblock_lib.get_mapblock_bounds_from_mapblock(max_mapblock)

mtt.emerge_area(min_pos, max_pos)

mtt.register("eco_editor frame placement", function(callback)
    local template = assert(eco_api.get_template("editor"))
    eco_editor.place_frame(template, frame_mapblock, frame_size):next(function()
        -- frame nodes are placed, markers are replaced with air
        assert(#core.find_nodes_in_area(min_pos, max_pos, "eco:desert_stone_block") > 0)
        assert(#core.find_nodes_in_area(min_pos, max_pos, "group:eco_template_part") == 0)
        assert(#core.find_nodes_with_meta(min_pos, max_pos) == 0)
        callback()
    end):catch(function(err)
        error(dump(err))
    end)
end)

mtt.register("eco_editor collect_parts", function(callback)
    local mb1 = {x=10, y=0, z=10}
    local mb2 = {x=11, y=0, z=10}
    local p1, p2 = mapblock_lib.get_mapblock_bounds_from_mapblock(mb1)
    local _, p3 = mapblock_lib.get_mapblock_bounds_from_mapblock(mb2)
    for _, pos in ipairs(core.find_nodes_in_area(p1, p3, "group:eco_template_part")) do
        core.remove_node(pos)
    end

    -- unconfigured marker
    local marker_pos = vector.add(p2, {x=1, y=0, z=0}) -- first node of mb2
    core.set_node(marker_pos, {name=eco_template.part_nodename})
    local parts, err = eco_editor.collect_parts(mb1, mb2)
    assert(not parts)
    assert(err)

    -- configured marker
    core.get_meta(marker_pos):set_string("part", "surface")
    parts, err = eco_editor.collect_parts(mb1, mb2)
    assert(parts, err)
    assert(vector.equals(parts.surface, {x=1, y=0, z=0}))
    callback()
end)

local replacement_src = {x=20, y=0, z=20}
local replacement_dst = {x=22, y=0, z=20}
local replacement_dst_rotated = {x=24, y=0, z=20}
mtt.emerge_area(
    mapblock_lib.get_mapblock_bounds_from_mapblock(replacement_src),
    select(2, mapblock_lib.get_mapblock_bounds_from_mapblock(replacement_dst_rotated))
)

mtt.register("eco_editor part replacement node", function(callback)
    local src_min = mapblock_lib.get_mapblock_bounds_from_mapblock(replacement_src)
    local dst_min, dst_max = mapblock_lib.get_mapblock_bounds_from_mapblock(replacement_dst)
    local offset = {x=3, y=4, z=5}

    -- marker with a replacement node and one without
    local marker_pos = vector.add(src_min, offset)
    core.set_node(marker_pos, { name = eco_template.part_nodename })
    local meta = core.get_meta(marker_pos)
    meta:set_string("part", "surface")
    meta:get_inventory():set_stack("replacement", 1, "eco:desert_stone_brick")
    core.set_node(vector.add(marker_pos, 1), { name = eco_template.part_nodename })
    -- regular facedir node as reference for the rotation
    core.set_node(vector.add(src_min, {x=10, y=4, z=2}), { name = "eco:desert_stone_brick", param2 = 0 })

    local template
    local zip_filename = core.get_worldpath() .. "/part_replacement_spec.zip"
    local f = assert(io.open(zip_filename, "wb"))
    local z = mtzip.zip(f)
    mapblock_lib.serialize_area_to_zip(z, replacement_src, replacement_src, { delay = 0 }):next(function()
        z:close()
        f:close()

        template = eco_template.create_template({
            size = {x=1, y=1, z=1},
            parts = { surface = {x=0, y=0, z=0} }
        }, zip_filename)
        return template:place_part("surface", replacement_dst)
    end):next(function()
        local pos = vector.add(dst_min, offset)
        local node = core.get_node(pos)
        assert(node.name == "eco:desert_stone_brick" and node.param2 == 0)
        assert(core.get_node(vector.add(pos, 1)).name == "air")
        assert(#core.find_nodes_in_area(dst_min, dst_max, "group:eco_template_part") == 0)
        assert(#core.find_nodes_with_meta(dst_min, dst_max) == 0)

        return template:place_part("surface", replacement_dst_rotated, { rotation = 90 })
    end):next(function()
        -- replacement node is oriented like the regular node
        local min, max = mapblock_lib.get_mapblock_bounds_from_mapblock(replacement_dst_rotated)
        local bricks = core.find_nodes_in_area(min, max, "eco:desert_stone_brick")
        assert(#bricks == 2, "expected 2 bricks, got " .. #bricks)
        local expected = mapblock_lib.rotate_param2("eco:desert_stone_brick", 0, 90)
        assert(expected ~= 0)
        for _, brick_pos in ipairs(bricks) do
            local param2 = core.get_node(brick_pos).param2
            assert(param2 == expected, "param2 " .. param2 .. " ~= " .. expected)
        end
        assert(#core.find_nodes_with_meta(min, max) == 0)
        os.remove(zip_filename)
        callback()
    end):catch(function(err)
        error(dump(err))
    end)
end)
