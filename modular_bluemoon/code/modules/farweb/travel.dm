/datum/farweb_scenario/proc/relocate_dock(obj/docking_port/stationary/port, turf/destination, underlying_area)
	if(QDELETED(port) || !destination)
		return FALSE
	var/obj/docking_port/mobile/ship = port.get_docked()
	if(!ship)
		port.forceMove(destination)
		port.area_type = underlying_area
		return TRUE
	var/turf/origin = get_turf(port)
	// Временный причал сохраняет исходную область под уже пристыкованным шаттлом.
	var/obj/docking_port/stationary/temporary = new(origin)
	temporary.area_type = port.area_type
	temporary.dir = port.dir
	temporary.width = port.width
	temporary.height = port.height
	temporary.dwidth = port.dwidth
	temporary.dheight = port.dheight
	var/previous_area = port.area_type
	port.area_type = underlying_area
	port.forceMove(destination)
	var/result = ship.initiate_docking(port)
	if(result != DOCKING_SUCCESS)
		port.forceMove(origin)
		port.area_type = previous_area
	qdel(temporary, force = TRUE)
	return result == DOCKING_SUCCESS

/datum/farweb_scenario/proc/restore_docks()
	var/restored = TRUE
	for(var/port_id in previous_docks)
		var/obj/docking_port/stationary/port = SSshuttle.getDock(port_id)
		var/list/previous = previous_docks[port_id]
		if(!relocate_dock(port, previous["turf"], previous["area"]))
			restored = FALSE
			message_admins("Farweb: проверьте исходный причал [port_id] через Shuttle Manipulator.")
	if(restored)
		previous_docks.Cut()
	return restored

/obj/structure/farweb_passage
	name = "caravan passage"
	desc = "Дорога между городом и караванным двором. Нажмите, чтобы пройти вместе с тем, кого вы тащите."
	icon = 'icons/obj/stationobjs.dmi'
	icon_state = "signpost"
	anchored = TRUE
	var/destination = "harbour"

/obj/structure/farweb_passage/on_attack_hand(mob/user, act_intent = user.a_intent, unarmed_attack_flags)
	var/datum/farweb_scenario/scenario = SSstation.farweb
	if(!scenario?.active || !isliving(user) || !user.Adjacent(src) || user.incapacitated())
		return
	var/turf/landing
	if(destination == "harbour")
		landing = locate(100, 21, scenario.first_z + scenario.level_count - 1)
	else
		var/list/points = scenario.spawn_points["farweb_town_entrance"]
		landing = points?[1]
	if(!landing || landing.density || !do_after(user, 3 SECONDS, target = src))
		return
	if(QDELETED(user) || QDELETED(src) || !scenario.active || !user.Adjacent(src) || user.incapacitated())
		return
	user.zMove(null, landing, ZMOVE_CHECK_PULLEDBY|ZMOVE_ALLOW_BUCKLED|ZMOVE_INCLUDE_PULLED)

/obj/structure/farweb_passage/attack_paw(mob/user)
	return on_attack_hand(user)

/datum/farweb_scenario/proc/validate_docks()
	if(length(dock_points) != 3)
		return FALSE
	var/list/occupied = list()
	for(var/port_id in dock_points)
		var/obj/docking_port/stationary/port = SSshuttle.getDock(port_id)
		var/turf/destination = dock_points[port_id]
		if(!port || !destination)
			return FALSE
		var/obj/docking_port/shape = port.get_docked()
		if(!shape)
			switch(port_id)
				if("emergency_home")
					shape = SSshuttle.emergency
				if("supply_home")
					shape = SSshuttle.supply
				if("arrivals_stationary")
					shape = SSshuttle.arrivals
		if(!shape || !shape.width || !shape.height)
			return FALSE
		var/list/bounds = shape.return_coords(destination.x, destination.y, port.dir)
		if(min(bounds[1], bounds[3]) < 1 || min(bounds[2], bounds[4]) < 1 \
			|| max(bounds[1], bounds[3]) > map_width || max(bounds[2], bounds[4]) > map_height)
			return FALSE
		for(var/turf/landing as anything in shape.return_ordered_turfs(destination.x, destination.y, destination.z, port.dir))
			if(!landing || !istype(get_area(landing), /area/farweb/harbour) || (landing in occupied))
				return FALSE
			occupied[landing] = TRUE
			if(locate(/obj/structure) in landing)
				return FALSE
			if(locate(/obj/machinery) in landing)
				return FALSE
	return TRUE
