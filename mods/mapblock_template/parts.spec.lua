mtt.register("mapblock_template part groups", function(callback)
    mapblock_template.register_part_group("spec_group", { description = "test group" })
    mapblock_template.register_part("spec_part", { group = "spec_group" })
    mapblock_template.register_part("spec_part_ungrouped")

    assert(mapblock_template.get_part_groups().spec_group.description == "test group")
    assert(mapblock_template.get_parts().spec_part.group == "spec_group")
    assert(mapblock_template.get_parts().spec_part_ungrouped.group == "other")

    -- unknown group and duplicate group
    assert(not pcall(mapblock_template.register_part, "spec_part_2", { group = "spec_unknown" }))
    assert(not mapblock_template.get_parts().spec_part_2)
    assert(not pcall(mapblock_template.register_part_group, "spec_group"))

    -- part height
    mapblock_template.register_part("spec_part_high", { group = "spec_group", height = 2 })
    assert(mapblock_template.get_part_height("spec_part_high") == 2)
    assert(mapblock_template.get_part_height("spec_part") == 1)
    assert(mapblock_template.get_part_height("spec_part_unknown") == 1)
    assert(not pcall(mapblock_template.register_part, "spec_part_3", { height = 0 }))
    assert(not pcall(mapblock_template.register_part, "spec_part_4", { height = 1.5 }))

    local template = mapblock_template.create_template({
        size = {x=1, y=2, z=1},
        parts = { spec_part_high = {x=0, y=0, z=0} }
    }, "spec.zip")
    assert(template:validate())
    template.manifest.parts.spec_part_high.y = 1
    assert(not template:validate())

    callback()
end)
