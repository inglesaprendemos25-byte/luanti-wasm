-- NEXORA CORE: bioma marino y costero.
-- Bloques, plantas, palmeras y fauna acuática ligera para el mundo procedural.

local modname = minetest.get_current_modname() or "nexora_core"

local function register_block(id, description, texture, groups)
	minetest.register_node(modname .. ":" .. id, {
		description = description,
		tiles = {texture},
		is_ground_content = true,
		groups = groups or {cracky = 3},
		drop = modname .. ":" .. id,
	})
end

local function register_plant(id, description, texture, extra)
	local def = {
		description = description,
		drawtype = "plantlike",
		tiles = {texture},
		inventory_image = texture,
		wield_image = texture,
		use_texture_alpha = "clip",
		paramtype = "light",
		sunlight_propagates = true,
		walkable = false,
		buildable_to = true,
		waving = 1,
		selection_box = {
			type = "fixed",
			fixed = {-0.34, -0.5, -0.34, 0.34, 0.42, 0.34},
		},
		groups = {snappy = 3, flora = 1, attached_node = 1},
		drop = modname .. ":" .. id,
	}
	if extra then
		for key, value in pairs(extra) do def[key] = value end
	end
	minetest.register_node(modname .. ":" .. id, def)
end

register_block("mar_sand", "Arena clara de playa", "nexora_mar_arena_clara.png", {crumbly = 3, sand = 1})
register_block("mar_sand_granulated", "Arena granulada", "nexora_mar_arena_granulada.png", {crumbly = 3, sand = 1})
register_block("mar_littoral_rock", "Roca del litoral", "nexora_mar_roca_litoral.png", {cracky = 3, stone = 1})
register_block("mar_sand_wet", "Arena húmeda del fondo marino", "nexora_mar_arena_humeda.png", {crumbly = 3, sand = 1})
register_block("mar_sand_shells", "Arena con conchas", "nexora_mar_arena_con_conchas.png", {crumbly = 3, sand = 1})
register_block("mar_sea_rock", "Roca marina", "nexora_mar_roca_marina.png", {cracky = 3, stone = 1})
register_block("mar_reef_rock", "Roca coralina", "nexora_mar_roca_coralina.png", {cracky = 3, stone = 1})
register_block("mar_coral_red", "Coral rojo", "nexora_mar_coral_rojo.png", {cracky = 3, coral = 1})
register_block("mar_coral_blue", "Coral azul", "nexora_mar_coral_azul.png", {cracky = 3, coral = 1})
register_block("mar_sponge", "Esponja marina", "nexora_mar_esponja_marina.png", {crumbly = 3, sponge = 1})
register_block("mar_driftwood", "Madera arrastrada por el mar", "nexora_mar_madera_arrastrada.png", {choppy = 3, wood = 1})
register_block("mar_mangrove_roots", "Raíces de manglar", "nexora_mar_raices_manglar.png", {choppy = 3, wood = 1})

register_plant("mar_seagrass", "Hierba marina", "nexora_mar_pasto_marino.png")
register_plant("mar_kelp", "Kelp", "nexora_mar_kelp.png")
register_plant("mar_algae", "Alga verde", "nexora_mar_alga_verde.png")
register_plant("mar_anemone", "Anémona marina", "nexora_mar_anemona_marina.png")
register_plant("mar_sea_fern", "Helecho marino", "nexora_mar_helecho_marino.png")
register_plant("mar_coastal_grass", "Hierba de costa", "nexora_mar_hierba_costa.png")
register_plant("mar_coastal_shrub", "Arbusto costero", "nexora_mar_arbusto_costero.png")
register_plant("mar_shell", "Concha de playa", "nexora_mar_concha.png")
register_plant("mar_sea_star", "Estrella de mar", "nexora_mar_estrella_mar.png")
register_plant("mar_sea_foam", "Espuma de ola", "nexora_mar_espuma_ola.png")

minetest.register_node(modname .. ":mar_palm_log", {
	description = "Tronco de palmera",
	tiles = {
		"nexora_mar_palmera_tronco_superior.png",
		"nexora_mar_palmera_tronco_superior.png",
		"nexora_mar_palmera_tronco_lateral.png",
		"nexora_mar_palmera_tronco_lateral.png",
		"nexora_mar_palmera_tronco_lateral.png",
		"nexora_mar_palmera_tronco_lateral.png",
	},
	paramtype2 = "facedir",
	is_ground_content = false,
	groups = {choppy = 2, tree = 1},
})
minetest.register_node(modname .. ":mar_palm_leaves", {
	description = "Copa de palmera",
	drawtype = "allfaces_optional",
	tiles = {"nexora_mar_palmera_copa.png"},
	use_texture_alpha = "clip",
	paramtype = "light",
	sunlight_propagates = true,
	is_ground_content = false,
	waving = 1,
	groups = {snappy = 3, leafdecay = 3, leaves = 1},
})
minetest.register_node(modname .. ":mar_palm_leaf", {
	description = "Hoja de palmera",
	drawtype = "plantlike",
	tiles = {"nexora_mar_hoja_palmera.png"},
	inventory_image = "nexora_mar_hoja_palmera.png",
	wield_image = "nexora_mar_hoja_palmera.png",
	use_texture_alpha = "clip",
	paramtype = "light",
	sunlight_propagates = true,
	walkable = false,
	buildable_to = true,
	waving = 1,
	groups = {snappy = 3, flora = 1},
})

minetest.register_craftitem(modname .. ":mar_coconut_item", {
	description = "Coco",
	inventory_image = "nexora_mar_coco.png",
	stack_max = 99,
})
register_plant("mar_coconut", "Coco de palmera", "nexora_mar_coco.png", {
	drop = modname .. ":mar_coconut_item",
})

local function count_sea_life(pos, radius)
	local count = 0
	for _, object in ipairs(minetest.get_objects_inside_radius(pos, radius)) do
		local entity = object:get_luaentity()
		if entity and entity.nexora_sea_life then count = count + 1 end
	end
	return count
end

local function register_swimmer(id, description, texture, speed, size, catchable)
	local catch_item = modname .. ":" .. id .. "_item"
	if catchable then
		minetest.register_craftitem(catch_item, {
			description = description .. " (capturado)",
			inventory_image = texture,
			stack_max = 20,
		})
	end
	minetest.register_entity(modname .. ":" .. id, {
		description = description,
		nexora_sea_life = true,
		initial_properties = {
			physical = false,
			collide_with_objects = false,
			collisionbox = {0, 0, 0, 0, 0, 0},
			selectionbox = {-0.25, -0.25, -0.25, 0.25, 0.25, 0.25},
			visual = "sprite",
			visual_size = {x = size, y = size},
			textures = {texture},
			use_texture_alpha = true,
			backface_culling = false,
			pointable = catchable == true,
			static_save = false,
		},
		on_rightclick = catchable and function(self, clicker)
			if not clicker or not clicker:is_player() then return end
			local inv = clicker:get_inventory()
			if not inv then return end
			local leftover = inv:add_item("main", catch_item)
			if leftover:is_empty() then
				self.object:remove()
			else
				minetest.chat_send_player(clicker:get_player_name(), "No tienes espacio para guardar este pez.")
			end
		end or nil,
		on_activate = function(self)
			self.heading = math.random() * math.pi * 2
			self.turn_timer = 0
		end,
		on_step = function(self, dtime)
			local pos = self.object:get_pos()
			if not pos then return end
			local node = minetest.get_node_or_nil({
				x = math.floor(pos.x + 0.5),
				y = math.floor(pos.y + 0.5),
				z = math.floor(pos.z + 0.5),
			})
			if not node or minetest.get_item_group(node.name, "water") == 0 then
				self.object:remove()
				return
			end
			self.turn_timer = self.turn_timer + dtime
			if self.turn_timer >= 3.5 then
				self.turn_timer = 0
				self.heading = self.heading + (math.random() - 0.5) * 2.0
			end
			self.object:set_velocity({
				x = math.cos(self.heading) * speed,
				y = math.sin(self.turn_timer * 0.8) * 0.035,
				z = math.sin(self.heading) * speed,
			})
			self.object:set_yaw(self.heading)
		end,
	})
end

register_swimmer("mar_fish_clown", "Pez payaso", "nexora_mar_pez_payaso.png", 0.65, 0.58, true)
register_swimmer("mar_fish_blue", "Pez azul", "nexora_mar_pez_azul.png", 0.75, 0.58, true)
register_swimmer("mar_fish_tropical", "Pez tropical", "nexora_mar_pez_tropical.png", 0.55, 0.62, true)
register_swimmer("mar_fish_puffer", "Pez globo", "nexora_mar_pez_globo.png", 0.38, 0.66, true)
register_swimmer("mar_turtle", "Tortuga marina", "nexora_mar_tortuga_marina.png", 0.28, 1.05)

minetest.register_entity(modname .. ":mar_crab", {
	nexora_sea_life = true,
	initial_properties = {
		physical = false,
		collide_with_objects = false,
		collisionbox = {0, 0, 0, 0, 0, 0},
		visual = "sprite",
		visual_size = {x = 0.52, y = 0.42},
		textures = {"nexora_mar_cangrejo.png"},
		use_texture_alpha = true,
		backface_culling = false,
		pointable = false,
		static_save = false,
	},
	on_activate = function(self)
		self.heading = math.random() * math.pi * 2
		self.turn_timer = 0
	end,
	on_step = function(self, dtime)
		local pos = self.object:get_pos()
		if not pos then return end
		local ground = minetest.get_node_or_nil({
			x = math.floor(pos.x + 0.5),
			y = math.floor(pos.y - 0.1),
			z = math.floor(pos.z + 0.5),
		})
		if not ground or minetest.get_item_group(ground.name, "sand") == 0 then
			self.object:remove()
			return
		end
		self.turn_timer = self.turn_timer + dtime
		if self.turn_timer >= 2.8 then
			self.turn_timer = 0
			self.heading = self.heading + (math.random() - 0.5) * 2.4
		end
		self.object:set_velocity({
			x = math.cos(self.heading) * 0.18,
			y = 0,
			z = math.sin(self.heading) * 0.18,
		})
		self.object:set_yaw(self.heading)
	end,
})

minetest.register_abm({
	label = "NEXORA: peces y tortugas del océano",
	nodenames = {modname .. ":water_source"},
	interval = 22,
	chance = 12,
	catch_up = false,
	action = function(pos)
		local above = minetest.get_node_or_nil({x = pos.x, y = pos.y + 1, z = pos.z})
		if not above or above.name ~= "air" then return end
		if count_sea_life(pos, 18) >= 5 then return end
		local spawn_pos = {
			x = pos.x + math.random(-4, 4),
			y = pos.y - math.random(2, 4),
			z = pos.z + math.random(-4, 4),
		}
		local water = minetest.get_node_or_nil(spawn_pos)
		if not water or minetest.get_item_group(water.name, "water") == 0 then return end
		local species = {
			modname .. ":mar_fish_clown",
			modname .. ":mar_fish_blue",
			modname .. ":mar_fish_tropical",
			modname .. ":mar_fish_puffer",
		}
		if math.random(1, 45) == 1 then
			minetest.add_entity(spawn_pos, modname .. ":mar_turtle")
		else
			minetest.add_entity(spawn_pos, species[math.random(1, #species)])
		end
	end,
})

minetest.register_abm({
	label = "NEXORA: cangrejos en la playa",
	nodenames = {modname .. ":mar_sand"},
	interval = 30,
	chance = 90,
	catch_up = false,
	action = function(pos)
		if count_sea_life(pos, 10) >= 2 then return end
		local above = minetest.get_node_or_nil({x = pos.x, y = pos.y + 1, z = pos.z})
		if above and above.name == "air" then
			minetest.add_entity({x = pos.x, y = pos.y + 0.55, z = pos.z}, modname .. ":mar_crab")
		end
	end,
})

minetest.log("action", "[NEXORA] Bioma marino cargado: oceano, arrecifes, palmeras, peces, tortugas y cangrejos.")
