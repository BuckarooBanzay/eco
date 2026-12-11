--[[
9-sliced editor frame

Parts of the frame template (corner/edge/inner x lower/middle/top):
* corner_*: corner block, open to x+, z+
* edge_*: edge block, open to z+
* inner_*: floor (lower), ceiling (top) and optional space (middle)
--]]

local frame_nodename = "mapblock_template:frame"
mapblock_template.editor.frame_nodename = frame_nodename

-- the frame template is built from this node (and the staging floor)
core.register_node(frame_nodename, {
    description = "Template editor frame",
    tiles = {"mapblock_template_frame.png"},
    groups = { not_in_creative_inventory = 1 },
    is_ground_content = false,
    -- let light (and sunlight) through, the frame must not darken the edited template
    paramtype = "light",
    sunlight_propagates = true
})

mapblock_template.register_part_group("9slice", { description = "9-sliced frame" })
mapblock_template.register_template_type("9-slice", { description = "9-sliced frame", part_group = "9slice" })

for _, level in ipairs({"lower", "middle", "top"}) do
    mapblock_template.register_part("corner_" .. level, {
        group = "9slice",
        description = "9-slice corner, open to x+ and z+"
    })
    mapblock_template.register_part("edge_" .. level, { group = "9slice", description = "9-slice edge, open to z+" })
    mapblock_template.register_part("inner_" .. level, { group = "9slice", description = "9-slice inner block" })
end

-- places the frame template with the given size (in mapblocks, at least 2 on every axis)
function mapblock_template.editor.place_frame(template, mapblock_pos, size)
    assert(size.x >= 2 and size.y >= 2 and size.z >= 2)

    -- check required parts up front for a readable error
    for _, part in ipairs({"corner_lower", "corner_middle", "corner_top", "edge_lower", "edge_middle", "edge_top",
            "inner_lower", "inner_top"}) do
        if not template:has_part(part) then
            return Promise.reject("frame template '" .. template.zip_filename .. "' has no part '" .. part .. "'")
        end
    end

    local promises = {}
    local function put(part, x, y, z, rotation)
        table.insert(promises, template:place_part(part, vector.add(mapblock_pos, {x=x, y=y, z=z}), {
            rotation = rotation
        }))
    end

    local max_x, max_y, max_z = size.x-1, size.y-1, size.z-1

    -- returns the part level for the given y-offset
    local function level(y)
        if y == 0 then
            return "lower"
        elseif y == max_y then
            return "top"
        end
        return "middle"
    end

    for y = 0, max_y do
        local lvl = level(y)

        -- corners
        put("corner_" .. lvl, 0, y, 0, 0)
        put("corner_" .. lvl, 0, y, max_z, 90)
        put("corner_" .. lvl, max_x, y, max_z, 180)
        put("corner_" .. lvl, max_x, y, 0, 270)

        -- edges along x
        for x = 1, max_x-1 do
            put("edge_" .. lvl, x, y, 0, 0)
            put("edge_" .. lvl, x, y, max_z, 180)
        end

        -- edges along z
        for z = 1, max_z-1 do
            put("edge_" .. lvl, 0, y, z, 90)
            put("edge_" .. lvl, max_x, y, z, 270)
        end

        -- floor, ceiling and space (optional)
        if lvl ~= "middle" or template:has_part("inner_middle") then
            for x = 1, max_x-1 do
                for z = 1, max_z-1 do
                    put("inner_" .. lvl, x, y, z, 0)
                end
            end
        end
    end

    return Promise.all(unpack(promises)) -- luacheck: ignore 113 (unpack is a global in luajit)
end
