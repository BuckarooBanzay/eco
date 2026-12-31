--[[
Template types

A template can have a type (stored in `manifest.type`) with type-specific params (`manifest.params`).
The type defines the available params and optionally the part group the template's parts must belong to.
In the editor the type is configured with the config node in the staging area (see editor/config_node.lua).

Example:
mapblock_template.register_template_type("mapgen_v1", {
    description = "mapgen terrain",
    part_group = "mapgen",
    params = {
        { name = "temperature", label = "Temperature (0-100)", type = "integer", min = 0, max = 100 }
    },
    validate = function(params) return true end -- optional, returns nil and an error if invalid
})
--]]

-- name -> def
local template_types = {}

local param_types = { integer = true, string = true }

function mapblock_template.register_template_type(name, def)
    assert(type(name) == "string" and string.match(name, "^[%w_%-]+$"),
        "invalid template type name: '" .. tostring(name) .. "'")
    assert(not template_types[name], "template type already registered: '" .. name .. "'")
    def = def or {}
    if def.part_group then
        assert(mapblock_template.get_part_groups()[def.part_group],
            "unknown part group '" .. tostring(def.part_group) .. "' for template type '" .. name .. "'")
    end

    local params = {}
    for _, param in ipairs(def.params or {}) do
        assert(type(param.name) == "string" and string.match(param.name, "^[%w_]+$"),
            "invalid param name in template type '" .. name .. "'")
        local param_type = param.type or "integer"
        assert(param_types[param_type], "invalid param type '" .. tostring(param_type) .. "'")
        table.insert(params, {
            name = param.name,
            label = param.label or param.name,
            type = param_type,
            min = param.min,
            max = param.max
        })
    end

    template_types[name] = {
        name = name,
        description = def.description,
        part_group = def.part_group,
        params = params,
        validate = def.validate
    }
end

function mapblock_template.get_template_types()
    return template_types
end

-- parses and validates the raw param values (param-name -> string|number|nil, for example formspec fields)
-- returns a param-name -> value table or nil and an error message
function mapblock_template.parse_template_params(typename, raw)
    local def = template_types[typename]
    if not def then
        return nil, "unknown template type: '" .. tostring(typename) .. "'"
    end
    raw = raw or {}

    local values = {}
    for _, param in ipairs(def.params) do
        local str = raw[param.name]
        str = str ~= nil and tostring(str):trim() or ""
        if str ~= "" then
            if param.type == "integer" then
                local v = tonumber(str)
                if not v or v ~= math.floor(v) then
                    return nil, param.label .. ": not an integer: '" .. str .. "'"
                end
                if (param.min and v < param.min) or (param.max and v > param.max) then
                    return nil, param.label .. ": out of range: " .. v
                end
                values[param.name] = v
            else
                values[param.name] = str
            end
        end
    end

    if def.validate then
        local ok, err = def.validate(values)
        if not ok then
            return nil, err or "invalid params"
        end
    end

    return values
end
