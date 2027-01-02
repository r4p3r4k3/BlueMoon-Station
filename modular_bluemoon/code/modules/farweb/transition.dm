/datum/farweb_scenario
	var/datum/map_config/previous_config
	var/previous_map_name
	var/previous_station_name
	var/previous_station_start
	var/list/previous_station_z_index
	var/list/previous_jobs
	var/list/previous_latejoin
	var/list/previous_traits
	var/list/previous_level_orbits
	var/list/previous_minimaps
	var/datum/minimap_group/previous_minimap
	var/datum/weakref/previous_orbital_body
	var/list/previous_orbital_levels
	var/previous_orbital_name

/datum/farweb_scenario/proc/activate()
	previous_config = SSmapping.config
	previous_map_name = SSmapping.stat_map_name
	previous_station_name = station_name()
	previous_station_start = SSmapping.station_start
	previous_station_z_index = SSmapping.z_to_station_z_index
	previous_jobs = list()
	previous_traits = list()
	previous_level_orbits = list()
	previous_latejoin = SSjob.latejoin_trackers
	previous_minimaps = SSminimaps.station_minimaps
	previous_minimap = SSminimaps.station_minimap
	// Старые миникарты нужны до оплаты, чтобы при отмене вернуть их без повторной отрисовки.
	SSminimaps.station_minimaps = list()
	SSminimaps.station_minimap = null
	for(var/datum/space_level/level as anything in SSmapping.z_list)
		previous_traits[level] = level.traits
		previous_level_orbits[level] = level.orbital_body
		level.traits = level.traits.Copy()
		if(level.z_value >= first_z && level.z_value < first_z + level_count)
			level.traits -= ZTRAIT_AWAY
			level.traits[ZTRAIT_STATION] = TRUE
		else
			level.traits -= ZTRAIT_STATION
	SSmapping.config = map_config
	SSmapping.stat_map_name = name
	SSmapping.station_start = first_z
	SSmapping.setup_station_z_index()
	set_station_name(name)
	var/datum/orbital_object/z_linked/station/body = astype(SSorbits.station_instance, /datum/orbital_object/z_linked/station)
	if(!QDELETED(body))
		previous_orbital_body = WEAKREF(body)
		previous_orbital_levels = body.linked_z_level
		previous_orbital_name = body.name
		for(var/datum/space_level/level as anything in body.linked_z_level)
			if(level.orbital_body == body)
				level.orbital_body = null
		body.linked_z_level = list()
		body.name = name
		for(var/z in SSmapping.levels_by_trait(ZTRAIT_STATION))
			var/datum/space_level/level = SSmapping.z_list[z]
			level.orbital_body = body
			body.link_to_z(level)
	for(var/datum/job/job as anything in SSjob.occupations)
		previous_jobs[job] = list("random" = job.random_spawns_possible, "points" = GLOB.jobspawn_overrides[job.title])
		GLOB.jobspawn_overrides[job.title] = spawn_points[job.title] || spawn_points["Assistant"]
		job.random_spawns_possible = FALSE
	var/list/arrival_points = spawn_points["Assistant"]
	SSjob.latejoin_trackers = arrival_points.Copy()
	RegisterSignal(SSdcs, COMSIG_GLOB_JOB_AFTER_SPAWN, PROC_REF(on_job_spawn))
	active = TRUE

/datum/farweb_scenario/proc/restore_activation()
	if(!previous_config)
		return
	active = FALSE
	UnregisterSignal(SSdcs, COMSIG_GLOB_JOB_AFTER_SPAWN)
	for(var/datum/job/job as anything in previous_jobs)
		var/list/previous = previous_jobs[job]
		job.random_spawns_possible = previous["random"]
		GLOB.jobspawn_overrides[job.title] = previous["points"]
	for(var/datum/space_level/level as anything in previous_traits)
		level.traits = previous_traits[level]
	SSmapping.config = previous_config
	SSmapping.stat_map_name = previous_map_name
	SSmapping.station_start = previous_station_start
	SSmapping.z_to_station_z_index = previous_station_z_index
	SSjob.latejoin_trackers = previous_latejoin
	set_station_name(previous_station_name)
	var/datum/orbital_object/z_linked/station/body = previous_orbital_body?.resolve()
	if(!QDELETED(body))
		for(var/datum/space_level/level as anything in body.linked_z_level)
			if(level.orbital_body == body)
				level.orbital_body = null
		body.linked_z_level = previous_orbital_levels
		body.name = previous_orbital_name
	for(var/datum/space_level/level as anything in previous_level_orbits)
		level.orbital_body = previous_level_orbits[level]
	var/list/loaded_minimaps = SSminimaps.station_minimaps
	var/datum/minimap_group/loaded_minimap = SSminimaps.station_minimap
	SSminimaps.station_minimaps = previous_minimaps
	SSminimaps.station_minimap = previous_minimap
	previous_minimaps = null
	previous_minimap = null
	SStgui.close_uis(loaded_minimap)
	qdel(loaded_minimap)
	QDEL_LIST(loaded_minimaps)
	clear_previous_state()

/datum/farweb_scenario/proc/clear_previous_state()
	// После оплаты картами владеет только подсистема; снимок прежнего оформления больше не нужен.
	if(previous_minimap)
		SStgui.close_uis(previous_minimap)
	QDEL_NULL(previous_minimap)
	QDEL_LIST(previous_minimaps)
	previous_minimaps = null
	previous_config = null
	previous_map_name = null
	previous_station_name = null
	previous_station_start = null
	previous_station_z_index = null
	previous_jobs = null
	previous_traits = null
	previous_level_orbits = null
	previous_latejoin = null
	previous_orbital_body = null
	previous_orbital_levels = null
	previous_orbital_name = null
