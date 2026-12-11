-- luacheck config for the whole game, run with `luacheck .` from the repository root
std = "min+minetest"

-- only lint the game's own mods, not the git submodules
include_files = { "mods/eco_*/**/*.lua" }

-- public api of the eco mods, listed explicitly so calls to missing functions are reported
local eco_api = {
	fields = {
		"register_template", "get_template", "get_templates"
	}
}

local eco_template = {
	fields = {
		"world_template_path", "register_template_path",
		"check_template_name", "create_template", "create_template_from_zip",
		"create_new_template",
		"register_part", "get_parts", "part_nodename",
		"register_part_group", "get_part_groups", "get_part_replacement",
		"register_template_type", "get_template_types", "parse_template_params"
	}
}

read_globals = {
	-- Luanti
	"core"
}

files["mods/eco_api"] = {
	globals = { "eco_api" }
}

files["mods/eco_template"] = {
	globals = { "eco_template" },
	read_globals = { eco_api = eco_api, "mapblock_lib", "mtt", "mtzip", "Promise" }
}

files["mods/eco_editor"] = {
	globals = { "eco_editor" },
	read_globals = { eco_api = eco_api, eco_template = eco_template, "mapblock_lib", "mtt", "Promise", "mtzip" }
}

files["mods/eco_mapgen"] = {
	globals = { "eco_mapgen" },
	read_globals = { eco_api = eco_api, eco_template = eco_template, "mapblock_lib", "Promise", "mtt" }
}

files["mods/eco_nodes"] = {
	globals = { "eco_nodes" },
	read_globals = { "stairsplus", "unifieddyes" }
}
