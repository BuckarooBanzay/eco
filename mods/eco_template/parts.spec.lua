mtt.register("eco_template part groups", function(callback)
    eco_template.register_part_group("spec_group", { description = "test group" })
    eco_template.register_part("spec_part", { group = "spec_group" })
    eco_template.register_part("spec_part_ungrouped")

    assert(eco_template.get_part_groups().spec_group.description == "test group")
    assert(eco_template.get_parts().spec_part.group == "spec_group")
    assert(eco_template.get_parts().spec_part_ungrouped.group == "other")

    -- unknown group and duplicate group
    assert(not pcall(eco_template.register_part, "spec_part_2", { group = "spec_unknown" }))
    assert(not eco_template.get_parts().spec_part_2)
    assert(not pcall(eco_template.register_part_group, "spec_group"))

    callback()
end)
