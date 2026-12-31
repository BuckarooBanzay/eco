mtt.register("mapblock_template template types", function(callback)
    mapblock_template.register_part_group("spec_type_group")
    mapblock_template.register_template_type("spec-type", {
        part_group = "spec_type_group",
        params = {
            { name = "a", label = "A", min = 0, max = 10 },
            { name = "b", label = "B" },
            { name = "s", type = "string" }
        },
        validate = function(params)
            if params.a and params.b and params.a > params.b then
                return nil, "a > b"
            end
            return true
        end
    })
    assert(mapblock_template.get_template_types()["spec-type"].part_group == "spec_type_group")

    -- duplicate, unknown group, invalid name
    assert(not pcall(mapblock_template.register_template_type, "spec-type"))
    assert(not pcall(mapblock_template.register_template_type, "spec_type_2", { part_group = "spec_unknown" }))
    assert(not mapblock_template.get_template_types().spec_type_2)
    assert(not pcall(mapblock_template.register_template_type, "spec type"))

    -- valid
    local params, err = mapblock_template.parse_template_params("spec-type", { a = " 5 ", b = 7, s = "x" })
    assert(params, err)
    assert(params.a == 5 and params.b == 7 and params.s == "x")

    -- empty values are unset
    params = assert(mapblock_template.parse_template_params("spec-type", { a = "", b = "  " }))
    assert(params.a == nil and params.b == nil)

    -- invalid values
    assert(not mapblock_template.parse_template_params("spec-type", { a = "x" }))
    assert(not mapblock_template.parse_template_params("spec-type", { a = "1.5" }))
    assert(not mapblock_template.parse_template_params("spec-type", { a = "11" }))
    assert(not mapblock_template.parse_template_params("spec-type", { a = "5", b = "4" }))
    assert(not mapblock_template.parse_template_params("spec_unknown_type", {}))

    callback()
end)
