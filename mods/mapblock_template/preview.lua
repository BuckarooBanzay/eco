-- area preview with a cube entity (ported from the pick_and_place mod)

local entity_name = "mapblock_template:display"

-- id -> true
local active_entities = {}

core.register_entity(entity_name, {
    initial_properties = {
        physical = false,
        static_save = false,
        collisionbox = {0, 0, 0, 0, 0, 0},
        visual = "cube",
        backface_culling = false,
        visual_size = {x=1, y=1, z=1},
        glow = 10
    },
    on_step = function(self)
        if not active_entities[self.id] then
            -- not valid anymore
            self.object:remove()
        end
    end
})

-- playername -> key
local active_preview = {}

-- shows a preview cube from pos1 to pos2 (node positions, inclusive) to the given player
function mapblock_template.show_preview(playername, texture, color, pos1, pos2, text)
    pos2 = pos2 or pos1
    texture = texture .. "^[colorize:" .. color

    pos1, pos2 = mapblock_lib.sort_pos(pos1, pos2)

    -- the player name keeps the keys of players previewing the same area apart
    local key = playername .. "/" ..
        core.pos_to_string(pos1) .. "/" ..
        core.pos_to_string(pos2) .. "/" ..
        texture .. "/" ..
        (text or "")

    if active_preview[playername] == key then
        -- already active on the same region
        return
    end
    -- clear previous entity
    mapblock_template.clear_preview(playername)

    local origin = vector.divide(vector.add(pos1, pos2), 2)
    local ent = core.add_entity(origin, entity_name)
    if not ent then
        return
    end
    active_preview[playername] = key
    active_entities[key] = true
    ent:get_luaentity().id = key

    ent:set_properties({
        visual_size = vector.add(vector.subtract(pos2, pos1), 1),
        nametag = text,
        textures = { texture, texture, texture, texture, texture, texture }
    })
end

function mapblock_template.clear_preview(playername)
    local key = active_preview[playername]
    if key then
        active_entities[key] = nil
        active_preview[playername] = nil
    end
end

core.register_on_leaveplayer(function(player)
    mapblock_template.clear_preview(player:get_player_name())
end)
