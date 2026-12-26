-- NEXORA CORE: mesa de trabajo con cuadrícula 3x3.
-- El resultado se calcula con la API nativa de crafting de Luanti.

local modname = minetest.get_current_modname() or "nexora_core"
local STATION_FORM = modname .. ":crafting_table"
local station_sessions = {}

local function valid_pos(pos)
	return type(pos) == "table"
		and type(pos.x) == "number"
		and type(pos.y) == "number"
		and type(pos.z) == "number"
end

local function craft_input(inv)
	local items = {}
	for i = 1, 9 do items[i] = inv:get_stack("craft", i) end
	return {method = "normal", width = 3, items = items}
end

local function update_preview(pos)
	if not valid_pos(pos) then return end
	local inv = minetest.get_meta(pos):get_inventory()
	if not inv then return end
	local output = minetest.get_craft_result(craft_input(inv))
	if output and output.item then
		inv:set_stack("craftpreview", 1, output.item)
	else
		inv:set_stack("craftpreview", 1, ItemStack(""))
	end
end

local function return_replacements(pos, player, replacements, inv)
	for _, replacement in ipairs(replacements or {}) do
		if replacement and not replacement:is_empty() then
			local leftover = inv:add_item("craft", replacement)
			if not leftover:is_empty() and player and player:is_player() then
				leftover = player:get_inventory():add_item("main", leftover)
			end
			if not leftover:is_empty() then minetest.add_item(pos, leftover) end
		end
	end
end

local function consume_recipe(pos, player, taken_stack)
	local inv = minetest.get_meta(pos):get_inventory()
	if not inv then return end
	local output, decremented = minetest.get_craft_result(craft_input(inv))
	if not output or not output.item or output.item:is_empty() then
		update_preview(pos)
		return
	end
	if taken_stack and not taken_stack:is_empty()
		and output.item:get_name() ~= taken_stack:get_name() then
		update_preview(pos)
		return
	end
	for i = 1, 9 do
		inv:set_stack("craft", i, decremented.items[i] or ItemStack(""))
	end
	return_replacements(pos, player, output.replacements, inv)
	update_preview(pos)
end

local function station_slot_tooltip(fs, inv, listname, index, x, y)
	local stack = inv and inv:get_stack(listname, index)
	if not stack or stack:is_empty() then return end
	local def = stack:get_definition()
	local description = (def and def.description) or stack:get_name()
	local text = description .. "\nCantidad: " .. tostring(stack:get_count()) ..
		"\nID: " .. stack:get_name()
	table.insert(fs, "tooltip[" .. string.format("%.2f", x) .. "," ..
		string.format("%.2f", y) .. ";1,1;" ..
		minetest.formspec_escape(text) .. ";#090e14;#ffffff]")
end

local function table_formspec(pos, player)
	local node_inv = "nodemeta:" .. string.format("%d,%d,%d", pos.x, pos.y, pos.z)
	local station_inv = minetest.get_meta(pos):get_inventory()
	local player_inv = player and player:get_inventory()
	local fs = {
		"formspec_version[6]", "size[12.5,10.85]",
		"bgcolor[#101820;true]",
		"listcolors[#263747;#3d566c;#101820;#090e14;#ffffff]",
		"box[0.15,0.15;12.2,10.5;#172431]",
		"label[0.45,0.35;NEXORA  /  MESA DE TRABAJO]",
		"label[4.45,0.75;FABRICACIÓN  /  3 x 3]",
		"list[" .. node_inv .. ";craft;4.5,1.3;3,3;]",
		"label[8.45,2.35;→]",
		"list[" .. node_inv .. ";craftpreview;9.0,2.1;1,1;]",
		"image_button[0.65,1.35;0.95,0.95;nexora_recipe_book.png;open_recipe_book;]",
		"tooltip[open_recipe_book;Abrir libro de recetas;#101820;#ffffff]",
		"label[0.45,5.65;INVENTARIO PRINCIPAL  /  27 ESPACIOS]",
		"list[current_player;main;0.5,5.98;9,3;9]",
		"label[0.45,9.42;BARRA RÁPIDA  /  9 ESPACIOS]",
		"list[current_player;main;0.5,9.7;9,1;]",
		"listring[" .. node_inv .. ";craft]",
		"listring[current_player;main]",
	}

	for i = 1, 9 do
		local col = (i - 1) % 3
		local row = math.floor((i - 1) / 3)
		station_slot_tooltip(fs, station_inv, "craft", i,
			4.5 + col * 1.25, 1.3 + row * 1.25)
	end
	station_slot_tooltip(fs, station_inv, "craftpreview", 1, 9.0, 2.1)
	if player_inv then
		for row = 0, 2 do
			for col = 0, 8 do
				local index = 10 + row * 9 + col
				station_slot_tooltip(fs, player_inv, "main", index,
					0.5 + col * 1.25, 5.98 + row * 1.25)
			end
		end
		for col = 0, 8 do
			station_slot_tooltip(fs, player_inv, "main", col + 1,
				0.5 + col * 1.25, 9.7)
		end
	end
	return table.concat(fs)
end

local function show_table(player, pos)
	if not valid_pos(pos) then return end
	local node = minetest.get_node_or_nil(pos)
	if not node or node.name ~= modname .. ":crafting_table" then return end
	station_sessions[player:get_player_name()] = {x = pos.x, y = pos.y, z = pos.z}
	minetest.show_formspec(player:get_player_name(), STATION_FORM, table_formspec(pos, player))
end

-- Comando de diagnóstico: abre la mesa más cercana si el clic derecho falla.
minetest.register_chatcommand("mesa", {
	description = "Abre la mesa NEXORA más cercana (radio de 8 bloques).",
	func = function(name)
		local player = minetest.get_player_by_name(name)
		if not player then return false, "Jugador no disponible." end
		local nearby = minetest.find_node_near(
			player:get_pos(), 8, {modname .. ":crafting_table"})
		if not nearby then
			return false, "No hay una mesa NEXORA a 8 bloques o menos."
		end
		show_table(player, nearby)
		return true, "Mesa de trabajo NEXORA abierta."
	end,
})

minetest.register_node(modname .. ":crafting_table", {
	description = "Mesa de trabajo NEXORA",
	tiles = {
		"nexora_crafting_table.png", "nexora_wood_top.png",
		"nexora_wood_side.png", "nexora_wood_side.png",
		"nexora_wood_side.png", "nexora_wood_side.png",
	},
	paramtype2 = "facedir",
	is_ground_content = false,
	groups = {cracky = 3},
	on_construct = function(pos)
		local inv = minetest.get_meta(pos):get_inventory()
		inv:set_size("craft", 9)
		inv:set_width("craft", 3)
		inv:set_size("craftpreview", 1)
		update_preview(pos)
	end,
	on_rightclick = function(pos, node, clicker, itemstack)
		if clicker and clicker:is_player() then show_table(clicker, pos) end
		return itemstack
	end,
	allow_metadata_inventory_put = function(pos, listname, index, stack, player)
		if listname == "craft" then return stack:get_count() end
		return 0
	end,
	allow_metadata_inventory_take = function(pos, listname, index, stack, player)
		if listname == "craftpreview" or listname == "craft" then
			return stack:get_count()
		end
		return 0
	end,
	allow_metadata_inventory_move = function(pos, from_list, from_index, to_list, to_index, count, player)
		if from_list == "craftpreview" or to_list == "craftpreview" then return 0 end
		-- Permite tanto meter ingredientes en la mesa como sacarlos de vuelta.
		if from_list == "craft" or to_list == "craft" then return count end
		return 0
	end,
	on_metadata_inventory_put = function(pos, listname, index, stack, player)
		update_preview(pos)
		if player and player:is_player() then show_table(player, pos) end
	end,
	on_metadata_inventory_take = function(pos, listname, index, stack, player)
		if listname == "craftpreview" then
			consume_recipe(pos, player, stack)
		else
			update_preview(pos)
		end
		if player and player:is_player() then show_table(player, pos) end
	end,
	on_metadata_inventory_move = function(pos, from_list, from_index, to_list, to_index, count, player)
		update_preview(pos)
		if player and player:is_player() then show_table(player, pos) end
	end,
	on_destruct = function(pos)
		local inv = minetest.get_meta(pos):get_inventory()
		for i = 1, 9 do
			local stack = inv:get_stack("craft", i)
			if not stack:is_empty() then minetest.add_item(pos, stack) end
		end
	end,
})

minetest.register_on_player_receive_fields(function(player, formname, fields)
	if formname ~= STATION_FORM then return false end
	local name = player:get_player_name()
	local pos = station_sessions[name]
	if fields.open_recipe_book and pos and _G.nexora_ui
		and type(_G.nexora_ui.show_recipe_book) == "function" then
		local node = minetest.get_node_or_nil(pos)
		if node and node.name == modname .. ":crafting_table" then
			local station_inv = minetest.get_meta(pos):get_inventory()
			_G.nexora_ui.show_recipe_book(player, station_inv, function(current_player)
				show_table(current_player, pos)
			end)
		end
		return true
	end
	if fields.quit then station_sessions[name] = nil end
	return true
end)

minetest.register_on_leaveplayer(function(player)
	station_sessions[player:get_player_name()] = nil
end)

minetest.log("action", "[NEXORA] Mesa 3x3 con vista previa, consumo y libro de recetas cargada.")