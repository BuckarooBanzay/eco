local Template = {}
local Template_mt = { __index = Template }

-- part markers are replaced with air on placement
local replace = { [eco_template.part_nodename] = "air" }

-- removes the metadata of replaced part markers
local function on_metadata(_, content_id, meta)
    if content_id == core.CONTENT_AIR then
        meta:from_table(nil)
    end
end

-- place the whole template in-world, part markers are replaced with air
function Template:place(mapblock_pos)
    local catalog, err = mapblock_lib.get_catalog(self.zip_filename)
    if not catalog then
        return Promise.reject("Error reading zip catalog: " .. tostring(err))
    end

    return Promise.async(function(await)
        await(catalog:deserialize_all(mapblock_pos, {
            mapblock_options = function()
                return { transform = { replace = replace }, on_metadata = on_metadata }
            end
        }))
        return {
            size = catalog:get_size()
        }
    end)
end

-- returns the mapblock offset of the given part or nil if not annotated
function Template:get_part_pos(partname)
    return self.manifest.parts and self.manifest.parts[partname]
end

function Template:has_part(partname)
    return self:get_part_pos(partname) ~= nil
end

-- place a single annotated part of the template, part markers are replaced with air
-- options: { rotation = 0|90|180|270 }
function Template:place_part(partname, mapblock_pos, options)
    assert(partname)
    assert(mapblock_pos)
    local rotation = options and options.rotation or 0

    local cache_key = partname .. "/" .. rotation
    self._cache = self._cache or {}
    local cache_entry = self._cache[cache_key]
    if not cache_entry then
        -- create cache entry: { fn = deserialize-function } or { err = error-message }
        local catalog, err = mapblock_lib.get_catalog(self.zip_filename)
        local catalog_pos = self:get_part_pos(partname)
        local fn
        if not catalog then
            err = "Error reading zip catalog: " .. tostring(err)
        elseif not catalog_pos then
            err = "Part not annotated: '" .. partname .. "'"
        else
            fn, err = catalog:prepare(catalog_pos, {
                on_metadata = on_metadata,
                transform = {
                    replace = replace,
                    rotate = {
                        angle = rotation,
                        axis = "y",
                        disable_orientation = self.manifest.disable_orientation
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
            -- cache the error too, to log it only once instead of once per placement
            err = "[eco_template] template '" .. self.zip_filename .. "': " .. err
            core.log("error", err)
            cache_entry = { err = err }
        end
        self._cache[cache_key] = cache_entry
    end

    if cache_entry.err then
        return Promise.reject(cache_entry.err)
    end

    cache_entry.fn(mapblock_pos)
    return Promise.resolve()
end

-- validate size and part annotations
function Template:validate()
    local size = self.manifest.size
    for _, axis in ipairs({"x","y","z"}) do
        if type(size[axis]) ~= "number" or size[axis] < 1 then
            return false, "invalid size on axis '" .. axis .. "'"
        end
    end

    for partname, pos in pairs(self.manifest.parts or {}) do
        for _, axis in ipairs({"x","y","z"}) do
            local v = pos[axis]
            if type(v) ~= "number" or v < 0 or v >= size[axis] then
                return false, "part '" .. partname .. "' out of template bounds"
            end
        end
    end
    return true
end

-- creates a new template instance from the given manifest and zip-filename
function eco_template.create_template(manifest, zip_filename)
    local self = {
        manifest = manifest,
        zip_filename = zip_filename
    }
    return setmetatable(self, Template_mt)
end
