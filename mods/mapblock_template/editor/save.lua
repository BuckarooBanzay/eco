
-- scans the staging floor in the 4 lower corners of the editor frame for the template config node
-- origin_mapblock_pos: frame origin, template_size: size of the template (frame is 2 mapblocks larger)
-- returns { type = @string, params = @table }, false if there is no config node or nil and an error message
function mapblock_template.editor.collect_config(origin_mapblock_pos, template_size)
    local max_x, max_z = template_size.x + 1, template_size.z + 1
    local found_pos
    for _, corner in ipairs({ {x=0, z=0}, {x=0, z=max_z}, {x=max_x, z=max_z}, {x=max_x, z=0} }) do
        local mapblock_pos = vector.add(origin_mapblock_pos, {x=corner.x, y=0, z=corner.z})
        local pos1, pos2 = mapblock_lib.get_mapblock_bounds_from_mapblock(mapblock_pos)
        core.load_area(pos1, pos2)
        for _, pos in ipairs(core.find_nodes_in_area(pos1, pos2, mapblock_template.editor.config_nodename)) do
            if found_pos then
                return nil, "multiple template config nodes found at " .. core.pos_to_string(found_pos) ..
                    " and " .. core.pos_to_string(pos)
            end
            found_pos = pos
        end
    end

    if not found_pos then
        return false
    end

    local typename, raw = mapblock_template.editor.get_config(core.get_meta(found_pos))
    if typename == "" then
        return nil, "template config node at " .. core.pos_to_string(found_pos) ..
            " is not configured (right-click it)"
    end
    local params, err = mapblock_template.parse_template_params(typename, raw)
    if not params then
        return nil, "template config node at " .. core.pos_to_string(found_pos) .. ": " .. err
    end
    return { type = typename, params = params }
end

-- scans the template area for part markers
-- part_group: if set, only parts of this group are allowed
-- returns a part-name -> mapblock-offset table or nil and an error message
function mapblock_template.editor.collect_parts(mapblock_pos1, mapblock_pos2, part_group)
    local pos1 = mapblock_lib.get_mapblock_bounds_from_mapblock(mapblock_pos1)
    local _, pos2 = mapblock_lib.get_mapblock_bounds_from_mapblock(mapblock_pos2)
    core.load_area(pos1, pos2)

    local parts = {}
    -- mapblock-offset-string -> part-name
    local mapblock_parts = {}

    for _, pos in ipairs(core.find_nodes_in_area(pos1, pos2, "group:mapblock_template_part")) do
        local partname = core.get_meta(pos):get_string("part")
        if partname == "" then
            return nil, "part marker at " .. core.pos_to_string(pos) .. " is not configured (right-click it)"
        elseif not mapblock_template.get_parts()[partname] then
            return nil, "part marker at " .. core.pos_to_string(pos) .. " has an unknown part: '" .. partname .. "'"
        elseif part_group and mapblock_template.get_parts()[partname].group ~= part_group then
            return nil, "part '" .. partname .. "' at " .. core.pos_to_string(pos) .. " (group " ..
                mapblock_template.get_parts()[partname].group .. ") is not allowed, only parts of the group '" ..
                part_group .. "' can be used with this template type"
        else
            local offset = vector.subtract(mapblock_lib.get_mapblock(pos), mapblock_pos1)
            local offset_str = core.pos_to_string(offset)

            if parts[partname] and not vector.equals(parts[partname], offset) then
                return nil, "part '" .. partname .. "' is in mapblocks " ..
                    core.pos_to_string(parts[partname]) .. " and " .. offset_str
            end
            if mapblock_parts[offset_str] and mapblock_parts[offset_str] ~= partname then
                return nil, "mapblock " .. offset_str .. " has the parts '" ..
                    mapblock_parts[offset_str] .. "' and '" .. partname .. "'"
            end

            parts[partname] = offset
            mapblock_parts[offset_str] = partname
        end
    end

    -- parts higher than one mapblock: the mapblocks above must be inside the template and free of other parts
    local max_y = mapblock_pos2.y - mapblock_pos1.y
    for partname, offset in pairs(parts) do
        local height = mapblock_template.get_part_height(partname)
        if offset.y + height - 1 > max_y then
            return nil, "part '" .. partname .. "' in mapblock " .. core.pos_to_string(offset) .. " is " ..
                height .. " mapblocks high and exceeds the template height"
        end
        for y = 1, height - 1 do
            local above_str = core.pos_to_string(vector.add(offset, {x=0, y=y, z=0}))
            if mapblock_parts[above_str] then
                return nil, "mapblock " .. above_str .. " belongs to the " .. height .. " mapblocks high part '" ..
                    partname .. "' but has the part '" .. mapblock_parts[above_str] .. "'"
            end
        end
    end

    return parts
end

function mapblock_template.editor.save(editor_origin_pos, player)
    local save_button_pos = vector.add(editor_origin_pos, mapblock_template.editor.button_offsets.save)
    local meta = core.get_meta(save_button_pos)

    local mapblock_pos = core.string_to_pos(meta:get_string("origin_mapblock_pos"))
    local template_size = core.string_to_pos(meta:get_string("template_size"))
    local template_name = meta:get_string("template_name")

    local playername = player:get_player_name()
    local lock_key = core.pos_to_string(mapblock_pos)

    if mapblock_template.editor.operation_active[lock_key] then
        core.chat_send_player(playername, "Operation still in progress, please await completion first")
        return
    end

    -- manifest of the template as loaded, stored in the save button
    local manifest = core.parse_json(meta:get_string("manifest"))
    if type(manifest) ~= "table" then
        core.chat_send_player(playername, "Could not read template manifest, aborting save")
        return
    end

    local mapblock_pos1 = vector.add(mapblock_pos, 1)
    local mapblock_pos2 = vector.add(mapblock_pos1, vector.add(template_size, -1))

    -- template type and params
    local config, config_err = mapblock_template.editor.collect_config(mapblock_pos, template_size)
    if config == nil then
        core.chat_send_player(playername, "Invalid template config, aborting save: " .. config_err)
        return
    end
    local part_group
    if config then
        manifest.type = config.type
        manifest.params = config.params
        part_group = mapblock_template.get_template_types()[config.type].part_group
    else
        manifest.type = nil
        manifest.params = nil
    end

    -- index part markers
    local parts, parts_err = mapblock_template.editor.collect_parts(mapblock_pos1, mapblock_pos2, part_group)
    if not parts then
        core.chat_send_player(playername, "Invalid part annotations, aborting save: " .. parts_err)
        return
    end
    manifest.parts = parts
    manifest.placement = nil

    local zip_filename = mapblock_template.world_template_path .. "/" .. template_name .. ".zip"
    -- write to a temporary file first, a failed save must not corrupt the existing template
    local tmp_filename = zip_filename .. ".tmp"

    local options = {
        delay = 0,
        progress_callback = function(p)
            meta = core.get_meta(save_button_pos)
            meta:set_string("infotext", "Saving: " .. math.floor(p*100) .. "%")
        end
    }

    local f = io.open(tmp_filename, "wb")
    if not f then
        core.chat_send_player(playername, "Could not open '" .. tmp_filename .. "' for writing")
        return
    end
    local z = mtzip.zip(f)

    -- lock operations
    mapblock_template.editor.operation_active[lock_key] = true
    core.chat_send_player(playername, "Starting to save template '" .. template_name .. "'")

    local file_closed = false
    Promise.async(function(await)
        await(mapblock_lib.serialize_area_to_zip(z, mapblock_pos1, mapblock_pos2, options))

        z:add(mapblock_template.manifest_filename, core.write_json(manifest))
        z:close()
        f:close()
        file_closed = true

        -- replace the old template (atomic on posix)
        local ok, rename_err = os.rename(tmp_filename, zip_filename)
        if not ok then
            -- os.rename does not overwrite existing files on all platforms (windows)
            os.remove(zip_filename)
            ok, rename_err = os.rename(tmp_filename, zip_filename)
        end
        if not ok then
            error("could not move '" .. tmp_filename .. "' to '" .. zip_filename .. "': " .. tostring(rename_err), 0)
        end

        -- reload templates from world path
        mapblock_template.register_template_path(mapblock_template.world_template_path)

        core.chat_send_player(playername, "Template saved in '" .. zip_filename .. "'")
    end):catch(function(err)
        if not file_closed then
            f:close()
            os.remove(tmp_filename)
        end
        core.log("error", "[mapblock_template] saving template '" .. template_name .. "' failed: " .. tostring(err))
        core.chat_send_player(playername, "Saving template '" .. template_name .. "' failed: " .. tostring(err))
    end):finally(function()
        meta = core.get_meta(save_button_pos)
        meta:set_string("infotext", "Save")

        -- unlock operations
        mapblock_template.editor.operation_active[lock_key] = nil
    end)
end
