-- games/nexora/mods/nexora_core/inventory.lua
local modname = minetest.get_current_modname() or "nexora_core"

minetest.register_on_joinplayer(function(player)
	local inv = player:get_inventory()
	if inv then
		inv:set_size("main", 32)
	end

	if player.hud_set_hotbar_itemcount then
		player:hud_set_hotbar_itemcount(8)
	end

	-- Entrega un lote inicial solo si el inventario esta vacio
	if inv and inv:is_empty("main") then
		inv:add_item("main", modname .. ":pick_stone")
		inv:add_item("main", modname .. ":axe_stone")
		inv:add_item("main", modname .. ":shovel_stone")
		inv:add_item("main", modname .. ":wood 16")
		inv:add_item("main", modname .. ":nexora_block 16")
	end
end)

minetest.log("action", "[NEXORA] Inventario y barra rapida configurados")
