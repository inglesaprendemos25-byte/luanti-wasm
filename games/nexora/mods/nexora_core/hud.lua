-- NEXORA HUD: módulo único de renderizado.
-- Los IDs se registran por jugador; se validan vectores y se limpian al salir.
local players, warned = {}, {}
local function clamp(v, lo, hi) v=tonumber(v) or lo; return math.max(lo, math.min(hi, v)) end
local function vec(v, d)
	v=type(v)=="table" and v or {}; d=d or {x=0,y=0}
	return {x=tonumber(v.x) or d.x, y=tonumber(v.y) or d.y}
end
local function clean(def)
	local out={}; for k,v in pairs(def or {}) do out[k]=v end
	out.position=vec(out.position); out.alignment=vec(out.alignment); out.offset=vec(out.offset)
	if out.scale then out.scale=vec(out.scale,{x=1,y=1}) end
	if out.size then out.size=vec(out.size,{x=1,y=1}) end
	return out
end
local function registry(player)
	local name=player:get_player_name(); players[name]=players[name] or {}; return players[name],name
end
local function ensure(player,key,def)
	if not player or not player:is_player() then return nil end
	local ids,name=registry(player)
	if ids[key] then
		local ok,existing=pcall(function() return player:hud_get(ids[key]) end)
		if ok and existing then return ids[key] end
		ids[key]=nil
	end
	local ok,id=pcall(function() return player:hud_add(clean(def)) end)
	if not ok or not id then
		local warning=name..":"..key
		if not warned[warning] then minetest.log("error","[NEXORA HUD] No se pudo crear "..key..": "..tostring(id)); warned[warning]=true end
		return nil
	end
	ids[key]=id; return id
end
local function change(player,key,field,value)
	local ids=players[player:get_player_name()]; local id=ids and ids[key]; if not id then return end
	if field=="position" or field=="alignment" or field=="offset" then value=vec(value) end
	if field=="scale" or field=="size" then value=vec(value,{x=1,y=1}) end
	local ok,err=pcall(function() player:hud_change(id,field,value) end)
	if not ok then
		local warning=player:get_player_name()..":"..key..":"..field
		if not warned[warning] then minetest.log("warning","[NEXORA HUD] No se pudo cambiar "..key..": "..tostring(err)); warned[warning]=true end
	end
end
local function remove(player,key)
	local ids=players[player:get_player_name()]; local id=ids and ids[key]
	if id then pcall(function() player:hud_remove(id) end); ids[key]=nil end
end
local function image(player,key,texture,pos,align,offset,z,scale)
	ensure(player,key,{hud_elem_type="image",position=pos,alignment=align or {x=0,y=0},
		offset=offset or {x=0,y=0},scale=scale or {x=1,y=1},text=texture,
		z_index=z or 10,name="NEXORA "..key})
	-- ensure() conserva el ID; cambiar text actualiza corazones, hambre y efectos en vivo.
	change(player,key,"text",texture)
end
local function label(player,key,value,pos,align,offset,color,size,z)
	ensure(player,key,{hud_elem_type="text",position=pos,alignment=align or {x=0,y=0},
		offset=offset or {x=0,y=0},text=tostring(value or ""),number=color or 0xF4F7FA,
		size=size or {x=1,y=1},z_index=z or 20,name="NEXORA "..key})
	change(player,key,"text",tostring(value or ""))
end
local function bar(player,key,full,empty,value,total,pos,align,offset,size,z)
	ensure(player,key,{hud_elem_type="statbar",position=pos,alignment=align or {x=0,y=-1},
		offset=offset or {x=0,y=0},direction=0,text=full,text2=empty,
		number=clamp(value,0,total),item=total,size=size or {x=10,y=8},
		z_index=z or 15,name="NEXORA "..key})
	change(player,key,"number",clamp(value,0,total))
end
local function panel(player,key,texture,pos,align,offset) image(player,key,texture,pos,align,offset,-10) end
local function icon_for(value,slot,full,half,empty)
	local n=clamp(value,0,20)/2
	if n>=slot then return full elseif n>=slot-0.5 then return half end
	return empty
end
local function icon_row(player,prefix,value,left,y,full,half,empty,desc,scale)
	local pos,align={x=0.5,y=1},{x=0,y=-1}
	for slot=1,10 do
		local key=prefix.."_"..string.format("%02d",slot)
		image(player,key,icon_for(value,slot,full,half,empty),pos,align,
			{x=left+(slot-1)*22,y=y},16,{x=scale or 1,y=scale or 1})
	end
end

local function draw_coords(player,data)
	local pos={x=0,y=0}; local p=data.position or {}
	local value=string.format("X  %d     Y  %d     Z  %d",
		math.floor((tonumber(p.x) or 0)+0.5),math.floor((tonumber(p.y) or 0)+0.5),
		math.floor((tonumber(p.z) or 0)+0.5))
	image(player,"coords_panel","nexora_hud_coords_gloss.png",pos,pos,{x=12,y=12},-10)
	-- Padding: texto después del pin, sin acercarse al borde derecho.
	label(player,"coords_title","COORDENADAS",pos,pos,{x=116,y=35},0xF4F7FA)
	label(player,"coords_values",value,pos,pos,{x=116,y=69},0xD5E6F0,{x=1.05,y=1})
end
local function draw_mission(player,data)
	local pos,align={x=0,y=0},{x=0,y=0}
	panel(player,"panel_mission","nexora_hud_panel_mission.png",pos,align,{x=12,y=130})
	local target=math.max(1,math.floor(tonumber(data.mission_target) or 10))
	local progress=clamp(math.floor(tonumber(data.mission_progress) or 0),0,target)
	label(player,"mission_heading","MISION ACTIVA",pos,align,{x=28,y=151},0xF4F7FA)
	label(player,"mission_title",data.mission_title or "EXCAVA 10 BLOQUES",pos,align,{x=28,y=177},0xD5E6F0)
	label(player,"mission_progress_text",string.format("%d / %d BLOQUES",progress,target),
		pos,align,{x=28,y=201},0x9FD9F0,{x=0.85,y=1})
	bar(player,"mission_progress_bar","nexora_hud_energy_full.png","nexora_hud_energy_empty.png",
		math.floor(progress/target*10+0.5),10,pos,align,{x=154,y=199},{x=8,y=6},18)
end
local function draw_compass(player)
	local pos={x=0.93,y=0.125}
	ensure(player,"compass_rose",{hud_elem_type="image",position=pos,alignment={x=0,y=0},
		offset={x=0,y=0},scale={x=2,y=2},text="nexora_hud_compass_rose.png",
		z_index=5,name="NEXORA minimap compass rose"})
	ensure(player,"compass_needle",{hud_elem_type="compass",position=pos,alignment={x=0,y=0},
		offset={x=0,y=0},direction=0,text="nexora_hud_compass_needle.png",
		size={x=128,y=128},z_index=6,name="NEXORA minimap compass needle"})
end
local function draw_world(player,data)
	local pos,align={x=1,y=0.19},{x=-1,y=1}
	panel(player,"panel_world","nexora_hud_panel_world.png",pos,align,{x=-12,y=10})
	local biome=tostring(data.biome or "Desconocido"); if #biome>18 then biome=string.sub(biome,1,18) end
	local coordinates=data.position or {}
	local position_text=string.format("POS  X %d   Z %d",
		math.floor((tonumber(coordinates.x) or 0)+0.5),math.floor((tonumber(coordinates.z) or 0)+0.5))
	label(player,"world_biome","BIOMA  "..biome,pos,align,{x=-226,y=32},0xD5E6F0,{x=0.82,y=1})
	label(player,"world_position",position_text,pos,align,{x=-226,y=53},0x9FD9F0,{x=0.8,y=1})
end
local function draw_energy(player,data)
	local pos,align={x=1,y=0.30},{x=-1,y=1}
	panel(player,"panel_energy","nexora_hud_panel_meter.png",pos,align,{x=-12,y=8})
	image(player,"energy_icon","nexora_hud_energy_gloss.png",pos,align,{x=-260,y=23},20)
	label(player,"energy_label","ENERGIA",pos,align,{x=-225,y=25},0xF4F7FA,{x=0.9,y=1})
	label(player,"energy_value",string.format("%d%%",math.floor(clamp(data.energy,0,100)+0.5)),
		pos,align,{x=-70,y=25},0xD5E6F0,{x=0.9,y=1})
	bar(player,"energy_bar","nexora_hud_energy_full.png","nexora_hud_energy_empty.png",
		math.floor(clamp(data.energy,0,100)/10+0.5),10,pos,align,{x=-206,y=53},{x=10,y=8},20)
end
local function draw_temperature(player,data)
	local pos,align={x=1,y=0.43},{x=-1,y=1}
	panel(player,"panel_temperature","nexora_hud_panel_meter.png",pos,align,{x=-12,y=8})
	image(player,"temperature_icon","nexora_hud_temperature_gloss.png",pos,align,{x=-260,y=23},20)
	label(player,"temperature_label","TEMPERATURA",pos,align,{x=-225,y=25},0xF4F7FA,{x=0.82,y=1})
	label(player,"temperature_value",string.format("%d °C",math.floor(tonumber(data.temperature_c) or 20)),
		pos,align,{x=-78,y=25},0xD5E6F0,{x=0.9,y=1})
	image(player,"temperature_gradient","nexora_hud_temperature_gradient.png",pos,align,{x=-222,y=54},20)
	local marker=-222+math.floor(clamp(data.temperature,0,100)*1.27+0.5)
	image(player,"temperature_marker","nexora_hud_temperature_marker.png",pos,align,{x=marker,y=49},30)
end
local function draw_effects(player,data)
	local pos,align={x=1,y=0.59},{x=-1,y=1}
	panel(player,"panel_effects","nexora_hud_panel_effects.png",pos,align,{x=-12,y=8})
	label(player,"effects_heading","EFECTOS ACTIVOS",pos,align,{x=-202,y=25},0xF4F7FA,{x=0.9,y=1})
	local effects=type(data.effects)=="table" and data.effects or {}
	if #effects==0 then
		label(player,"effects_empty","Sin efectos activos",pos,align,{x=-202,y=54},0xAFC3D0,{x=0.85,y=1})
		for i=1,3 do remove(player,"effect_icon_"..i); remove(player,"effect_text_"..i) end
		return
	end
	remove(player,"effects_empty")
	for i=1,3 do
		local item=effects[i]; local ik,tk="effect_icon_"..i,"effect_text_"..i
		if item then
			local y=48+(i-1)*22
			image(player,ik,tostring(item.icon or "nexora_hud_bolt.png"),pos,align,{x=-204,y=y},20)
			local name=tostring(item.label or "Efecto"); if #name>16 then name=string.sub(name,1,16) end
			label(player,tk,string.format("%s  %02ds",name,math.max(0,math.ceil(tonumber(item.remaining) or 0))),
				pos,align,{x=-180,y=y+5},0xD5E6F0,{x=0.82,y=1})
		else remove(player,ik); remove(player,tk) end
	end
end
local function draw_bottom(player,data)
	icon_row(player,"health_icon",data.health,-245,-137,
		"nexora_hud_heart_full_gloss.png","nexora_hud_heart_half_gloss.png","nexora_hud_heart_empty_gloss.png","vida")
	icon_row(player,"hunger_icon",data.hunger,20,-137,
		"nexora_hud_food_full_gloss.png","nexora_hud_food_half_gloss.png","nexora_hud_food_empty_gloss.png","hambre")
	icon_row(player,"armor_icon",data.armor,-245,-165,
		"nexora_hud_armor_full_gloss.png","nexora_hud_armor_half_gloss.png","nexora_hud_armor_empty_gloss.png","armadura")
	icon_row(player,"hydration_icon",data.hydration,-110,-193,
		"nexora_hud_drop_full.png","nexora_hud_drop_half.png","nexora_hud_drop_empty.png","hidratacion",1.25)
	if data.underwater then
		local max=math.max(1,tonumber(data.breath_max) or 11)
		local n=math.floor(clamp(data.breath,0,max)/max*11+0.5)
		bar(player,"oxygen_bar","nexora_hud_oxygen_full_gloss.png","nexora_hud_oxygen_empty_gloss.png",
			n,11,{x=0.5,y=1},{x=0,y=-1},{x=20,y=-165},{x=22,y=22},18)
	else remove(player,"oxygen_bar") end
	bar(player,"experience_bar","nexora_hud_xp_full.png","nexora_hud_xp_empty.png",
		clamp(data.experience,0,20),20,{x=0.5,y=1},{x=0,y=-1},{x=0,y=-105},{x=10,y=4},10)
	label(player,"level_text",string.format("NIVEL %02d",math.max(1,math.floor(tonumber(data.level) or 1))),
		{x=0.5,y=1},{x=0,y=-1},{x=0,y=-126},0xEAF2F7,{x=0.9,y=1},20)
end

local api={}
function api.update(player,data)
	if not player or not player:is_player() or type(data)~="table" then return false end
	data.health,data.hunger=clamp(data.health,0,20),clamp(data.hunger,0,20)
	data.hydration,data.armor=clamp(data.hydration,0,20),clamp(data.armor,0,20)
	data.energy,data.temperature=clamp(data.energy,0,100),clamp(data.temperature,0,100)
	draw_coords(player,data); draw_mission(player,data); draw_compass(player)
	draw_world(player,data); draw_energy(player,data); draw_temperature(player,data)
	draw_effects(player,data); draw_bottom(player,data)
	return true
end
function api.cleanup(player)
	if not player or not player:is_player() then return false end
	local name=player:get_player_name(); local ids=players[name]
	if ids then for _,id in pairs(ids) do pcall(function() player:hud_remove(id) end) end end
	players[name]=nil
	for key in pairs(warned) do if string.sub(key,1,#name+1)==name..":" then warned[key]=nil end end
	return true
end
_G.nexora_hud_api=api
minetest.log("action","[NEXORA HUD] Renderer modular cargado.")
