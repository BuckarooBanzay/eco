# Part palette tool

`/template_tool` (privilege `template_edit`) gives you a tool to place and remove single template parts in-world:

* right-click: select the template, the part and the rotation
* left-click: place the selected part on the pointed mapblock (taller parts are centered vertically on it)
* aux1 (E) + left-click: clear the pointed mapblock(s) to air

Templates without parts (for example the "plain" house template) are listed with a single "(whole template)" entry
and placed as a whole with `template:place()`, centered on the pointed mapblock. They are always placed unrotated.


# Hooks

* `mapblock_template.register_on_place_part(function(template, partname, mapblock_pos, options) end)`
  called after a part is placed with `template:place_part()`, `mapblock_pos` is the lowest mapblock of the part
* `mapblock_template.register_on_place_template(function(template, mapblock_pos, options) end)`
  called after a whole template is placed with `template:place()`, `mapblock_pos` is the lowest mapblock,
  `options` is `{ rotation = 0 }`
* `mapblock_template.register_on_remove(function(mapblock_pos) end)`
  called after a mapblock is cleared with `mapblock_template.remove_mapblock(mapblock_pos)`

# Licenses

## Code

* MIT

## Assets

* `textures/mapblock_template_button*png` CC0 https://opengameart.org/content/ui-pack
* `textures/mapblock_template_base.png`, `textures/mapblock_template_frame.png` CC0
* `textures/mapblock_template_rotate_*` CC BY-SA 3.0 http://www.small-icons.com/packs/16x16-free-toolbar-icons.htm (from pick_and_place)
* `textures/mapblock_template_part_tool.png`, `textures/mapblock_template_plus.png`, `textures/mapblock_template_minus.png` CC-BY-SA 3.0 (from pick_and_place)
* Everything else: CC-BY-SA 3.0 (http://www.small-icons.com/packs/16x16-free-application-icons.htm)
