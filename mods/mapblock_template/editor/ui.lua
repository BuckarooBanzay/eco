
-- namespace
local ui = {}
mapblock_template.editor.ui = ui

function ui.formspec(w, h)
    return [[
        formspec_version[3]
        size[]] .. w .. [[,]] .. h .. [[]
        no_prepend[]
        bgcolor[;neither;]
        background9[0,0;0,0;mapblock_template_button_square_flat.png;true;8]
    ]]
end

function ui.label(x,y,label)
    return "label["..x..","..y..";"..label.."]"
end

function ui.button_exit(x,y,w,h,name,label)
    return "image_button_exit[" ..
        x..","..y..";"..w..","..h..";" ..
        "mapblock_template_button_rectangle_depth_border.png;" ..
        name..";"..label..";" ..
        "true;false;" ..
        "mapblock_template_button_rectangle_border.png" ..
        "]"
end

function ui.checkbox_on(x,y,name)
    return "image_button_exit[" ..
        x..","..y..";0.6,0.6;" ..
        "mapblock_template_check_square_grey_checkmark.png;" ..
        name..";;" ..
        "true;false;" ..
        "]"
end

function ui.checkbox_off(x,y,name)
    return "image_button_exit[" ..
        x..","..y..";0.6,0.6;" ..
        "mapblock_template_check_square_grey.png;" ..
        name..";;" ..
        "true;false;" ..
        "]"
end

function ui.list(location,name,x,y,w,h)
    return "list[" ..
        location .. ";" ..
        name .. ";" ..
        x..","..y..";"..w..","..h..
        "]"
end

function ui.listring()
    return "listring[]"
end

function ui.field(x,y,w,h,name,label,default)
    return "field[" ..
        x..","..y..";"..w..","..h..";" ..
        name..";"..core.formspec_escape(label)..";"..core.formspec_escape(default or "") ..
        "]" ..
        "field_close_on_enter[" .. name .. ";true]"
end
