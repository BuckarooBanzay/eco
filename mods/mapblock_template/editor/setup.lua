
mapblock_template.editor.setup = Promise.asyncify(function(await, playername, templatename, template)
    -- TODO: find an unoccupied area and use that
    local player = core.get_player_by_name(playername)
    local pos = player:get_pos()
    local mapblock_pos = mapblock_lib.get_mapblock(pos)

    local catalog, err
    if core.path_exists(template.zip_filename) then
        -- only read catalog if there is a zip-file in the path
        -- could be missing if the template has just been set up in-world but not saved yet
        catalog, err = mapblock_lib.get_catalog(template.zip_filename)
        if err then
            -- something went wrong
            error("Error reading zip catalog: " .. err, 0)
        end
    end

    -- place editor
    local editor_template = assert(mapblock_template.get_template("editor"))
    await(mapblock_template.editor.place_frame(editor_template, mapblock_pos, vector.add(template.manifest.size, 2)))

    -- place buttons
    local editor_origin_pos = mapblock_lib.get_mapblock_bounds_from_mapblock(mapblock_pos)

    -- exit
    local button_pos = vector.add(editor_origin_pos, mapblock_template.editor.button_offsets.exit)
    core.set_node(button_pos, {name="mapblock_template:button_exit"})
    local meta = core.get_meta(button_pos)
    meta:set_string("origin_mapblock_pos", core.pos_to_string(mapblock_pos))
    meta:set_string("template_size", core.pos_to_string(template.manifest.size))
    meta:set_string("template_name", templatename)

    -- save
    button_pos = vector.add(editor_origin_pos, mapblock_template.editor.button_offsets.save)
    core.set_node(button_pos, {name="mapblock_template:button_save"})
    meta = core.get_meta(button_pos)
    meta:set_string("editor_origin_pos", core.pos_to_string(editor_origin_pos))
    meta:set_string("origin_mapblock_pos", core.pos_to_string(mapblock_pos))
    meta:set_string("template_size", core.pos_to_string(template.manifest.size))
    meta:set_string("template_name", templatename)
    meta:set_string("manifest", core.write_json(template.manifest))

    -- toggle light
    button_pos = vector.add(editor_origin_pos, mapblock_template.editor.button_offsets.toggle_light)
    core.set_node(button_pos, {name="mapblock_template:button_toggle_light"})

    -- template config node on the staging floor of the origin corner
    if template.manifest.type then
        local _, origin_max = mapblock_lib.get_mapblock_bounds_from_mapblock(mapblock_pos)
        local floor_pos = core.find_nodes_in_area(editor_origin_pos, origin_max,
            mapblock_template.editor.staging_nodename)[1]
        if floor_pos then
            local config_pos = vector.add(floor_pos, {x=0, y=1, z=0})
            core.set_node(config_pos, {name=mapblock_template.editor.config_nodename})
            mapblock_template.editor.set_config(config_pos, template.manifest.type, template.manifest.params)
        else
            core.chat_send_player(playername, "No staging floor found in the editor frame, " ..
                "template type '" .. template.manifest.type .. "' can't be configured and is lost on save")
        end
    end

    -- place template to edit (offset by +1 in every axis)
    -- part markers are kept as-is to be visible and editable
    if catalog then
        await(catalog:deserialize_all(vector.add(mapblock_pos, 1)))
    end
end)