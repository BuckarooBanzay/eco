
function mapblock_template.register_template_path(path)
    assert(core.path_exists(path), "template-path exists: '" .. path .. "'")
    local count = 0
    local t_start = core.get_us_time()

    -- register all templates in path
    for _, filename in ipairs(core.get_dir_list(path, false)) do
        local is_zip = string.match(filename, "%.zip$")
        local valid_name = string.match(filename, "^[%w_]+%.zip$")
        if is_zip and not valid_name then
            -- don't fail hard on stray files, just skip them
            core.log("warning", "[mapblock_template] skipping template with invalid name: '" ..
                path .. "/" .. filename .. "'")
        elseif valid_name then
            count = count + 1
            local template, err = mapblock_template.create_template_from_zip(path, filename)
            if err then
                -- fail hard
                error("could not load template: '"..path.."/"..filename.."': " .. err)
            end

            local _
            _, err = template:validate()
            if err then
                -- fail hard
                error("could not validate template: '"..path.."/"..filename.."': " .. err)
            end

            local prefix = string.sub(filename, 1, #filename - 4) -- ".zip"
            mapblock_template.register_template(prefix, template)
        end
    end

    local t_end = core.get_us_time()
    print("[mapblock_template] loaded " .. count .. " templates from '" .. path .. "' in " .. (t_end-t_start) .. " us")

    return count
end

-- create and register global template path last (overrides any previously defined template)
core.register_on_mods_loaded(function()
    core.mkdir(mapblock_template.world_template_path)
    mapblock_template.register_template_path(mapblock_template.world_template_path)
end)
