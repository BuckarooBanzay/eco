-- street parts, all parts are oriented like the straight street (along the z-axis)
mapblock_template.register_part_group("street", { description = "streets" })

mapblock_template.register_part("street_straight", {
    group = "street",
    description = "straight street, open to z- and z+"
})
mapblock_template.register_part("street_corner", {
    group = "street",
    description = "street corner, open to z- and x+"
})
mapblock_template.register_part("street_all_sides", {
    group = "street",
    description = "street crossing, open to all sides"
})
mapblock_template.register_part("street_three_sides", {
    group = "street",
    description = "street junction, open to z-, z+ and x+"
})
mapblock_template.register_part("street_slope", {
    group = "street",
    description = "street slope, lower side to z-, upper side to z+",
    height = 2
})

-- street template type
mapblock_template.register_template_type("street_v1", {
    description = "streets",
    part_group = "street"
})

-- plain template type, no parts and no params (for example a house that is placed as a whole)
mapblock_template.register_template_type("plain", {
    description = "plain template without parts"
})

-- register templates
mapblock_template.register_template_path(core.get_modpath(core.get_current_modname()) .. "/templates")
