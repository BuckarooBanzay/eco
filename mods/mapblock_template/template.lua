local Template = {}
local Template_mt = { __index = Template }

-- part markers are replaced with air on placement (mapblock_lib also matches aliased legacy names)
local replace = { [mapblock_template.part_nodename] = "air" }

-- returns a metadata callback that removes the metadata of replaced part markers and places their
-- replacement node if configured, rotated by the given angle around the y-axis like the rest of the part
-- (air nodes never get metadata serialized, so metadata on air is always a replaced marker)
local function create_on_metadata(rotation, disable_orientation)
    return function(pos, content_id, meta)
        if content_id ~= core.CONTENT_AIR then
            return
        end
        local replacement = mapblock_template.get_part_replacement(meta)
        meta:from_table(nil)
        if replacement then
            local param2 = 0
            if not (disable_orientation and disable_orientation[replacement]) then
                param2 = mapblock_lib.rotate_param2(replacement, param2, rotation) or param2
            end
            core.set_node(pos, { name = replacement, param2 = param2 })
        end
    end
end

local on_metadata_unrotated = create_on_metadata(0)

-- place the whole template in-world, part markers are replaced with air or their replacement node
function Template:place(mapblock_pos)
    local catalog, err = mapblock_lib.get_catalog(self.zip_filename)
    if not catalog then
        return Promise.reject("Error reading zip catalog: " .. tostring(err))
    end

    return Promise.async(function(await)
        await(catalog:deserialize_all(mapblock_pos, {
            mapblock_options = function()
                return { transform = { replace = replace }, on_metadata = on_metadata_unrotated }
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

-- returns the template type name or nil if untyped
function Template:get_type()
    return self.manifest.type
end

-- returns the type-specific params (param-name -> value)
function Template:get_params()
    return self.manifest.params or {}
end

-- place a single annotated part of the template, part markers are replaced with air or their replacement node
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
                on_metadata = create_on_metadata(rotation, self.manifest.disable_orientation),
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
            err = "[mapblock_template] template '" .. self.zip_filename .. "': " .. err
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

    if self.manifest.type ~= nil and type(self.manifest.type) ~= "string" then
        return false, "invalid template type"
    end
    if self.manifest.params ~= nil and type(self.manifest.params) ~= "table" then
        return false, "invalid template params"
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
function mapblock_template.create_template(manifest, zip_filename)
    local self = {
        manifest = manifest,
        zip_filename = zip_filename
    }
    return setmetatable(self, Template_mt)
end
