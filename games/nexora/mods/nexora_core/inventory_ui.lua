-- NEXORA CORE: inventario, equipo y libro de recetas.
-- API nativa de Luanti; sin dependencias externas.

local modname = minetest.get_current_modname() or "nexora_core"
local BOOK_FORM = modname .. ":recipe_book"
local PLAYER_FORM = modname .. ":player_inventory"
local PAGE_SIZE = 20
local book_state = {}

local categories = {
	{ id = "all", label = "Todo", width = 1.10 },
	{ id = "materials", label = "Materiales", width = 1.60 },
	{ id = "blocks", label = "Bloques", width = 1.50 },
	{ id = "tools", label = "Herramientas", width = 1.80 },
}

local equipment_groups = {
	armor_head = {"armor_head"},
	armor_chest = {"armor_torso", "armor_chest"},
	armor_legs = {"armor_legs"},
	armor_feet = {"armor_feet"},
	offhand = {"shield", "offhand", "nexora_offhand"},
}

local function esc(value)
	return minetest.formspec_escape(tostring(value or ""))
end

local MODPATH = minetest.get_modpath(modname) or ""
local FONT_SIZES = {
	label = 15,
	button = 13,
}

local function local_file_exists(relative_path)
	if MODPATH == "" or type(io) ~= "table" or type(io.open) ~= "function" then
		return false
	end
	local ok, file = pcall(io.open, MODPATH .. "/" .. relative_path, "rb")
	if not ok or not file then return false end
	file:close()
	return true
end

local function inventory_preview_mode(player)
	local meta = player and player:get_meta()
	local mode = meta and meta:get_string("nexora_inventory_preview_mode") or ""
	if mode == "male" or mode == "female" or mode == "duo" then
		return mode
	end
	return "female"
end

local INVENTORY_LAYOUT = {
	width = 13.4,
	height = 13.35,
	margin = 0.38,
	gap = 0.18,
	slot_gap = 0.25,
	slot_size = 1.0,
}

local function valid_form_number(value)
	return type(value) == "number"
		and value == value
		and value > -1000
		and value < 1000
end

-- Devuelve una coordenada validada para listas, etiquetas y tooltips.
local function layout_point(x, y, col, row, step_x, step_y)
	if not valid_form_number(x) or not valid_form_number(y) then return nil end
	col = col or 0
	row = row or 0
	step_x = step_x or 0
	step_y = step_y or 0
	if not valid_form_number(col) or not valid_form_number(row)
		or not valid_form_number(step_x) or not valid_form_number(step_y) then
		return nil
	end
	local point = {x = x + col * step_x, y = y + row * step_y}
	if not valid_form_number(point.x) or not valid_form_number(point.y) then return nil end
	return point
end

local function grid_point(x, y, col, row)
	local step = INVENTORY_LAYOUT.slot_size + INVENTORY_LAYOUT.slot_gap
	return layout_point(x, y, col, row, step, step)
end

local function point_text(point)
	if type(point) ~= "table"
		or not valid_form_number(point.x)
		or not valid_form_number(point.y) then
		return nil
	end
	return string.format("%.2f,%.2f", point.x, point.y)
end

local function append_inventory_list(fs, listname, point, columns, rows, start_index)
	local coords = point_text(point)
	if not coords or type(listname) ~= "string"
		or type(columns) ~= "number" or type(rows) ~= "number"
		or columns < 1 or rows < 1 then
		return false
	end
	local index_text = start_index and tostring(start_index) or ""
	table.insert(fs, string.format(
		"list[current_player;%s;%s;%d,%d;%s]",
		listname, coords, columns, rows, index_text
	))
	return true
end

local function slot_tooltip(fs, inv, listname, index, point)
	if not inv or type(point) ~= "table"
		or not valid_form_number(point.x)
		or not valid_form_number(point.y) then
		return false
	end
	local stack = inv:get_stack(listname, index)
	if not stack or stack:is_empty() then return false end
	local def = stack:get_definition()
	local description = (def and def.description) or stack:get_name()
	local tooltip_text = description .. "\nCantidad: " .. tostring(stack:get_count()) ..
		"\nID: " .. stack:get_name()
	table.insert(fs, string.format(
		"tooltip[%.2f,%.2f;1,1;%s;#090e14;#ffffff]",
		point.x, point.y, esc(tooltip_text)
	))
	return true
end

local function ensure_player_lists(player)
	local inv = player:get_inventory()
	if not inv then return end

	-- Conserva ingredientes que pudieran estar en las casillas 5-9
	-- del antiguo grid 3x3 antes de convertirlo al 2x2 de NEXORA.
	inv:set_size("main", 36)
	local old_craft_size = inv:get_size("craft") or 0
	if old_craft_size > 4 then
		for i = 5, old_craft_size do
			local stack = inv:get_stack("craft", i)
			if stack and not stack:is_empty() then
				local leftover = inv:add_item("main", stack)
				if not leftover:is_empty() then
					local pos = player:get_pos()
					if type(pos) == "table"
						and type(pos.x) == "number"
						and type(pos.y) == "number"
						and type(pos.z) == "number" then
						minetest.add_item(pos, leftover)
					end
				end
			end
		end
	end

	inv:set_size("craft", 4)
	inv:set_width("craft", 2)
	inv:set_size("craftpreview", 1)
	for listname in pairs(equipment_groups) do
		inv:set_size(listname, 1)
	end
end

local function player_inventory_formspec(player)
	local L = INVENTORY_LAYOUT
	local left_slot_x = 0.68
	local equipment_label_x = 1.83
	local inventory_x = 1.00
	local preview_mode = inventory_preview_mode(player)
	local female_preview_available = local_file_exists("textures/nexora_preview_female.png")
	local male_preview_available = local_file_exists("textures/nexora_player_preview.png")
	local fallback_preview_available = male_preview_available
	local inv = player and player:get_inventory()

	local fs = {
		"formspec_version[6]",
		string.format("size[%.2f,%.2f]", L.width, L.height),
		"position[0.5,0.5]",
		"anchor[0.5,0.5]",
		"no_prepend[]",
		"bgcolor[#111d28;true]",
		"listcolors[#263b4d;#3b566d;#111d28;#0b141d;#f2f6fa]",
		"style_type[label;font_size=15;textcolor=#e8f0f6]",
		"style_type[button;font_size=13;textcolor=#ffffff]",
		"style[open_recipe_book;bgcolor=#238b55;textcolor=#ffffff;border=true]",
		"style[avatar_male;bgcolor=" .. (preview_mode == "male" and "#238b55" or "#293e50") .. ";textcolor=#ffffff;border=true]",
		"style[avatar_female;bgcolor=" .. (preview_mode == "female" and "#238b55" or "#293e50") .. ";textcolor=#ffffff;border=true]",
		"style[avatar_duo;bgcolor=" .. (preview_mode == "duo" and "#238b55" or "#293e50") .. ";textcolor=#ffffff;border=true]",

		-- Marco exterior y barra superior: el doble borde imita la placa metálica de la referencia.
		"box[0.08,0.08;13.24,13.20;#40576b]",
		"box[0.12,0.12;13.16,13.12;#111d28]",
		"box[0.16,0.16;13.08,0.78;#1b2d3d]",
		"box[0.16,0.16;13.08,0.035;#52697b]",
		"label[0.48,0.36;NEXORA  /  INVENTARIO]",
		"image[10.10,0.34;0.36,0.36;nexora_hud_heart_full.png]",
		"label[10.54,0.39;SUPERVIVENCIA]",

		-- Tres paneles superiores con borde fino.
		"box[0.36,1.08;2.68,5.74;#40576b]",
		"box[0.395,1.115;2.61,5.67;#1a2a39]",
		"box[3.17,1.08;2.84,5.74;#40576b]",
		"box[3.205,1.115;2.77,5.67;#1a2a39]",
		"box[6.14,1.08;6.90,5.74;#40576b]",
		"box[6.175,1.115;6.83,5.67;#1a2a39]",

		"label[0.68,1.31;EQUIPO]",
		"label[3.48,1.31;PERSONAJE]",
		"label[6.53,1.31;FABRICACIÓN  /  2 × 2]",

		-- Marco interior del retrato.
		"box[3.43,1.79;2.30,3.24;#09131d]",
		"box[3.48,1.84;2.20,3.14;#22384a]",

		-- Fabricación: 2x2 real, resultado real y acceso al libro de recetas.
		"label[9.86,2.45;RESULTADO]",
		"label[9.30,3.22;→]",
		"image_button[11.55,3.02;1.05,1.05;nexora_recipe_book.png;open_recipe_book;]",
		"tooltip[open_recipe_book;Abrir libro de recetas;#101820;#ffffff]",
		"label[11.57,4.18;RECETAS]",

		-- Panel inferior: 27 espacios principales y 9 de la barra rápida.
		"box[0.36,6.97;12.68,5.98;#40576b]",
		"box[0.395,7.005;12.61,5.91;#192a39]",
		"label[1.00,7.20;INVENTARIO PRINCIPAL  /  27 ESPACIOS]",
		"label[1.00,11.43;BARRA RÁPIDA  /  9 ESPACIOS]",
		"listring[current_player;main]",
		"listring[current_player;craft]",
		"listring[current_player;offhand]",
	}

	-- Todos los iconos son imágenes de fondo solo para ranuras vacías.
	-- Cuando se equipa una pieza, el propio itemstack se muestra encima.
	local function add_equipment_slot(listname, label, texture, y)
		local point = layout_point(left_slot_x, y)
		append_inventory_list(fs, listname, point, 1, 1)
		local stack = inv and inv:get_stack(listname, 1)
		if (not stack or stack:is_empty()) and texture then
			table.insert(fs, string.format(
				"image[%.2f,%.2f;0.68,0.68;%s]",
				point.x + 0.16, point.y + 0.16, texture
			))
		end
		table.insert(fs, string.format(
			"label[%.2f,%.2f;%s]",
			equipment_label_x, y + 0.34, label
		))
		return point
	end

	local equipment_slots = {
		{list = "armor_head", label = "CASCO", texture = "nexora_ui_helmet.png", y = 1.58},
		{list = "armor_chest", label = "PECHO", texture = "nexora_ui_chestplate.png", y = 2.58},
		{list = "armor_legs", label = "PIERNAS", texture = "nexora_ui_leggings.png", y = 3.58},
		{list = "armor_feet", label = "BOTAS", texture = "nexora_ui_boots.png", y = 4.58},
	}
	local equipment_points = {}
	for _, entry in ipairs(equipment_slots) do
		equipment_points[entry.list] = add_equipment_slot(
			entry.list, entry.label, entry.texture, entry.y
		)
	end

	local offhand_point = add_equipment_slot(
		"offhand", "MANO SEC.", "nexora_ui_offhand.png", 5.58
	)

	-- Previsualización del avatar. En esta versión se usan retratos PNG
	-- para que la pantalla no intente cargar el B3D/GLB defectuoso.
	local function add_avatar(image_name, x, y, width, height)
		if local_file_exists("textures/" .. image_name) then
			table.insert(fs, string.format(
				"image[%.2f,%.2f;%.2f,%.2f;%s]",
				x, y, width, height, image_name
			))
			return true
		end
		return false
	end

	if preview_mode == "male" then
		if not add_avatar("nexora_player_preview.png", 3.76, 1.91, 1.55, 2.72) then
			table.insert(fs, "label[3.72,3.17;VISTA PREVIA NO DISPONIBLE]")
		end
		table.insert(fs, "label[3.87,4.82;CHICO NEXORA]")
	elseif preview_mode == "female" then
		if not add_avatar("nexora_preview_female.png", 3.83, 1.91, 1.48, 2.72) then
			add_avatar("nexora_player_preview.png", 3.83, 1.91, 1.48, 2.72)
		end
		table.insert(fs, "label[3.78,4.82;CHICA NEXORA]")
	else
		local male_ok = add_avatar("nexora_player_preview.png", 3.37, 2.04, 1.02, 2.48)
		local female_ok = add_avatar("nexora_preview_female.png", 4.63, 2.04, 1.02, 2.48)
		if not male_ok and not female_ok and fallback_preview_available then
			add_avatar("nexora_player_preview.png", 3.83, 1.91, 1.48, 2.72)
		end
		table.insert(fs, "label[3.45,4.82;CHICO]")
		table.insert(fs, "label[4.72,4.82;CHICA]")
	end
	table.insert(fs, "label[4.06,5.20;VISTA PREVIA]")
	table.insert(fs, "button[3.30,5.77;0.82,0.56;avatar_male;CHICO]")
	table.insert(fs, "button[4.24,5.77;0.82,0.56;avatar_female;CHICA]")
	table.insert(fs, "button[5.18,5.77;0.76,0.56;avatar_duo;DÚO]")

	-- Cuadrícula real de fabricación 2x2 y su casilla real de resultado.
	local craft_point = layout_point(6.62, 2.34)
	append_inventory_list(fs, "craft", craft_point, 2, 2)
	local result_point = layout_point(10.12, 3.02)
	append_inventory_list(fs, "craftpreview", result_point, 1, 1)

	-- Inventario principal: índices 10-36 (27 ranuras); barra rápida: índices 1-9.
	local main_point = layout_point(inventory_x, 7.62)
	append_inventory_list(fs, "main", main_point, 9, 3, 9)
	local hotbar_point = layout_point(inventory_x, 11.82)
	append_inventory_list(fs, "main", hotbar_point, 9, 1)

	if inv then
		for _, entry in ipairs(equipment_slots) do
			slot_tooltip(fs, inv, entry.list, 1, equipment_points[entry.list])
		end
		slot_tooltip(fs, inv, "offhand", 1, offhand_point)

		for index = 1, 4 do
			local col = (index - 1) % 2
			local row = math.floor((index - 1) / 2)
			slot_tooltip(fs, inv, "craft", index,
				grid_point(craft_point.x, craft_point.y, col, row))
		end
		slot_tooltip(fs, inv, "craftpreview", 1, result_point)

		for row = 0, 2 do
			for col = 0, 8 do
				local index = 10 + row * 9 + col
				slot_tooltip(fs, inv, "main", index,
					grid_point(main_point.x, main_point.y, col, row))
			end
		end
		for col = 0, 8 do
			slot_tooltip(fs, inv, "main", col + 1,
				grid_point(hotbar_point.x, hotbar_point.y, col, 0))
		end
	end
	return table.concat(fs)
end

-- Abre el mismo inventario mediante un formulario con nombre propio.
-- Esto permite comprobar la interfaz aunque la tecla asignada no responda.
local function open_player_inventory(player)
	if not player or not player:is_player() then return false end
	ensure_player_lists(player)
	minetest.show_formspec(player:get_player_name(), PLAYER_FORM, player_inventory_formspec(player))
	return true
end

local function first_normal_recipe(item_name, max_width)
	if type(minetest.get_all_craft_recipes) ~= "function" then return nil end
	max_width = max_width or 2
	for _, recipe in ipairs(minetest.get_all_craft_recipes(item_name) or {}) do
		local recipe_width = tonumber(recipe.width) or 0
		if recipe.method == "normal" and (recipe_width == 0 or recipe_width <= max_width) then
			return recipe
		end
	end
	return nil
end

local function count_inventory(inv, counts, listname)
	if not inv then return end
	for _, stack in ipairs(inv:get_list(listname) or {}) do
		if stack and not stack:is_empty() then
			local name = stack:get_name()
			counts[name] = (counts[name] or 0) + stack:get_count()
		end
	end
end

local function inventory_counts(player, extra_inventory)
	local counts = {}
	local inv = player:get_inventory()
	count_inventory(inv, counts, "main")
	count_inventory(inv, counts, "craft")
	count_inventory(extra_inventory, counts, "craft")
	return counts
end

local function recipe_is_available(recipe, stock)
	if not recipe or recipe.method ~= "normal" then return false end
	local counts = {}
	for name, amount in pairs(stock) do counts[name] = amount end
	local needed = {}
	for _, ingredient in pairs(recipe.items or {}) do
		if ingredient and ingredient ~= "" then
			needed[ingredient] = (needed[ingredient] or 0) + 1
		end
	end
	for ingredient, amount in pairs(needed) do
		local remaining = amount
		if ingredient:sub(1, 6) == "group:" then
			local group_name = ingredient:sub(7)
			local matching = {}
			for item_name in pairs(counts) do
				if minetest.get_item_group(item_name, group_name) > 0 then
					table.insert(matching, item_name)
				end
			end
			table.sort(matching)
			for _, item_name in ipairs(matching) do
				local used = math.min(remaining, counts[item_name] or 0)
				counts[item_name] = (counts[item_name] or 0) - used
				remaining = remaining - used
				if remaining <= 0 then break end
			end
		else
			local used = math.min(remaining, counts[ingredient] or 0)
			counts[ingredient] = (counts[ingredient] or 0) - used
			remaining = remaining - used
		end
		if remaining > 0 then return false end
	end
	return true
end

local function build_catalog(player, state)
	local entries = {}
	local stock = inventory_counts(player, state.extra_inventory)
	local has_crafting_table = state.extra_inventory ~= nil
	local catalog = _G.nexora_crafting_catalog or {}

	-- Solo aparecen resultados incluidos expresamente en el registro NEXORA.
	-- Las recetas de 3x3 se ocultan cuando el libro se abre desde el inventario.
	for _, spec in ipairs(catalog) do
		local station_available = spec.station == "inventory" or has_crafting_table
		if station_available then
			local max_width = spec.station == "inventory" and 2 or 3
			local recipe = first_normal_recipe(spec.output, max_width)
			local def = minetest.registered_items[spec.output]
			if recipe and def then
				local query = string.lower(state.query or "")
				local search_text = string.lower((def.description or "") .. " " .. spec.output)
				local category_ok = state.category == "all" or state.category == spec.category
				local search_ok = query == "" or search_text:find(query, 1, true) ~= nil
				local available = recipe_is_available(recipe, stock)
				if category_ok and search_ok and (not state.only_craftable or available) then
					table.insert(entries, {
						name = spec.output,
						def = def,
						recipe = recipe,
						category = spec.category,
						station = spec.station,
						available = available,
					})
				end
			end
		end
	end

	table.sort(entries, function(a, b)
		local an = string.lower(a.def.description or a.name)
		local bn = string.lower(b.def.description or b.name)
		if an == bn then return a.name < b.name end
		return an < bn
	end)
	return entries
end

local function tool_stats(def)
	local lines = {}
	local caps = def and def.tool_capabilities
	if not caps then return lines end
	local damage = caps.damage_groups and caps.damage_groups.fleshy
	if damage then table.insert(lines, "Daño: " .. tostring(damage)) end
	if caps.full_punch_interval then
		table.insert(lines, "Intervalo: " .. tostring(caps.full_punch_interval) .. " s")
	end
	local names = {}
	for group_name in pairs(caps.groupcaps or {}) do table.insert(names, group_name) end
	table.sort(names)
	if names[1] then
		local group = caps.groupcaps[names[1]]
		local times = group.times or {}
		local dig_time = times[3] or times[2] or times[1]
		table.insert(lines, "Uso: " .. names[1] ..
			(dig_time and (" / " .. tostring(dig_time) .. " s") or ""))
		if group.uses then table.insert(lines, "Durabilidad: " .. tostring(group.uses)) end
	end
	return lines
end

local function recipe_tooltip(entry)
	local output = ItemStack(entry.recipe.output or entry.name)
	local station_label = entry.station == "inventory"
		and "Estación: inventario 2x2"
		or "Estación: mesa de trabajo 3x3"
	local lines = {
		entry.def.description or entry.name,
		"Cantidad: " .. tostring(output:get_count()),
		"ID: " .. entry.name,
		station_label,
		"Receta: con forma",
	}
	for _, stat in ipairs(tool_stats(entry.def)) do table.insert(lines, stat) end
	return table.concat(lines, "\n")
end

local function ingredient_description(ingredient)
	if not ingredient or ingredient == "" then return nil end
	if ingredient:sub(1, 6) == "group:" then
		return "Grupo: " .. ingredient:sub(7)
	end
	local def = minetest.registered_items[ingredient]
	if def and def.description and def.description ~= "" then
		return def.description .. " (" .. ingredient .. ")"
	end
	return ingredient
end

local function render_recipe_book(player, state)
	local entries = build_catalog(player, state)
	local page_count = math.max(1, math.ceil(#entries / PAGE_SIZE))
	state.page = math.max(1, math.min(state.page or 1, page_count))
	local first = (state.page - 1) * PAGE_SIZE + 1
	local last = math.min(first + PAGE_SIZE - 1, #entries)
	state.visible = {}
	local fs = {
		"formspec_version[6]", "size[12.5,10.0]",
		"bgcolor[#101820;true]",
		"listcolors[#263747;#3d566c;#101820;#090e14;#ffffff]",
		"box[0.15,0.15;12.2,9.65;#172431]",
		"label[0.45,0.35;NEXORA  /  LIBRO DE RECETAS]",
		"field[0.5,1.2;4.0,0.7;recipe_search;Buscar receta...;" .. esc(state.query) .. "]",
		"button[4.6,1.1;1.2,0.7;apply_search;Buscar]",
		"checkbox[6.0,1.32;recipe_only;Solo fabricable;" ..
			(state.only_craftable and "true" or "false") .. "]",
	}
	local tab_x = 0.45
	for _, category in ipairs(categories) do
		table.insert(fs, "style[cat_" .. category.id ..
			";bgcolor=" .. (state.category == category.id and "#2c8754" or "#2a3a49") ..
			";textcolor=#ffffff]")
		table.insert(fs, "button[" .. string.format("%.2f", tab_x) ..
			",2.0;" .. string.format("%.2f", category.width) ..
			",0.62;cat_" .. category.id .. ";" .. esc(category.label) .. "]")
		tab_x = tab_x + category.width + 0.14
	end
	table.insert(fs, "box[0.35,2.75;6.35,6.15;#202f3d]")
	table.insert(fs, "label[0.55,2.86;RECETAS  /  " .. tostring(#entries) .. "]")
	for entry_index = first, last do
		local entry = entries[entry_index]
		local slot = entry_index - first + 1
		state.visible[slot] = entry.name
		local col = (slot - 1) % 5
		local row = math.floor((slot - 1) / 5)
		local x = 0.55 + col * 1.22
		local y = 3.2 + row * 1.32
		table.insert(fs, "item_image_button[" .. string.format("%.2f", x) .. "," ..
			string.format("%.2f", y) .. ";0.82,0.82;" .. esc(entry.name) ..
			";select_" .. tostring(slot) .. ";]")
		table.insert(fs, "tooltip[select_" .. tostring(slot) .. ";" ..
			esc(recipe_tooltip(entry)) .. ";#090e14;#ffffff]")
		local short_name = entry.def.description or entry.name
		if #short_name > 15 then short_name = short_name:sub(1, 13) .. ".." end
		table.insert(fs, "label[" .. string.format("%.2f", x - 0.08) .. "," ..
			string.format("%.2f", y + 0.82) .. ";" .. esc(short_name) .. "]")
	end
	table.insert(fs, "box[6.9,2.75;5.25,6.15;#202f3d]")
	local selected
	if state.selected then
		for _, entry in ipairs(entries) do
			if entry.name == state.selected then selected = entry break end
		end
	end
	if not selected and entries[first] then
		selected = entries[first]
		state.selected = selected.name
	end
	if selected then
		local output = ItemStack(selected.recipe.output or selected.name)
		table.insert(fs, "item_image[7.2,3.1;1.05,1.05;" .. esc(selected.name) .. "]")
		table.insert(fs, "label[8.45,3.15;" .. esc(selected.def.description or selected.name) .. "]")
		table.insert(fs, "label[7.2,4.0;ID: " .. esc(selected.name) .. "]")
		table.insert(fs, "label[7.2,4.35;Salida: " .. esc(output:to_string()) .. "]")
		local station_label = selected.station == "inventory"
			and "Estación: inventario 2x2"
			or "Estación: mesa de trabajo 3x3"
		table.insert(fs, "label[7.2,4.72;" .. station_label .. "]")
		table.insert(fs, "label[7.2,5.08;MATERIALES]")
		local row = 0
		for i = 1, 9 do
			local ingredient = selected.recipe.items and selected.recipe.items[i]
			local description = ingredient_description(ingredient)
			if description then
				table.insert(fs, "label[7.25," .. string.format("%.2f", 5.1 + row * 0.32) ..
					";- " .. esc(description) .. "]")
				row = row + 1
			end
		end
		table.insert(fs, "label[7.2,8.22;" ..
			(selected.available and "Materiales disponibles" or "Faltan materiales") .. "]")
		local stat_row = 0
		for _, stat in ipairs(tool_stats(selected.def)) do
			table.insert(fs, "label[9.25," .. string.format("%.2f", 8.22 + stat_row * 0.27) ..
				";" .. esc(stat) .. "]")
			stat_row = stat_row + 1
		end
	else
		table.insert(fs, "label[7.3,3.25;No hay recetas que coincidan.]")
	end
	table.insert(fs, "label[0.5,9.12;Página " .. tostring(state.page) .. " / " .. tostring(page_count) .. "]")
	table.insert(fs, "button[3.25,9.0;1.35,0.62;page_prev;Anterior]")
	table.insert(fs, "button[4.72,9.0;1.35,0.62;page_next;Siguiente]")
	table.insert(fs, "button_exit[10.65,9.0;1.15,0.62;close_book;Cerrar]")
	minetest.show_formspec(player:get_player_name(), BOOK_FORM, table.concat(fs))
end

local function show_recipe_book(player, extra_inventory, return_callback)
	if not player or not player:is_player() then return end
	local name = player:get_player_name()
	local state = book_state[name] or {
		category = "all", query = "", only_craftable = false, page = 1,
	}
	state.extra_inventory = extra_inventory
	state.return_callback = return_callback
	book_state[name] = state
	render_recipe_book(player, state)
end

_G.nexora_ui = {
	show_recipe_book = show_recipe_book,
	open_inventory = open_player_inventory,
	refresh_inventory = function(player)
		if not player or not player:is_player() then return end
		ensure_player_lists(player)
		player:set_inventory_formspec(player_inventory_formspec(player))
	end,
}

minetest.register_chatcommand("inventario", {
	description = "Abre el inventario NEXORA como alternativa a la tecla E.",
	func = function(name)
		local player = minetest.get_player_by_name(name)
		if not player then return false, "Jugador no disponible." end
		open_player_inventory(player)
		return true, "Inventario NEXORA abierto."
	end,
})

-- Abre directamente la vista femenina guardada en la interfaz.
-- La vista femenina disponible es un retrato PNG; no sustituye la malla 3D del jugador.
minetest.register_chatcommand("personaje", {
	description = "Abre la vista previa femenina del personaje NEXORA.",
	func = function(name)
		local player = minetest.get_player_by_name(name)
		if not player then return false, "Jugador no disponible." end
		player:get_meta():set_string("nexora_inventory_preview_mode", "female")
		open_player_inventory(player)
		return true, "Vista previa femenina de NEXORA abierta."
	end
})

if type(minetest.register_allow_player_inventory_action) == "function" then
	minetest.register_allow_player_inventory_action(function(player, action, inv, info)
		local target_list, stack, amount
		if action == "move" then
			target_list = info.to_list
			stack = inv:get_stack(info.from_list, info.from_index)
			amount = math.min(info.count or 1, 1)
		elseif action == "put" then
			target_list = info.listname
			stack = info.stack
			amount = 1
		end
		local allowed = equipment_groups[target_list]
		if not allowed then return end
		if not stack or stack:is_empty() then return 0 end
		for _, group_name in ipairs(allowed) do
			if minetest.get_item_group(stack:get_name(), group_name) > 0 then
				return amount
			end
		end
		return 0
	end)
end

minetest.register_on_player_receive_fields(function(player, formname, fields)
	local name = player:get_player_name()
	if formname == "" or formname == PLAYER_FORM then
		local preview_mode
		if fields.avatar_male then
			preview_mode = "male"
		elseif fields.avatar_female then
			preview_mode = "female"
		elseif fields.avatar_duo then
			preview_mode = "duo"
		end
		if preview_mode then
			player:get_meta():set_string("nexora_inventory_preview_mode", preview_mode)
			open_player_inventory(player)
			return true
		end
		if fields.open_recipe_book then
			show_recipe_book(player, nil, function(current_player)
				open_player_inventory(current_player)
			end)
			return true
		end
		return formname == PLAYER_FORM
	end
	if formname ~= BOOK_FORM then return false end
	local state = book_state[name] or {
		category = "all", query = "", only_craftable = false, page = 1,
	}
	book_state[name] = state
	if fields.close_book or fields.quit then
		local return_callback = state.return_callback
		book_state[name] = nil
		if type(return_callback) == "function" then return_callback(player) end
		return true
	end
	if fields.recipe_search ~= nil then state.query = fields.recipe_search end
	if fields.recipe_only ~= nil then state.only_craftable = fields.recipe_only == "true" end
	if fields.apply_search then state.page = 1 end
	for _, category in ipairs(categories) do
		if fields["cat_" .. category.id] then
			state.category = category.id
			state.page = 1
		end
	end
	if fields.page_prev then state.page = math.max(1, state.page - 1) end
	if fields.page_next then state.page = state.page + 1 end
	for i = 1, PAGE_SIZE do
		if fields["select_" .. tostring(i)] and state.visible and state.visible[i] then
			state.selected = state.visible[i]
			break
		end
	end
	render_recipe_book(player, state)
	return true
end)

-- Refresca el formspec predeterminado solo después de cambios reales de inventario.
-- Evita reconstruir la pantalla cada fracción de segundo mientras el jugador juega.
if type(minetest.register_on_player_inventory_action) == "function" then
	minetest.register_on_player_inventory_action(function(player)
		if not player or not player:is_player() then return end
		local name = player:get_player_name()
		minetest.after(0.05, function()
			local current = minetest.get_player_by_name(name)
			if current and _G.nexora_ui and _G.nexora_ui.refresh_inventory then
				_G.nexora_ui.refresh_inventory(current)
			end
		end)
	end)
end

minetest.register_on_joinplayer(function(player)
	ensure_player_lists(player)
	local name = player:get_player_name()
	minetest.after(0.15, function()
		local current = minetest.get_player_by_name(name)
		if current and type(current.set_inventory_formspec) == "function" then
			ensure_player_lists(current)
			current:set_inventory_formspec(player_inventory_formspec(current))
		end
	end)
end)

minetest.register_on_leaveplayer(function(player)
	book_state[player:get_player_name()] = nil
end)

minetest.log("action", "[NEXORA] Inventario 2x2, equipo, vista previa y libro de recetas cargados.")