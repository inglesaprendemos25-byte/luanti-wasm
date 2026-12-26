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
	local left_slot_x = L.margin + 0.30
	local equipment_label_x = left_slot_x + 1.12
	local inventory_x = L.margin + 0.62
	local preview_mode = inventory_preview_mode(player)
	local male_model_available = local_file_exists("models/nexora_core_classic_v2.glb")
		and local_file_exists("textures/nexora_char.png")
	local female_preview_available = local_file_exists("textures/nexora_preview_female.png")
	local fallback_preview_available = local_file_exists("textures/nexora_player_preview.png")
	local fs = {
		"formspec_version[4]",
		string.format("size[%.2f,%.2f]", L.width, L.height),
		"position[0.5,0.5]",
		"anchor[0.5,0.5]",
		"no_prepend[]",
		"bgcolor[#0b1119;false]",
		"listcolors[#263b4d;#3c5b73;#0b121a;#090e14;#ffffff]",
		string.format("style_type[label;font_size=%d;textcolor=#e7f0f8]", FONT_SIZES.label),
		string.format("style_type[button;font_size=%d;textcolor=#ffffff]", FONT_SIZES.button),
		"style[open_recipe_book;bgcolor=#218b52;textcolor=#ffffff;border=true]",
		"box[0.10,0.10;13.20,13.15;#101b26]",
		"label[0.48,0.38;NEXORA  /  INVENTARIO]",
		-- El encabezado superior se desplaza a la izquierda para que no toque el borde.
		"label[9.95,0.42;SUPERVIVENCIA]",
		-- Paneles superiores: equipo, personajes y fabricación.
		"box[0.38,1.05;2.65,5.72;#1a2a38]",
		"box[3.18,1.05;2.82,5.72;#1a2a38]",
		"box[6.18,1.05;6.84,5.72;#1a2a38]",
		"label[0.68,1.30;EQUIPO]",
		"label[3.48,1.30;PERSONAJE]",
		"label[6.55,1.30;FABRICACIÓN  /  2 x 2]",
		"box[3.36,1.90;2.46,3.44;#0a121b]",
		"box[3.43,1.97;2.32,3.30;#142434]",
		"label[3.78,5.43;VISTA PREVIA]",
		"style[avatar_male;bgcolor=" .. (preview_mode == "male" and "#238b55" or "#293d50") .. ";textcolor=#ffffff;border=true]",
		"style[avatar_female;bgcolor=" .. (preview_mode == "female" and "#238b55" or "#293d50") .. ";textcolor=#ffffff;border=true]",
		"style[avatar_duo;bgcolor=" .. (preview_mode == "duo" and "#238b55" or "#293d50") .. ";textcolor=#ffffff;border=true]",
		-- Fabricación 2x2, resultado centrado y acceso al libro de recetas.
		"label[9.87,2.43;RESULTADO]",
		"label[9.28,3.22;→]",
		"image_button[11.55,3.02;1.05,1.05;nexora_recipe_book.png;open_recipe_book;]",
		"tooltip[open_recipe_book;Abrir libro de recetas;#101820;#ffffff]",
		"label[11.62,4.18;RECETAS]",
		-- Panel inferior: 27 espacios, separación y barra rápida.
		"box[0.38,6.95;12.64,6.00;#182735]",
		"label[1.00,7.20;INVENTARIO PRINCIPAL  /  27 ESPACIOS]",
		"label[1.00,11.43;BARRA RÁPIDA  /  9 ESPACIOS]",
		"listring[current_player;main]",
		"listring[current_player;craft]",
		"listring[current_player;offhand]",
	}

	local function add_male_preview(x, y, width, height, element_name)
		local point = layout_point(x, y)
		local coords = point_text(point)
		if not coords or not valid_form_number(width) or not valid_form_number(height) then
			return false
		end
		if male_model_available then
			table.insert(fs, string.format(
				"model[%s;%.2f,%.2f;%s;nexora_core_classic_v2.glb;nexora_char.png;0,0;false;false]",
				coords, width, height, element_name
			))
			return true
		end
		if fallback_preview_available then
			table.insert(fs, string.format(
				"image[%s;%.2f,%.2f;nexora_player_preview.png]",
				coords, width, height
			))
			return true
		end
		table.insert(fs, "label[3.70,3.20;MODELO NO DISPONIBLE]")
		return false
	end

	local function add_female_preview(x, y, width, height)
		local point = layout_point(x, y)
		local coords = point_text(point)
		if not coords or not valid_form_number(width) or not valid_form_number(height) then
			return false
		end
		local image_name
		if female_preview_available then
			image_name = "nexora_preview_female.png"
		elseif fallback_preview_available then
			image_name = "nexora_player_preview.png"
		else
			return false
		end
		table.insert(fs, string.format(
			"image[%s;%.2f,%.2f;%s]",
			coords, width, height, image_name
		))
		return true
	end

	-- El B3D original se muestra como modelo real; la chica usa su retrato oficial
	-- hasta disponer de una conversión GLB/mesh sin extensiones no verificadas.
	if preview_mode == "male" then
		add_male_preview(3.75, 1.98, 1.50, 3.20, "preview_male")
		table.insert(fs, "label[3.88,5.02;CHICO NEXORA]")
	elseif preview_mode == "female" then
		add_female_preview(4.03, 1.98, 1.26, 2.75)
		table.insert(fs, "label[3.85,5.02;CHICA NEXORA]")
	else
		add_male_preview(3.30, 2.02, 1.12, 2.75, "preview_male_duo")
		add_female_preview(4.55, 2.02, 1.22, 2.75)
		table.insert(fs, "label[3.40,5.02;CHICO]")
		table.insert(fs, "label[4.82,5.02;CHICA]")
	end

	-- Selector visual persistente: solo cambia la vista previa, no el modelo del jugador.
	table.insert(fs, "button[3.28,5.86;0.82,0.58;avatar_male;CHICO]")
	table.insert(fs, "button[4.22,5.86;0.82,0.58;avatar_female;CHICA]")
	table.insert(fs, "button[5.16,5.86;0.82,0.58;avatar_duo;DUO]")

	local equipment_slots = {
		{list = "armor_head", label = "CASCO", y = 1.58},
		{list = "armor_chest", label = "PECHO", y = 2.58},
		{list = "armor_legs", label = "PIERNAS", y = 3.58},
		{list = "armor_feet", label = "BOTAS", y = 4.58},
	}
	for _, entry in ipairs(equipment_slots) do
		local point = layout_point(left_slot_x, entry.y)
		append_inventory_list(fs, entry.list, point, 1, 1)
		table.insert(fs, string.format(
			"label[%.2f,%.2f;%s]", equipment_label_x, entry.y + 0.34, entry.label
		))
	end

	local offhand_point = layout_point(left_slot_x, 5.58)
	append_inventory_list(fs, "offhand", offhand_point, 1, 1)
	table.insert(fs, string.format("label[%.2f,5.92;MANO SEC.]", equipment_label_x))

	local craft_point = layout_point(6.62, 2.35)
	append_inventory_list(fs, "craft", craft_point, 2, 2)
	local result_point = layout_point(10.12, 3.02)
	append_inventory_list(fs, "craftpreview", result_point, 1, 1)

	local main_point = layout_point(inventory_x, 7.62)
	append_inventory_list(fs, "main", main_point, 9, 3, 9)
	local hotbar_point = layout_point(inventory_x, 11.82)
	append_inventory_list(fs, "main", hotbar_point, 9, 1)

	local inv = player and player:get_inventory()
	if inv then
		for _, entry in ipairs(equipment_slots) do
			slot_tooltip(fs, inv, entry.list, 1, layout_point(left_slot_x, entry.y))
		end
		slot_tooltip(fs, inv, "offhand", 1, offhand_point)

		for index = 1, 4 do
			local col = (index - 1) % 2
			local row = math.floor((index - 1) / 2)
			local point = grid_point(craft_point.x, craft_point.y, col, row)
			slot_tooltip(fs, inv, "craft", index, point)
		end
		slot_tooltip(fs, inv, "craftpreview", 1, result_point)

		for row = 0, 2 do
			for col = 0, 8 do
				local index = 10 + row * 9 + col
				local point = grid_point(main_point.x, main_point.y, col, row)
				slot_tooltip(fs, inv, "main", index, point)
			end
		end
		for col = 0, 8 do
			local point = grid_point(hotbar_point.x, hotbar_point.y, col, 0)
			slot_tooltip(fs, inv, "main", col + 1, point)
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