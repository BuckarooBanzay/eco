
-- mapgen params, stored in the template manifest
local params = {
    { name = "temperature", key = "mapgen_temperature", label = "Temperature (0-100)", min = 0, max = 100 },
    { name = "humidity", key = "mapgen_humidity", label = "Humidity (0-100)", min = 0, max = 100 },
    { name = "min_y", key = "mapgen_min_y", label = "Min y (mapblocks, empty: unlimited)" },
    { name = "max_y", key = "mapgen_max_y", label = "Max y (mapblocks, empty: unlimited)" }
}

-- the manifest lives in the meta of the "configure placement" button, the save button reads it from there
local function get_manifest_meta(pos)
    local meta = core.get_meta(pos)
    local editor_origin_pos = core.string_to_pos(meta:get_string("editor_origin_pos"))
    if not editor_origin_pos then
        return
    end
    return core.get_meta(vector.add(editor_origin_pos, eco_editor.button_offsets.configure_placement))
end

-- parses and validates the submitted fields, returns a param-name -> number|nil table or nil and an error
local function parse_fields(fields)
    local values = {}
    for _, param in ipairs(params) do
        local str = (fields[param.name] or ""):trim()
        if str ~= "" then
            local v = tonumber(str)
            if not v or v ~= math.floor(v) then
                return nil, param.label .. ": not an integer: '" .. str .. "'"
            end
            if (param.min and v < param.min) or (param.max and v > param.max) then
                return nil, param.label .. ": out of range: " .. v
            end
            values[param.name] = v
        end
    end

    if values.min_y and values.max_y and values.min_y > values.max_y then
        return nil, "Min y must be less or equal than max y"
    end

    return values
end

core.register_node("eco_editor:button_configure_mapgen", {
    tiles = {eco_editor.button_base_texture .. "^eco_editor_configure_mapgen.png"},
    groups = { not_in_creative_inventory = 1 },
    light_source = 10,
    on_construct = function(pos)
        local meta = core.get_meta(pos)
        meta:set_string("infotext", "Configure mapgen params")
    end,
    on_punch = Promise.asyncify(function(await, pos, _, player)
        local playername = player:get_player_name()
        local manifest_meta = get_manifest_meta(pos)
        local manifest = manifest_meta and core.parse_json(manifest_meta:get_string("manifest"))
        if type(manifest) ~= "table" then
            core.chat_send_player(playername, "Could not read template manifest")
            return
        end

        local fs = eco_editor.ui.formspec(10,11) ..
            eco_editor.ui.label(0.5,0.5,"Configure mapgen params:")

        for i, param in ipairs(params) do
            local value = manifest[param.key]
            fs = fs .. eco_editor.ui.field(0.5, 1.5*i, 9, 0.8, param.name, param.label,
                value and tostring(value) or "")
        end

        fs = fs ..
            eco_editor.ui.button_exit(6,10,1.8,0.8,"save","Save") ..
            eco_editor.ui.button_exit(8,10,1.8,0.8,"exit","Exit")

        local fields = await(Promise.formspec(playername, fs))
        if not fields.save and not fields.key_enter then
            -- closed with "exit" or escape: discard changes
            return
        end

        local values, err = parse_fields(fields)
        if not values then
            core.chat_send_player(playername, "Invalid mapgen params: " .. err)
            return
        end

        -- re-read the manifest, it could have been changed while the formspec was open
        manifest = core.parse_json(manifest_meta:get_string("manifest"))
        if type(manifest) ~= "table" then
            core.chat_send_player(playername, "Could not read template manifest")
            return
        end

        for _, param in ipairs(params) do
            manifest[param.key] = values[param.name]
        end
        manifest_meta:set_string("manifest", core.write_json(manifest))
        core.chat_send_player(playername, "Mapgen params updated, save the template to persist them")
    end)
})
