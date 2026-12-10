-- checks if the template name is valid
function eco_template.check_template_name(template_name)
    if string.match(template_name, "^[%w_]+$") then
        return true
    end
    return false, "Invalid characters in template name, allowed are: digits, letters and underscore"
end

-- creates a new template instance from the given path and filename (zip)
function eco_template.create_template_from_zip(path, filename)
    local template_name = string.sub(filename, 1, #filename - 4) -- ".zip"
    local name_valid, name_err = eco_template.check_template_name(template_name)
    if not name_valid then
        return false, name_err
    end

    local zip_filename = path .. "/" .. filename

    local f = io.open(zip_filename, "rb")
    if not f then
        return false, "could not open '" .. zip_filename .. "'"
    end

    local z, zip_err = mtzip.unzip(f)
    if not z then
        f:close()
        return false, "could not read zip '" .. zip_filename .. "': " .. tostring(zip_err)
    end

    local eco_json_file = z:get("eco.json")
    f:close()
    if not eco_json_file then
        return false, "eco.json not found in '" .. zip_filename .. "'"
    end

    local manifest = core.parse_json(eco_json_file)
    if type(manifest) ~= "table" then
        return false, "manifest not readable in '" .. zip_filename .. "'"
    end
    if not manifest.size then
        return false, "manifest has no size in '" .. zip_filename .. "'"
    end
    if not manifest.placement or not eco_api.get_placement(manifest.placement) then
        return false, "unknown placement '" .. tostring(manifest.placement) .. "' in '" .. zip_filename .. "'"
    end

    return eco_template.create_template(manifest, zip_filename)
end

-- creates an empty template with given size and placement
function eco_template.create_new_template(template_name, size, placement_name)
    local name_valid, name_err = eco_template.check_template_name(template_name)
    if not name_valid then
        return false, name_err
    end

    local manifest = {
        placement = placement_name,
        size = size
    }
    local zip_filename = eco_template.world_template_path .. "/" .. template_name .. ".zip"

    local template = eco_template.create_template(manifest, zip_filename)

    local _, err = template:validate()
    if err then
        return false, err
    end

    return template
end

-- global template configuration options
function eco_template.get_common_configuration(manifest)
    return {
        disable_orientation = {
            name = "Disable node orientation",
            category = "General",
            type = "items",
            value = manifest.disable_orientation,
            set = function(v)
                manifest.disable_orientation = v
            end
        },
        placement_type = {
            name = "Placement type",
            category = "General",
            type = "placement_type",
            value = manifest.placement,
            set = function(v)
                manifest.placement = v
            end
        }
    }
end