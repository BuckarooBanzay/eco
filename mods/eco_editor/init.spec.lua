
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
