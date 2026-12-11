mtt.register("mapblock_template privilege", function(callback)
    assert(core.registered_privileges[mapblock_template.priv])

    -- editing commands need the privilege, listing the parts does not
    for _, cmd in ipairs({"template_edit", "template_create"}) do
        local def = assert(core.registered_chatcommands[cmd])
        assert(def.privs and def.privs[mapblock_template.priv], cmd)
    end
    assert(not core.registered_chatcommands.template_parts.privs[mapblock_template.priv])

    -- no player
    assert(not mapblock_template.check_priv(nil))
    callback()
end)
