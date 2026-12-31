-- privilege to create and edit templates, configure part markers and the template config
local priv = "template_edit"
mapblock_template.priv = priv

core.register_privilege(priv, {
    description = "Can create and edit templates",
    give_to_singleplayer = true,
    give_to_admin = true
})

-- returns true if the player can edit templates, otherwise tells the player and returns false
function mapblock_template.check_priv(player)
    local playername = player and player:get_player_name()
    if not playername or playername == "" then
        return false
    end
    if core.check_player_privs(playername, priv) then
        return true
    end
    core.chat_send_player(playername, "Missing privilege: " .. priv)
    return false
end
