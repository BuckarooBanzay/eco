-- tracks placed template parts in the data storage:
-- the lowest mapblock of a part holds { type = <template type>, part = <partname>, rotation = 0|90|180|270 },
-- the mapblocks above it (parts with a height > 1) link to it
local store = eco_map.data_storage

-- removes the entry at the given mapblock including the origin and all linked mapblocks of its part
function eco_map.remove_entry(mapblock_pos)
    local data, origin = mapblock_lib.resolve_data_link(store, mapblock_pos)
    if data then
        for y = 0, mapblock_template.get_part_height(data.part) - 1 do
            store:set(vector.add(origin, {x=0, y=y, z=0}), nil)
        end
    end
    -- dangling link or no data
    store:set(mapblock_pos, nil)
end

mapblock_template.register_on_place_part(function(template, partname, mapblock_pos, options)
    local height = mapblock_template.get_part_height(partname)

    -- remove overlapped entries first to not leave stale links behind
    for y = 0, height - 1 do
        eco_map.remove_entry(vector.add(mapblock_pos, {x=0, y=y, z=0}))
    end

    store:set(mapblock_pos, {
        type = template:get_type(),
        part = partname,
        rotation = options and options.rotation or 0
    })
    for y = 1, height - 1 do
        store:set(vector.add(mapblock_pos, {x=0, y=y, z=0}), mapblock_lib.create_data_link(mapblock_pos))
    end
end)

mapblock_template.register_on_remove(eco_map.remove_entry)
