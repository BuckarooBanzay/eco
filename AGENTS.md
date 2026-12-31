# AGENTS.md

Notes for AI coding agents working in this repository.

## Project

`eco` is a **Luanti (formerly Minetest) game** — an economy/building game, a WIP
proof-of-concept Simutrans/SimCity clone. The repository *is* the game directory that
Luanti loads (`game.conf`, `mods/`, `menu/`, `settingtypes.txt`). Everything is Lua,
there is no build step.

## Repo layout

Owned mods (developed here, linted and tested by CI):

| Mod | Purpose |
|---|---|
| `mods/mapblock_template` | Core system: templates are zip files of serialized mapblocks with a `template.json` manifest; part markers, part groups, template types + params, in-world editor, part palette tool, placement hooks, previews |
| `mods/eco_nodes` | Game nodes (stone, wood, glass, baked clay, plants, liquids) + example template zips (house, street) |
| `mods/eco_mapgen` | Singlenode mapgen: perlin-noise height/temperature/humidity, selects the best `mapgen_v1` template per mapblock and places its parts (surface, slopes, underground, water) |
| `mods/eco_map` | Position-dependent data storage tracking placed parts/templates per mapblock, plus the `/map_inspector` tool |

Everything else under `mods/` is a **git submodule** (third-party: `mapblock_lib`,
`mtzip`, `promise`, `wield_events`, `isogen`, `vizlib`, `moreblocks`, `unifieddyes`,
`player_api`). Never edit files inside submodules — such changes belong upstream; work
around problems in the owned mods instead.

## Commands

```sh
git submodule update --init --recursive   # once after clone (CI checks out submodules too)

luacheck .        # lint from repo root; .luacheckrc limits it to the owned mods
./luacheck.sh    # alternative: lints each owned mod with its own .luacheckrc

docker compose up mtt    # run the test suite (headless Luanti + mtt in docker)
```

CI (`.github/workflows/`) runs luacheck plus mtt with `test_mode: game`,
`mapgen: singlenode`, filter `mapblock_template,eco_map,eco_mapgen,eco_nodes`.

To play/edit by hand: install this directory as a Luanti game, create a world with the
**singlenode** mapgen (`game.conf` allows only that — all terrain comes from
`eco_mapgen`). Enable `eco_edit_mode` (see `settingtypes.txt`) to break any node with the
hand.

In-game (requires the `template_edit` privilege): `/template_create <name> <x> <y> <z>`,
`/template_edit <name>`, `/template_parts`, `/template_tool` (part palette tool),
`/map_inspector` (data storage inspector).

## How the mods fit together

```
mapblock_lib (submodule: serialize/deserialize, zip catalogs, transforms, data storage)
        ▲
mapblock_template  ← mtzip, promise, wield_events (submodules)
        ▲                    ▲
   eco_nodes            eco_mapgen   (mapgen calls template:place_part)
        ▲                   ▲
        └────── eco_map ────┘        (hooks track placed parts/templates)
```

### Key concepts

* **Mapblocks**: all game logic works in mapblock coordinates (16×16×16 nodes), not
  node positions. `mapblock_lib.get_mapblock` / `get_mapblock_bounds_from_mapblock`
  convert between the two.
* **Templates**: zip files containing a `template.json` manifest (`size` in mapblocks,
  `parts` = part-name → mapblock offset, optional `type`, `params`,
  `disable_orientation`; the legacy manifest name `eco.json` is still accepted) plus the
  serialized mapblocks. Each mod registers its `templates/` dir via
  `mapblock_template.register_template_path()`; the world's `templates/` dir is scanned
  last and overrides built-in templates. Templates are binary artifacts — create/edit
  them with the in-game editor, never generate zips by hand.
* **Parts**: named annotations of individual template mapblocks, made by placing a
  `mapblock_template:part` marker node (right-click to choose group/part, optional
  replacement-node slot). Parts are registered by code (`register_part`,
  `register_part_group`), are globally unique and can span several mapblocks vertically
  (`height`). Placement: `Template:place_part(name, mapblock_pos, {rotation})` and
  `Template:place(mapblock_pos)` (whole template, always unrotated).
* **Template types**: `mapgen_v1`, `street_v1`, `plain` — carry typed params (integer
  with min/max, string) parsed by `mapblock_template.parse_template_params`; a type may
  restrict parts to one part group.
* **Hooks**: `register_on_place_part`, `register_on_place_template`,
  `register_on_remove` — `eco_map` uses them to store `{type, part|template, rotation,
  size}` per mapblock in a mod-storage-backed, position-indexed store
  (`mapblock_lib.create_data_storage`): the origin mapblock holds the data, all other
  covered mapblocks link to it.
* **Mapgen**: `eco_mapgen/on_generated.lua` computes height/temperature/humidity per
  mapblock from perlin noise, picks the `mapgen_v1` template with the closest param
  scores (fallback for unconfigured params), and derives the part from the neighbor
  height map (surface, 4× slope, 4× slope_outer, 4× slope_inner, underground, water with
  rotation). Constants: y-range −5..10, water level 0.
* **Editor**: `/template_edit` stages a copy of the template in-world (frame from
  `mods/mapblock_template/templates/editor.zip`), with floating buttons (save/exit/light)
  and a config node in the staging-area corners for type + params.

## Code conventions

* Each mod exposes one global namespace table (`mapblock_template`, `eco_map`,
  `eco_nodes`) created in `init.lua`; all other files are plain `dofile()` calls in
  dependency order. Keep that structure for new files.
* Engine API: `core.*` and `minetest.*` are the same thing. Newer mods
  (`mapblock_template`, `eco_mapgen`, newer `eco_map` files) use `core.*`; older
  `eco_nodes`/`eco_map` files use `minetest.*`. Match the style of the file you are
  editing; prefer `core.*` for new files.
* Registration functions assert loudly on programmer errors (invalid or duplicate
  names); IO/parse functions return `false/nil, err` instead of throwing.
* Zip/emerge-dependent code is Promise-based (`Promise.async`/`await`, `:next`/`:catch`).
* Formspecs are version-4 strings built by concatenation (see `parts.lua` for the
  dropdown/state pattern, including tracking open formspecs per player).

## Testing

* Framework is **mtt** (provided by the docker image, not a repo dependency). Spec files
  `*.spec.lua` live next to the code and are `dofile`'d from `init.lua`, guarded by
  `if core.get_modpath("mtt") and mtt.enabled then`.
* Pattern: `mtt.register("name", function(callback) ... callback() end)`. The callback
  **must** be called exactly once — async tests call it inside `:next()` and rethrow via
  `error(err)` in `:catch()`.
* Call `mtt.emerge_area(min, max)` before asserting on placed nodes (see
  `eco_nodes/init.spec.lua` for coordinate-based placement assertions).
* Hooks are global: the mapgen fires them too, so spec files filter recorded events by
  template or position (see `mapblock_template/hooks.spec.lua`).

## Gotchas

* Luacheck only lints `mods/eco_*/**` and `mods/mapblock_template/**` (root
  `.luacheckrc` `include_files`). A new owned mod needs entries in `.luacheckrc`,
  `luacheck.sh`, the mtt filter, and its own `.luacheckrc`.
* The root `.luacheckrc` explicitly enumerates `mapblock_template`'s public API fields so
  typos in dependent mods are caught — keep that list in sync when adding/renaming API
  functions there.
* New public hooks belong in `mods/mapblock_template/readme.md` (Hooks section) too.
* README's `docker-compose up minetest` no longer exists — only the `mtt` service is
  defined; run the game from a local Luanti install instead.
* Commit messages: short imperative subject line only, no prefixes
  (e.g. "Add plain template type with a simple house template").
