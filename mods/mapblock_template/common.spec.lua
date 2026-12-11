
mtt.register("mapblock_template.check_template_name", function(callback)

    local ok_names = {
        "my_template",
        "t1",
        "template_xy_1"
    }
    local bad_names = {
        ".",
        "/",
        "./",
        "%",
        "()\\",
        "a|b",
        "my-template"
    }

    for _, name in ipairs(ok_names) do
        local success, err = mapblock_template.check_template_name(name)
        assert(success, "name: '"..name.."'")
        assert(not err)
    end

    for _, name in ipairs(bad_names) do
        local success, err = mapblock_template.check_template_name(name)
        assert(not success, "name: '"..name.."'")
        assert(err)
    end

    callback()
end)

mtt.register("mapblock_template.create_new_template", function(callback)
    local template = mapblock_template.create_new_template("my_templ", {x=1, y=1, z=1})
    assert(template)
    assert(type(template.place) == "function")
    assert(not template:has_part("surface"))
    callback()
end)

mtt.register("mapblock_template part validation", function(callback)
    local template = mapblock_template.create_template({
        size = {x=2, y=1, z=1},
        parts = { a = {x=1, y=0, z=0} }
    }, "x.zip")
    assert(template:validate())
    assert(template:has_part("a"))

    template = mapblock_template.create_template({
        size = {x=2, y=1, z=1},
        parts = { a = {x=2, y=0, z=0} }
    }, "x.zip")
    local ok, err = template:validate()
    assert(not ok)
    assert(err)
    callback()
end)

mtt.register("mapblock_template.create_template_from_zip (manifest names)", function(callback)
    local path = core.get_worldpath()
    local manifest = { size = {x=1, y=2, z=3}, parts = {} }

    -- current and legacy (eco.json) manifest name
    for _, manifest_filename in ipairs({ mapblock_template.manifest_filename, "eco.json" }) do
        local filename = "spec_manifest_name.zip"
        local f = assert(io.open(path .. "/" .. filename, "wb"))
        local z = mtzip.zip(f)
        z:add(manifest_filename, core.write_json(manifest))
        z:close()
        f:close()

        local template, err = mapblock_template.create_template_from_zip(path, filename)
        assert(template, err)
        assert(template.manifest.size.z == 3, manifest_filename)
        os.remove(path .. "/" .. filename)
    end

    callback()
end)
