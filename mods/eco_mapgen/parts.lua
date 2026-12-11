
-- mapgen part annotations, see on_generated.lua for their usage
eco_template.register_part_group("mapgen", { description = "mapgen terrain" })

eco_template.register_part("surface", { group = "mapgen", description = "flat terrain surface" })
eco_template.register_part("slope", { group = "mapgen", description = "terrain slope, lower side to z-" })
eco_template.register_part("slope_inner", { group = "mapgen", description = "inner terrain slope" })
eco_template.register_part("slope_outer", { group = "mapgen", description = "outer terrain slope" })
eco_template.register_part("underground", { group = "mapgen", description = "underground terrain" })
eco_template.register_part("water", { group = "mapgen", description = "water surface" })
