
-- name -> {}
local templates = {}

function mapblock_template.register_template(name, template)
    template.name = name
    templates[name] = template
end

function mapblock_template.get_template(name)
    return templates[name]
end

function mapblock_template.get_templates()
    return templates
end
