-- luacheck config for the whole game, run with `luacheck .` from the repository root
std = "min+minetest"

-- only lint the game's own mods, not the git submodules
include_files = { "mods/eco_*/**/*.lua", "mods/mapblock_template/**/*.lua" }

-- public api of the template mod, listed explicitly so calls to missing functions are reported
local mapblock_template = {
	fields = {
		"priv", "check_priv",
		"register_template", "get_template", "get_templates",
		"world_template_path", "manifest_filename", "register_template_path",
		"check_template_name", "create_template", "create_template_from_zip",
		"create_new_template",
		"register_part", "get_parts", "get_part_height", "part_nodename",
		"register_part_group", "get_part_groups", "get_part_replacement",
		"register_template_type", "get_template_types", "parse_template_params",
		"register_on_place_part", "register_on_remove", "run_on_place_part", "remove_mapblock",
		"register_on_place_template", "run_on_place_template",
		"show_preview", "clear_preview"
	}
}

read_globals = {
	-- Luanti
	"core"
}

files["mods/mapblock_template"] = {
	globals = { "mapblock_template" },
	read_globals = { "mapblock_lib", "mtt", "mtzip", "Promise" }
}

files["mods/eco_map"] = {
	globals = { "eco_map" },
	read_globals = { mapblock_template = mapblock_template, "mapblock_lib", "mtt" }
}

files["mods/eco_mapgen"] = {
	globals = { "eco_mapgen" },
	read_globals = { mapblock_template = mapblock_template, "mapblock_lib", "Promise", "mtt" }
}

files["mods/eco_nodes"] = {
	globals = { "eco_nodes" },
	read_globals = { mapblock_template = mapblock_template, "stairsplus", "unifieddyes", "mtt" }
}
