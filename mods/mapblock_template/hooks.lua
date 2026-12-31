--[[
Placement hooks

* register_on_place_part(fn): fn(template, partname, mapblock_pos, options) is called after a part is
  placed with `Template:place_part`, mapblock_pos is the lowest mapblock of the part
* register_on_place_template(fn): fn(template, mapblock_pos, options) is called after a whole template is
  placed with `Template:place`, mapblock_pos is the lowest mapblock of the template, options: { rotation = 0 }
  (whole templates are always placed unrotated for now)
* register_on_remove(fn): fn(mapblock_pos) is called after a mapblock is cleared with `remove_mapblock`
--]]

local on_place_part_callbacks = {}
local on_place_template_callbacks = {}
local on_remove_callbacks = {}

function mapblock_template.register_on_place_part(fn)
    table.insert(on_place_part_callbacks, fn)
end

function mapblock_template.register_on_place_template(fn)
    table.insert(on_place_template_callbacks, fn)
end

function mapblock_template.register_on_remove(fn)
    table.insert(on_remove_callbacks, fn)
end

-- internal: called from Template:place_part after a successful placement
function mapblock_template.run_on_place_part(template, partname, mapblock_pos, options)
    for _, fn in ipairs(on_place_part_callbacks) do
        fn(template, partname, mapblock_pos, options)
    end
end

-- internal: called from Template:place after a successful placement
function mapblock_template.run_on_place_template(template, mapblock_pos, options)
    for _, fn in ipairs(on_place_template_callbacks) do
        fn(template, mapblock_pos, options)
    end
end

-- clears the given mapblock to air and notifies the on_remove callbacks
function mapblock_template.remove_mapblock(mapblock_pos)
    mapblock_lib.clear_mapblock(mapblock_pos)
    for _, fn in ipairs(on_remove_callbacks) do
        fn(mapblock_pos)
    end
end
