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

    callback()
end)
