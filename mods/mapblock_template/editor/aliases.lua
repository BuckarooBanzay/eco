-- node names before the merge of eco_editor into mapblock_template
core.register_alias("eco_editor:staging_floor", mapblock_template.editor.staging_nodename)
core.register_alias("eco_editor:template_config", mapblock_template.editor.config_nodename)
core.register_alias("eco_editor:button_exit", "mapblock_template:button_exit")
core.register_alias("eco_editor:button_save", "mapblock_template:button_save")
core.register_alias("eco_editor:button_toggle_light", "mapblock_template:button_toggle_light")

-- removed buttons (the mapgen button has been replaced by the config node)
core.register_alias("eco_editor:button_configure_mapgen", "air")
core.register_alias("eco_editor:button_configure", "air")
