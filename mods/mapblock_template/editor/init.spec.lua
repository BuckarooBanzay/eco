-- spec-only registrations, the specs must not depend on other mods
mapblock_template.register_part_group("spec_editor", { description = "editor spec parts" })
mapblock_template.register_part("spec_editor_part", { group = "spec_editor" })
mapblock_template.register_template_type("spec_editor_type", {
    part_group = "spec_editor",
    params = {
        { name = "temperature", min = 0, max = 100 },
        { name = "humidity", min = 0, max = 100 },
        { name = "min_y" }
    }
})

-- node with facedir rotation
local facedir_node = "mapblock_template:spec_facedir"
core.register_node(facedir_node, {
    paramtype2 = "facedir",
    groups = { not_in_creative_inventory = 1 }
})

local frame_mapblock = {x=10, y=0, z=10}
local frame_size = {x=3, y=3, z=3}
local min_pos = mapblock_lib.get_mapblock_bounds_from_mapblock(frame_mapblock)
local max_mapblock = vector.add(frame_mapblock, vector.add(frame_size, -1))
local _, max_pos = mapblock_lib.get_mapblock_bounds_from_mapblock(max_mapblock)

mtt.emerge_area(min_pos, max_pos)

mtt.register("mapblock_template editor frame placement", function(callback)
    local template = assert(mapblock_template.get_template("editor"))
    mapblock_template.editor.place_frame(template, frame_mapblock, frame_size):next(function()
        -- frame nodes are placed, markers are replaced with air
        local extent = vector.add(vector.subtract(max_pos, min_pos), 1)
        local volume = extent.x * extent.y * extent.z
        assert(#core.find_nodes_in_area(min_pos, max_pos, "air") < volume)
        assert(#core.find_nodes_in_area(min_pos, max_pos, "group:mapblock_template_part") == 0)
        assert(#core.find_nodes_with_meta(min_pos, max_pos) == 0)
        -- staging floor in every lower corner
        local max_x, max_z = frame_size.x - 1, frame_size.z - 1
        for _, corner in ipairs({ {x=0, z=0}, {x=0, z=max_z}, {x=max_x, z=max_z}, {x=max_x, z=0} }) do
            local p1, p2 = mapblock_lib.get_mapblock_bounds_from_mapblock(
                vector.add(frame_mapblock, {x=corner.x, y=0, z=corner.z}))
            assert(#core.find_nodes_in_area(p1, p2, mapblock_template.editor.staging_nodename) > 0)
        end
        callback()
    end):catch(function(err)
        error(dump(err))
    end)
end)

mtt.register("mapblock_template editor collect_parts", function(callback)
    local mb1 = {x=10, y=0, z=10}
    local mb2 = {x=11, y=0, z=10}
    local p1, p2 = mapblock_lib.get_mapblock_bounds_from_mapblock(mb1)
    local _, p3 = mapblock_lib.get_mapblock_bounds_from_mapblock(mb2)
    for _, pos in ipairs(core.find_nodes_in_area(p1, p3, "group:mapblock_template_part")) do
        core.remove_node(pos)
    end

    -- unconfigured marker
    local marker_pos = vector.add(p2, {x=1, y=0, z=0}) -- first node of mb2
    core.set_node(marker_pos, {name=mapblock_template.part_nodename})
    local parts, err = mapblock_template.editor.collect_parts(mb1, mb2)
    assert(not parts)
    assert(err)

    -- configured marker
    core.get_meta(marker_pos):set_string("part", "spec_editor_part")
    parts, err = mapblock_template.editor.collect_parts(mb1, mb2)
    assert(parts, err)
    assert(vector.equals(parts.spec_editor_part, {x=1, y=0, z=0}))
    callback()
end)

local replacement_src = {x=20, y=0, z=20}
local replacement_dst = {x=22, y=0, z=20}
local replacement_dst_rotated = {x=24, y=0, z=20}
mtt.emerge_area(
    mapblock_lib.get_mapblock_bounds_from_mapblock(replacement_src),
    select(2, mapblock_lib.get_mapblock_bounds_from_mapblock(replacement_dst_rotated))
)

mtt.register("mapblock_template editor part replacement node", function(callback)
    local src_min = mapblock_lib.get_mapblock_bounds_from_mapblock(replacement_src)
    local dst_min, dst_max = mapblock_lib.get_mapblock_bounds_from_mapblock(replacement_dst)
    local offset = {x=3, y=4, z=5}

    -- marker with a replacement node and one without
    local marker_pos = vector.add(src_min, offset)
    core.set_node(marker_pos, { name = mapblock_template.part_nodename })
    local meta = core.get_meta(marker_pos)
    meta:set_string("part", "spec_editor_part")
    meta:get_inventory():set_stack("replacement", 1, facedir_node)
    core.set_node(vector.add(marker_pos, 1), { name = mapblock_template.part_nodename })
    -- regular facedir node as reference for the rotation
    core.set_node(vector.add(src_min, {x=10, y=4, z=2}), { name = facedir_node, param2 = 0 })

    local template
    local zip_filename = core.get_worldpath() .. "/part_replacement_spec.zip"
    local f = assert(io.open(zip_filename, "wb"))
    local z = mtzip.zip(f)
    mapblock_lib.serialize_area_to_zip(z, replacement_src, replacement_src, { delay = 0 }):next(function()
        z:close()
        f:close()

        template = mapblock_template.create_template({
            size = {x=1, y=1, z=1},
            parts = { spec_editor_part = {x=0, y=0, z=0} }
        }, zip_filename)
        return template:place_part("spec_editor_part", replacement_dst)
    end):next(function()
        local pos = vector.add(dst_min, offset)
        local node = core.get_node(pos)
        assert(node.name == facedir_node and node.param2 == 0)
        assert(core.get_node(vector.add(pos, 1)).name == "air")
        assert(#core.find_nodes_in_area(dst_min, dst_max, "group:mapblock_template_part") == 0)
        assert(#core.find_nodes_with_meta(dst_min, dst_max) == 0)

        return template:place_part("spec_editor_part", replacement_dst_rotated, { rotation = 90 })
    end):next(function()
        -- replacement node is oriented like the regular node
        local min, max = mapblock_lib.get_mapblock_bounds_from_mapblock(replacement_dst_rotated)
        local bricks = core.find_nodes_in_area(min, max, facedir_node)
        assert(#bricks == 2, "expected 2 bricks, got " .. #bricks)
        local expected = mapblock_lib.rotate_param2(facedir_node, 0, 90)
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

local config_origin = {x=30, y=0, z=30}
local config_template_size = {x=1, y=1, z=1}
mtt.emerge_area(
    mapblock_lib.get_mapblock_bounds_from_mapblock(config_origin),
    select(2, mapblock_lib.get_mapblock_bounds_from_mapblock(vector.add(config_origin, {x=2, y=0, z=2})))
)

mtt.register("mapblock_template editor collect_config", function(callback)
    local origin_min = mapblock_lib.get_mapblock_bounds_from_mapblock(config_origin)
    local corner_min = mapblock_lib.get_mapblock_bounds_from_mapblock(vector.add(config_origin, {x=2, y=0, z=2}))

    -- no config node: untyped
    assert(mapblock_template.editor.collect_config(config_origin, config_template_size) == false)

    -- unconfigured config node
    local pos = vector.add(origin_min, {x=2, y=1, z=2})
    core.set_node(pos, { name = mapblock_template.editor.config_nodename })
    local config, err = mapblock_template.editor.collect_config(config_origin, config_template_size)
    assert(config == nil and err)

    -- configured
    mapblock_template.editor.set_config(pos, "spec_editor_type", { temperature = 10, min_y = 1 })
    config, err = mapblock_template.editor.collect_config(config_origin, config_template_size)
    assert(config, err)
    assert(config.type == "spec_editor_type")
    assert(config.params.temperature == 10 and config.params.min_y == 1 and config.params.humidity == nil)

    -- invalid params
    mapblock_template.editor.set_config(pos, "spec_editor_type", { temperature = 1000 })
    config, err = mapblock_template.editor.collect_config(config_origin, config_template_size)
    assert(config == nil and err)

    -- second node in another corner
    mapblock_template.editor.set_config(pos, "spec_editor_type", {})
    local pos2 = vector.add(corner_min, {x=1, y=1, z=1})
    core.set_node(pos2, { name = mapblock_template.editor.config_nodename })
    mapblock_template.editor.set_config(pos2, "9-slice", {})
    config, err = mapblock_template.editor.collect_config(config_origin, config_template_size)
    assert(config == nil and err)

    core.remove_node(pos)
    core.remove_node(pos2)
    callback()
end)

mtt.register("mapblock_template editor collect_parts part group restriction", function(callback)
    local mb = {x=30, y=0, z=31}
    local p1, p2 = mapblock_lib.get_mapblock_bounds_from_mapblock(mb)
    local marker_pos = vector.add(p1, 1)
    core.set_node(marker_pos, { name = mapblock_template.part_nodename })
    core.get_meta(marker_pos):set_string("part", "corner_lower")

    assert(mapblock_template.editor.collect_parts(mb, mb))
    assert(mapblock_template.editor.collect_parts(mb, mb, "9slice"))
    local parts, err = mapblock_template.editor.collect_parts(mb, mb, "spec_editor")
    assert(not parts and err)

    for _, pos in ipairs(core.find_nodes_in_area(p1, p2, "group:mapblock_template_part")) do
        core.remove_node(pos)
    end
    callback()
end)
