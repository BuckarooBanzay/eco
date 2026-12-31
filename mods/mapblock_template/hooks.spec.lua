local mapblock_pos = {x=30, y=0, z=30}
-- covers the whole editor template (2x3x2 mapblocks) for the whole template placement
mtt.emerge_area(
    mapblock_lib.get_mapblock_bounds_from_mapblock(mapblock_pos),
    select(2, mapblock_lib.get_mapblock_bounds_from_mapblock(vector.add(mapblock_pos, {x=1, y=2, z=1})))
)

mapblock_template.register_part("spec_hooks_part")

-- the hooks are global (mapgen placements fire too), only record the spec template and position
local spec_template
local placed = {}
mapblock_template.register_on_place_part(function(template, partname, pos, options)
    if template == spec_template then
        table.insert(placed, { partname = partname, pos = pos, options = options })
    end
end)

local placed_templates = {}
mapblock_template.register_on_place_template(function(template, pos, options)
    if template == spec_template then
        table.insert(placed_templates, { pos = pos, options = options })
    end
end)

local removed = {}
mapblock_template.register_on_remove(function(pos)
    if vector.equals(pos, mapblock_pos) then
        table.insert(removed, pos)
    end
end)

mtt.register("mapblock_template hooks", function(callback)
    -- annotate the first mapblock of the editor template as a part
    local editor = assert(mapblock_template.get_template("editor"))
    spec_template = mapblock_template.create_template({
        size = editor.manifest.size,
        parts = { spec_hooks_part = {x=0, y=0, z=0} }
    }, editor.zip_filename)
    local template = spec_template

    -- failed placements don't fire
    template:place_part("spec_hooks_unknown", mapblock_pos):catch(function() end)
    assert(#placed == 0)

    template:place_part("spec_hooks_part", mapblock_pos, { rotation = 90 }):next(function()
        assert(#placed == 1)
        assert(placed[1].partname == "spec_hooks_part")
        assert(vector.equals(placed[1].pos, mapblock_pos))
        assert(placed[1].options.rotation == 90)
        assert(#placed_templates == 0)

        mapblock_template.remove_mapblock(mapblock_pos)
        assert(#removed == 1)
        assert(vector.equals(removed[1], mapblock_pos))
        local min, max = mapblock_lib.get_mapblock_bounds_from_mapblock(mapblock_pos)
        assert(#core.find_nodes_in_area(min, max, "air") == 4096)

        -- whole template placement fires the template hook (not the part hook)
        return template:place(mapblock_pos)
    end):next(function()
        assert(#placed == 1)
        assert(#placed_templates == 1)
        assert(vector.equals(placed_templates[1].pos, mapblock_pos))
        assert(placed_templates[1].options.rotation == 0)
        callback()
    end):catch(function(err)
        error(err)
    end)
end)
