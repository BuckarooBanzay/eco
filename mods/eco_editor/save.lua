
function eco_editor.save(editor_origin_pos, player)
    local save_button_pos = vector.add(editor_origin_pos, eco_editor.button_offsets.save)
    local meta = core.get_meta(save_button_pos)

    local mapblock_pos = core.string_to_pos(meta:get_string("origin_mapblock_pos"))
    local template_size = core.string_to_pos(meta:get_string("template_size"))
    local template_name = meta:get_string("template_name")
    --local placement_name = meta:get_string("placement_name")

    local playername = player:get_player_name()
    local lock_key = core.pos_to_string(mapblock_pos)

    if eco_editor.operation_active[lock_key] then
        core.chat_send_player(playername, "Operation still in progress, please await completion first")
        return
    end

    local button_pos = vector.add(editor_origin_pos, eco_editor.button_offsets.configure_placement)
    local button_meta = core.get_meta(button_pos)
    local eco_manifest = core.parse_json(button_meta:get_string("manifest"))
    if type(eco_manifest) ~= "table" then
        core.chat_send_player(playername, "Could not read template manifest, aborting save")
        return
    end

    --[[
    -- save rotation config
    eco_manifest.disable_rotation = nil
    eco_manifest.disable_orientation = {}
    local rotation_meta = core.get_meta(vector.add(editor_origin_pos, eco_editor.button_offsets.configure_rotation))
    local rotation_inv = rotation_meta:get_inventory()
    for _, item in ipairs(rotation_inv:get_list("disable_orientation")) do
        if not item:is_empty() then
            eco_manifest.disable_orientation[item:get_name()] = true
        end
    end
    --]]

    local zip_filename = eco_template.world_template_path .. "/" .. template_name .. ".zip"
    -- write to a temporary file first, a failed save must not corrupt the existing template
    local tmp_filename = zip_filename .. ".tmp"

    local mapblock_pos1 = vector.add(mapblock_pos, 1)
    local mapblock_pos2 = vector.add(mapblock_pos1, vector.add(template_size, -1))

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
    eco_editor.operation_active[lock_key] = true
    core.chat_send_player(playername, "Starting to save template '" .. template_name .. "'")

    local file_closed = false
    Promise.async(function(await)
        await(mapblock_lib.serialize_area_to_zip(z, mapblock_pos1, mapblock_pos2, options))

        z:add("eco.json", core.write_json(eco_manifest))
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
        eco_template.register_template_path(eco_template.world_template_path)

        core.chat_send_player(playername, "Template saved in '" .. zip_filename .. "'")
    end):catch(function(err)
        if not file_closed then
            f:close()
            os.remove(tmp_filename)
        end
        core.log("error", "[eco_editor] saving template '" .. template_name .. "' failed: " .. tostring(err))
        core.chat_send_player(playername, "Saving template '" .. template_name .. "' failed: " .. tostring(err))
    end):finally(function()
        meta = core.get_meta(save_button_pos)
        meta:set_string("infotext", "Save")

        -- unlock operations
        eco_editor.operation_active[lock_key] = nil
    end)
end
