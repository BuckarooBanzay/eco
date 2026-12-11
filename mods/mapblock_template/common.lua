-- checks if the template name is valid
function mapblock_template.check_template_name(template_name)
    if string.match(template_name, "^[%w_]+$") then
        return true
    end
    return false, "Invalid characters in template name, allowed are: digits, letters and underscore"
end

-- creates a new template instance from the given path and filename (zip)
function mapblock_template.create_template_from_zip(path, filename)
    local template_name = string.sub(filename, 1, #filename - 4) -- ".zip"
    local name_valid, name_err = mapblock_template.check_template_name(template_name)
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

    local manifest_json = z:get(mapblock_template.manifest_filename)
    if not manifest_json then
        -- manifest name before the merge into mapblock_template
        manifest_json = z:get("eco.json")
    end
    f:close()
    if not manifest_json then
        return false, mapblock_template.manifest_filename .. " not found in '" .. zip_filename .. "'"
    end

    local manifest = core.parse_json(manifest_json)
    if type(manifest) ~= "table" then
        return false, "manifest not readable in '" .. zip_filename .. "'"
    end
    if not manifest.size then
        return false, "manifest has no size in '" .. zip_filename .. "'"
    end

    return mapblock_template.create_template(manifest, zip_filename)
end

-- creates an empty template with given size
function mapblock_template.create_new_template(template_name, size)
    local name_valid, name_err = mapblock_template.check_template_name(template_name)
    if not name_valid then
        return false, name_err
    end

    local manifest = {
        size = size,
        parts = {}
    }
    local zip_filename = mapblock_template.world_template_path .. "/" .. template_name .. ".zip"

    local template = mapblock_template.create_template(manifest, zip_filename)

    local _, err = template:validate()
    if err then
        return false, err
    end

    return template
end