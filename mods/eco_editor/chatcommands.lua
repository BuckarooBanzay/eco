
Promise.register_chatcommand("eco_edit", {
    params = "<template-name>",
    description = "Edit a template",
    func = function(name, params)
        local template = eco_api.get_template(params)
        if not template then
            return true, "Template '" .. params .. "' not found"
        end

        return eco_editor.setup(name, params, template)
    end
})

local function split(inputstr)
  local t = {}
  for str in string.gmatch(inputstr, "([^%s]+)") do
    table.insert(t, str)
  end
  return t
end

core.register_chatcommand("eco_parts", {
    description = "Lists all part types",
    func = function(playername)
        core.chat_send_player(playername, "Place a '" .. eco_template.part_nodename .. "' node in a mapblock " ..
            "in the editor and right-click it to select one of the part types:")
        local names = {}
        for name in pairs(eco_template.get_parts()) do
            table.insert(names, name)
        end
        table.sort(names)
        for _, name in ipairs(names) do
            local part = eco_template.get_parts()[name]
            core.chat_send_player(
                playername,
                "* [" .. core.colorize("#00ffffff", name) .. "]" ..
                (part.description and (" " .. part.description) or "")
            )
        end
    end
})

Promise.register_chatcommand("eco_create", {
    params = "<template-name> <x-size> <y-size> <z-size>",
    description = "Create a template",
    func = function(name, params)
        local parts = split(params)
        if #parts ~= 4 then
            return true, "Invalid parameter count"
        end

        local template_name = parts[1]
        local size = {
            x = tonumber(parts[2]),
            y = tonumber(parts[3]),
            z = tonumber(parts[4])
        }

        for _, axis in ipairs({"x","y","z"}) do
            local v = size[axis]
            if not v then
                return true, "Axis '"..axis.."' is not defined"
            end
            if v < 1 then
                return true, "Axis '"..axis.."' should be greater or equal 1"
            end
            if v > 20 then
                return true, "Axis '"..axis.."' should be less than 20"
            end
        end

        local template, err = eco_template.create_new_template(template_name, size)
        if err then
            return true, "Create error: " .. err
        end

        -- start editor
        return eco_editor.setup(name, template_name, template)
    end
})


-- TODO: /eco_remove <template-name>
