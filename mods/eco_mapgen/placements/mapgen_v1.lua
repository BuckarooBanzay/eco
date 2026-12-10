
--[[
Basic mapgen type

* Size: x=4, y=1, z=2
  * `(0,0,0)` = full block
  * `(1,0,0)` = inner slope
  * `(2,0,0)` = slope
  * `(3,0,0)` = outer slope

  *  (0,0,1) = underground block
  *  (1,0,1) = water block
--]]

local part_mapping = {
    surface = {x=0, y=0, z=0},
    slope_inner = {x=1, y=0, z=0},
    slope = {x=2, y=0, z=0},
    slope_outer = {x=3, y=0, z=0},

    underground = {x=0, y=0, z=1},
    water = {x=1, y=0, z=1},
}

eco_api.register_placement("mapgen_v1", {
    description = "Mapgen placement v1",
    check_size = function(size)
        return size.x == 4 and size.y == 1 and size.z == 2
    end,
    get_configuration = function(manifest)
        return {
            temperature = {
                name = "Temperature",
                category = "Mapgen",
                type = "number",
                value = manifest.mapgen_temperature or 0,
                set = function(v)
                    manifest.mapgen_temperature = v
                end
            },
            humidity = {
                name = "Humidity",
                category = "Mapgen",
                type = "number",
                value = manifest.mapgen_humidity or 0,
                set = function(v)
                    manifest.mapgen_humidity = v
                end
            },
            min_y = {
                name = "Min y (mapblocks)",
                category = "Mapgen",
                type = "number",
                value = manifest.mapgen_min_y,
                set = function(v)
                    manifest.mapgen_min_y = v
                end
            },
            max_y = {
                name = "Max y (mapblocks)",
                category = "Mapgen",
                type = "number",
                value = manifest.mapgen_max_y,
                set = function(v)
                    manifest.mapgen_max_y = v
                end
            }
        }
    end,
    place = function(template, mapblock_pos, options)
        assert(options)
        assert(options.partname)
        assert(options.rotation)
        assert(mapblock_pos)

        local cache_key = options.partname .. "/" .. options.rotation
        template._cache = template._cache or {}
        local cache_entry = template._cache[cache_key]
        if not cache_entry then
            -- create cache entry: { fn = deserialize-function } or { err = error-message }
            local catalog, err = mapblock_lib.get_catalog(template.zip_filename)
            local catalog_pos = part_mapping[options.partname]
            local fn
            if not catalog then
                err = "Error reading zip catalog: " .. tostring(err)
            elseif not catalog_pos then
                err = "Unknown part: '" .. options.partname .. "'"
            else
                fn, err = catalog:prepare(catalog_pos, {
                    transform = {
                        rotate = {
                            angle = options.rotation,
                            axis = "y",
                            disable_orientation = template.manifest.disable_orientation
                        }
                    }
                })
                if not fn then
                    err = "Error preparing part '" .. cache_key .. "': " .. tostring(err)
                end
            end

            if fn then
                cache_entry = { fn = fn }
            else
                -- cache the error too, to log it only once instead of once per mapblock
                err = "[eco_mapgen] template '" .. template.zip_filename .. "': " .. err
                core.log("error", err)
                cache_entry = { err = err }
            end
            template._cache[cache_key] = cache_entry
        end

        if cache_entry.err then
            return Promise.reject(cache_entry.err)
        end

        cache_entry.fn(mapblock_pos)
        return Promise.resolve()
    end,
    remove = function(_, mapblock_pos)
        mapblock_lib.clear_mapblock(mapblock_pos)
    end
})
