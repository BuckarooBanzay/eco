
Promise.register_chatcommand("template_edit", {
    params = "<template-name>",
    description = "Edit a template",
    privs = { [mapblock_template.priv] = true },
    func = function(name, params)
        local template = mapblock_template.get_template(params)
        if not template then
            return true, "Template '" .. params .. "' not found"
        end

        return mapblock_template.editor.setup(name, params, template)
    end
})

local function split(inputstr)
  local t = {}
  for str in string.gmatch(inputstr, "([^%s]+)") do
    table.insert(t, str)
  end
  return t
end

core.register_chatcommand("template_parts", {
    description = "Lists all part types",
    func = function(playername)
        core.chat_send_player(playername, "Place a '" .. mapblock_template.part_nodename .. "' node in a mapblock " ..
            "in the editor and right-click it to select one of the part types:")
        -- group -> sorted list of parts
        local grouped = {}
        local group_names = {}
        for _, part in pairs(mapblock_template.get_parts()) do
            if not grouped[part.group] then
                grouped[part.group] = {}
                table.insert(group_names, part.group)
            end
            table.insert(grouped[part.group], part)
        end
        table.sort(group_names)

        for _, group_name in ipairs(group_names) do
            local group = mapblock_template.get_part_groups()[group_name]
            core.chat_send_player(
                playername,
                core.colorize("#ffff00ff", group_name) ..
                (group.description and (": " .. group.description) or "")
            )
            local group_parts = grouped[group_name]
            table.sort(group_parts, function(a, b) return a.name < b.name end)
            for _, part in ipairs(group_parts) do
                core.chat_send_player(
                    playername,
                    "  * [" .. core.colorize("#00ffffff", part.name) .. "]" ..
                    (part.description and (" " .. part.description) or "") ..
                    (part.height > 1 and (" (" .. part.height .. " mapblocks high)") or "")
                )
            end
        end
    end
})

Promise.register_chatcommand("template_create", {
    params = "<template-name> <x-size> <y-size> <z-size>",
    description = "Create a template",
    privs = { [mapblock_template.priv] = true },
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

        local template, err = mapblock_template.create_new_template(template_name, size)
        if err then
            return true, "Create error: " .. err
        end

        -- start editor
        return mapblock_template.editor.setup(name, template_name, template)
    end
})


-- TODO: /template_remove <template-name>
