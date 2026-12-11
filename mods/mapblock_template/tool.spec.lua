mtt.register("mapblock_template part tool", function(callback)
    local part_tool = mapblock_template.part_tool

    -- templates without parts (the editor frame) are not listed
    local names = part_tool.get_part_templates()
    for _, name in ipairs(names) do
        assert(next(mapblock_template.get_template(name).manifest.parts))
    end
    for i = 2, #names do
        assert(names[i-1] < names[i])
    end

    local template = mapblock_template.create_template({
        size = {x=2, y=1, z=1},
        parts = { b = {x=1, y=0, z=0}, a = {x=0, y=0, z=0} }
    }, "spec.zip")
    local parts = part_tool.get_template_parts(template)
    assert(#parts == 2 and parts[1] == "a" and parts[2] == "b")

    -- tall parts are centered vertically on the pointed mapblock
    mapblock_template.register_part("spec_tool_part_high", { height = 3 })
    local pointed = {x=1, y=5, z=2}
    local bottom, height = part_tool.get_target(pointed, "spec_tool_part_high")
    assert(height == 3)
    assert(vector.equals(bottom, {x=1, y=4, z=2}))
    bottom, height = part_tool.get_target(pointed, "spec_tool_part_unknown")
    assert(height == 1)
    assert(vector.equals(bottom, pointed))

    callback()
end)
