GLOBAL_LIST_EMPTY(farweb_markers)

/obj/effect/farweb_spawn
	name = "Farweb spawn"
	invisibility = INVISIBILITY_ABSTRACT
	var/job_title = "Assistant"

/obj/effect/farweb_spawn/Initialize(mapload)
	. = ..()
	GLOB.farweb_markers += src

/obj/effect/farweb_spawn/Destroy()
	GLOB.farweb_markers -= src
	return ..()

/obj/effect/farweb_dock
	parent_type = /obj/effect/farweb_spawn
	name = "Farweb dock"
	var/port_id

/obj/structure/ladder/farweb
	name = "old stairway"
	desc = "Старая лестница между этажами. Нажмите на неё, чтобы подняться или спуститься вместе с тем, кого вы тащите."

/turf/closed/indestructible/farweb_rock
	name = "bedrock"
	desc = "Толща породы вокруг старого города."
	icon = 'icons/turf/walls/rock_wall.dmi'
	icon_state = "rock"
	baseturfs = /turf/closed/indestructible/farweb_rock

/turf/open/water/farweb
	name = "river water"
	desc = "Холодная мелкая вода подземной реки."
	initial_gas_mix = OPENTURF_DEFAULT_ATMOS
	planetary_atmos = FALSE
	baseturfs = /turf/open/floor/plating/dirt

/area/farweb/harbour
	name = "Caravan Yard"

/obj/structure/farweb_relic
	name = "unrestored relic"
	desc = "Остатки предмета старого мира. Это декорация: его исходная механика ещё не восстановлена."
	icon = 'icons/obj/storage.dmi'
	icon_state = "box"
	anchored = TRUE
	density = FALSE

/obj/structure/farweb_lamp
	name = "lantern"
	desc = "Тусклый фонарь освещает старую кладку."
	icon = 'icons/obj/lighting.dmi'
	icon_state = "lantern-on"
	anchored = TRUE
	light_range = 4
	light_power = 0.7
	light_color = LIGHT_COLOR_FIRE

/obj/structure/farweb_lamp/hearth
	name = "hearth"
	desc = "Угли в каменном очаге дают тёплый свет."
	icon = 'icons/obj/smith.dmi'
	icon_state = "furnace1"

/obj/structure/farweb_well
	parent_type = /obj/structure/reagent_dispensers/watertank
	name = "well"
	desc = "Городской запас питьевой воды. Подставьте открытую ёмкость. Запас конечен; пополняйте его привозной водой."
	anchored = TRUE

/obj/structure/farweb_furnace
	parent_type = /obj/structure/furnace
	name = "charcoal furnace"
	desc = "Кузнечная печь. Доски служат топливом; нагретый слиток можно обрабатывать на наковальне."

/obj/structure/farweb_furnace/attackby(obj/item/W, mob/user, params)
	if(istype(W, /obj/item/stack/sheet/mineral/wood))
		var/obj/item/stack/sheet/mineral/wood/wood = W
		if(reagents.total_volume >= reagents.maximum_volume)
			to_chat(user, span_warning("В печи уже достаточно топлива."))
			return
		if(wood.use(1))
			reagents.add_reagent(/datum/reagent/fuel, 50)
			to_chat(user, span_notice("Вы подкладываете дрова в печь."))
		return
	if(istype(W, /obj/item/ingot))
		var/obj/item/ingot/ingot = W
		if(!reagents.has_reagent(/datum/reagent/fuel, 1))
			to_chat(user, span_warning("Сначала подложите топливо."))
			return
		ingot.workability = "shapeable"
		to_chat(user, span_notice("Вы нагреваете слиток. Для работы с ним нужны жаростойкие перчатки."))
		return
	return ..()

/obj/structure/farweb_anvil
	parent_type = /obj/structure/anvil/obtainable
	name = "town anvil"
	desc = "Наковальня для нагретых слитков. Положите слиток, затем работайте кузнечным молотом. Рецепты есть в путеводителе."

/obj/structure/closet/crate/farweb_supplies
	name = "travellers' supplies"
	desc = "Общий запас для первых жителей. Вода и материалы пригодятся мастерским, медикаменты — лазарету."

/obj/structure/closet/crate/farweb_supplies/PopulateContents()
	..()
	new /obj/item/storage/firstaid/regular(src)
	new /obj/item/stack/sheet/metal/twenty(src)
	new /obj/item/stack/sheet/mineral/wood/twenty(src)
	new /obj/item/ingot/iron(src)
	new /obj/item/ingot/iron(src)
	new /obj/item/melee/smith/hammer(src)
	new /obj/item/clothing/gloves/mittens(src)
	new /obj/item/storage/toolbox/mechanical(src)
	new /obj/item/storage/bag/plants(src)
	new /obj/item/seeds/wheat(src)
	new /obj/item/seeds/potato(src)
	new /obj/item/reagent_containers/glass/bucket(src)
	new /obj/item/book/manual/farweb(src)

/turf/open/floor/stone
	name = "stone floor"
	desc = "Каменные плиты старого города."
	icon_state = "stone_floor"

/obj/machinery/telecomms/allinone/farweb
	name = "city relay"
	desc = "Связной узел города и караванного двора. Сохраняет частоты и доступы штатных гарнитур."

/obj/machinery/telecomms/allinone/farweb/receive_signal(datum/signal/subspace/signal)
	var/datum/farweb_scenario/scenario = SSstation.farweb
	if(istype(signal) && scenario?.active && on && is_freq_listening(signal) \
		&& signal.transmission_method == TRANSMISSION_SUBSPACE && !signal.data["done"])
		var/from_city = FALSE
		for(var/level in signal.levels)
			if(level >= scenario.first_z && level < scenario.first_z + scenario.level_count)
				from_city = TRUE
				break
		if(from_city)
			for(var/city_z in scenario.first_z to scenario.first_z + scenario.level_count - 1)
				signal.levels |= city_z
	return ..()
