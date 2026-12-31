
-- mapgen part annotations, see on_generated.lua for their usage
mapblock_template.register_part_group("mapgen", { description = "mapgen terrain" })

mapblock_template.register_part("surface", { group = "mapgen", description = "flat terrain surface" })
mapblock_template.register_part("slope", { group = "mapgen", description = "terrain slope, lower side to z-" })
mapblock_template.register_part("slope_inner", { group = "mapgen", description = "inner terrain slope" })
mapblock_template.register_part("slope_outer", { group = "mapgen", description = "outer terrain slope" })
mapblock_template.register_part("underground", { group = "mapgen", description = "underground terrain" })
mapblock_template.register_part("water", { group = "mapgen", description = "water surface" })

-- mapgen template type, see on_generated.lua for the template selection
mapblock_template.register_template_type("mapgen_v1", {
    description = "mapgen terrain",
    part_group = "mapgen",
    params = {
        { name = "temperature", label = "Temperature (0-100)", type = "integer", min = 0, max = 100 },
        { name = "humidity", label = "Humidity (0-100)", type = "integer", min = 0, max = 100 },
        { name = "min_y", label = "Min y (mapblocks, empty: unlimited)", type = "integer" },
        { name = "max_y", label = "Max y (mapblocks, empty: unlimited)", type = "integer" }
    },
    validate = function(params)
        if params.min_y and params.max_y and params.min_y > params.max_y then
            return nil, "Min y must be less or equal than max y"
        end
        return true
    end
})
