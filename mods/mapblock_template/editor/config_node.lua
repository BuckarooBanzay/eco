--[[
Template type configuration

The config node can only be placed on the staging floor of the editor frame (part of the "editor" template),
right-clicking it allows to select the template type and its params (see mapblock_template.register_template_type).
On save the config node is read from the staging floor into `manifest.type` and `manifest.params`,
on setup it is placed on the staging floor if the template has a type.
--]]

local staging_nodename = "mapblock_template:staging_floor"
local config_nodename = "mapblock_template:config"
mapblock_template.editor.staging_nodename = staging_nodename
mapblock_template.editor.config_nodename = config_nodename

core.register_node(staging_nodename, {
    description = "Editor staging floor (template config node can be placed on top)",
    tiles = {"mapblock_template_base.png^[colorize:#00a0ff:120"},
    groups = { not_in_creative_inventory = 1 },
    light_source = 4
})

-- returns the sorted type names
local function get_sorted_type_names()
    local names = {}
    for name in pairs(mapblock_template.get_template_types()) do
        table.insert(names, name)
    end
    table.sort(names)
    return names
end

-- returns the stored type name ("" if unset) and params table
function mapblock_template.editor.get_config(meta)
    local json = meta:get_string("params")
    local params = json ~= "" and core.parse_json(json)
    if type(params) ~= "table" then
        params = {}
    end
    return meta:get_string("type"), params
end

local function update_infotext(meta)
    local typename = mapblock_template.editor.get_config(meta)
    local def = mapblock_template.get_template_types()[typename]
    local infotext
    if not def then
        infotext = "Template type: (unset), right-click to configure"
    else
        infotext = "Template type: " .. typename ..
            (def.description and (" (" .. def.description .. ")") or "") ..
            (def.part_group and ("\nAllowed part group: " .. def.part_group) or "")
    end
    meta:set_string("infotext", infotext)
end

-- stores the template type and params in the config node at the given position
function mapblock_template.editor.set_config(pos, typename, params)
    local meta = core.get_meta(pos)
    meta:set_string("type", typename or "")
    meta:set_string("params", core.write_json(params or {}))
    update_infotext(meta)
end

local function get_formspec(typename, values)
    local type_names = get_sorted_type_names()
    local selected = 1
    local items = {}
    for i, name in ipairs(type_names) do
        table.insert(items, core.formspec_escape(name))
        if name == typename then
            selected = i
        end
    end
    local def = mapblock_template.get_template_types()[type_names[selected]]
    local params = def and def.params or {}

    local height = 4.5 + #params * 1.3
    local fs = "formspec_version[4]" ..
        "size[10.75," .. height .. "]" ..
        "label[0.5,0.6;Template type:]" ..
        "dropdown[0.5,1;9.75,0.8;type;" .. table.concat(items, ",") .. ";" .. selected .. ";false]" ..
        "label[0.5,2.2;" .. core.formspec_escape(def and def.description or "") .. "]" ..
        "label[0.5,2.7;" .. core.formspec_escape(def and def.part_group and
            ("Allowed part group: " .. def.part_group) or "All part groups allowed") .. "]"

    for i, param in ipairs(params) do
        local value = values[param.name]
        fs = fs .. "field[0.5," .. (2.6 + i * 1.3) .. ";9.75,0.8;param_" .. param.name .. ";" ..
            core.formspec_escape(param.label) .. ";" ..
            core.formspec_escape(value ~= nil and tostring(value) or "") .. "]"
    end

    return fs ..
        "button_exit[6.5," .. (height - 1.2) .. ";2,0.8;save;Save]" ..
        "button_exit[8.65," .. (height - 1.2) .. ";1.6,0.8;cancel;Cancel]"
end

-- playername -> { pos = config node position, type = shown type }
local open_formspecs = {}

local function show_formspec(playername, pos, typename, values)
    if typename == "" or not mapblock_template.get_template_types()[typename] then
        typename = get_sorted_type_names()[1]
    end
    open_formspecs[playername] = { pos = pos, type = typename }
    core.show_formspec(playername, config_nodename, get_formspec(typename, values or {}))
end

core.register_node(config_nodename, {
    description = "Template config (place on the editor staging floor, right-click to configure)",
    tiles = {mapblock_template.editor.button_base_texture .. "^mapblock_template_configure_mapgen.png"},
    groups = { cracky = 3 },
    light_source = 10,
    on_construct = function(pos)
        update_infotext(core.get_meta(pos))
    end,
    on_place = function(itemstack, placer, pointed_thing)
        if pointed_thing.type ~= "node" then
            return itemstack
        end

        -- keep right-click working on pointed nodes (for example another config node)
        local under_node = core.get_node(pointed_thing.under)
        local under_def = core.registered_nodes[under_node.name]
        local sneaking = placer and placer:get_player_control().sneak
        if under_def and under_def.on_rightclick and not sneaking then
            return under_def.on_rightclick(pointed_thing.under, under_node, placer, itemstack, pointed_thing)
        end

        if under_node.name ~= staging_nodename or pointed_thing.above.y ~= pointed_thing.under.y + 1 then
            if placer and placer:is_player() then
                core.chat_send_player(placer:get_player_name(),
                    "The template config node can only be placed on top of the editor staging floor")
            end
            return itemstack
        end

        return core.item_place_node(itemstack, placer, pointed_thing)
    end,
    on_rightclick = function(pos, _, player)
        if not mapblock_template.check_priv(player) then
            return
        end
        local playername = player:get_player_name()
        local typename, params = mapblock_template.editor.get_config(core.get_meta(pos))
        show_formspec(playername, pos, typename, params)
    end
})

core.register_on_player_receive_fields(function(player, formname, fields)
    if formname ~= config_nodename then
        return
    end

    local playername = player:get_player_name()
    local state = open_formspecs[playername]
    if fields.quit then
        open_formspecs[playername] = nil
    end

    if not state then
        return true
    end

    if not fields.save then
        -- type selection changed: show the params of the new type
        if not fields.quit and fields.type and fields.type ~= state.type and
                mapblock_template.get_template_types()[fields.type] then
            show_formspec(playername, state.pos, fields.type)
        end
        return true
    end

    -- the privilege could have been revoked in the meantime
    if not mapblock_template.check_priv(player) then
        return true
    end

    if core.get_node(state.pos).name ~= config_nodename then
        core.chat_send_player(playername, "Template config node was removed")
        return true
    end

    -- the type dropdown could have been changed without re-render, use the submitted one
    local typename = fields.type
    local def = mapblock_template.get_template_types()[typename or ""]
    if not def then
        core.chat_send_player(playername, "Unknown template type: '" .. tostring(typename) .. "'")
        return true
    end

    local raw = {}
    if typename == state.type then
        for _, param in ipairs(def.params) do
            raw[param.name] = fields["param_" .. param.name]
        end
    end

    local params, err = mapblock_template.parse_template_params(typename, raw)
    if not params then
        core.chat_send_player(playername, "Invalid template params: " .. err)
        return true
    end

    mapblock_template.editor.set_config(state.pos, typename, params)
    core.chat_send_player(playername, "Template config updated, save the template to persist it")
    return true
end)

core.register_on_leaveplayer(function(player)
    open_formspecs[player:get_player_name()] = nil
end)
