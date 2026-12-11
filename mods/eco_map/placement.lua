-- tracks placed template parts and whole templates in the data storage:
-- the lowest mapblock of a part holds { type = <template type>, part = <partname>, rotation = 0|90|180|270 },
-- the lowest mapblock of a whole template holds { type = <template type>, template = <template name>,
-- size = <size in mapblocks>, rotation = 0 },
-- all other mapblocks covered by the part or template link to it
local store = eco_map.data_storage

-- returns the size in mapblocks of the given entry
function eco_map.get_entry_size(data)
    if data.size then
        return data.size
    end
    return {x=1, y=mapblock_template.get_part_height(data.part), z=1}
end

-- removes the entry at the given mapblock including the origin and all linked mapblocks
function eco_map.remove_entry(mapblock_pos)
    local data, origin = mapblock_lib.resolve_data_link(store, mapblock_pos)
    if data then
        local top = vector.add(origin, vector.subtract(eco_map.get_entry_size(data), 1))
        for pos in mapblock_lib.pos_iterator(origin, top) do
            store:set(pos, nil)
        end
    end
    -- dangling link or no data
    store:set(mapblock_pos, nil)
end

-- stores the entry in the origin mapblock and links all other mapblocks of its area to it
local function set_entry(origin, data)
    local top = vector.add(origin, vector.subtract(eco_map.get_entry_size(data), 1))

    -- remove overlapped entries first to not leave stale links behind
    for pos in mapblock_lib.pos_iterator(origin, top) do
        eco_map.remove_entry(vector.copy(pos))
    end

    for pos in mapblock_lib.pos_iterator(origin, top) do
        if vector.equals(pos, origin) then
            store:set(origin, data)
        else
            store:set(pos, mapblock_lib.create_data_link(origin))
        end
    end
end

mapblock_template.register_on_place_part(function(template, partname, mapblock_pos, options)
    set_entry(mapblock_pos, {
        type = template:get_type(),
        part = partname,
        rotation = options and options.rotation or 0
    })
end)

mapblock_template.register_on_place_template(function(template, mapblock_pos, options)
    set_entry(mapblock_pos, {
        type = template:get_type(),
        template = template:get_name(),
        size = vector.copy(template:get_size()),
        rotation = options and options.rotation or 0
    })
end)

mapblock_template.register_on_remove(eco_map.remove_entry)
