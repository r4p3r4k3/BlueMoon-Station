/datum/controller/subsystem/processing/station
	var/datum/farweb_scenario/farweb

/datum/farweb_scenario
	var/name = "Golden River"
	var/aspect_title = "Добро пожаловать в тёмное будущее"
	var/cost = 1000
	var/active = FALSE
	var/loading = FALSE
	var/load_failed = FALSE
	var/const/level_count = 9
	var/const/map_width = 200
	var/const/map_height = 200
	// Консервативный допуск к загрузке, а не измеренный расход этой карты.
	var/const/loading_reserve_mb = 1800
	var/first_z
	var/list/spawn_points = list()
	var/list/dock_points = list()
	var/list/previous_docks = list()
	var/datum/map_config/map_config
	var/lobby_html

/datum/farweb_scenario/New()
	. = ..()
	lobby_html = file2text('modular_bluemoon/code/modules/farweb/lobby.html')

/datum/farweb_scenario/Destroy()
	if(SSstation.farweb == src)
		SSstation.farweb = null
	spawn_points = null
	dock_points = null
	previous_docks = null
	if(!active)
		QDEL_NULL(map_config)
	else
		map_config = null
	clear_previous_state()
	return ..()

/datum/controller/subsystem/processing/station/proc/purchase_farweb(client/buyer)
	if(!farweb)
		farweb = new
	return farweb.purchase(buyer)

/datum/farweb_scenario/proc/purchase(client/buyer)
	var/block_reason = SSstation.farweb_purchase_block(buyer?.ckey)
	if(block_reason || !buyer?.ckey || active || loading || load_failed || IsAdminAdvancedProcCall())
		to_chat(buyer, span_warning(block_reason || "Этот сценарий сейчас недоступен."))
		return FALSE
	if(!buyer.mob)
		return FALSE
	if(SSmetadollars.get_metadollars(buyer.ckey) < cost)
		to_chat(buyer, span_warning("Недостаточно метадолларов: нужно [cost] М$."))
		return FALSE
	if(!first_z)
		for(var/port_id in list("emergency_home", "supply_home", "arrivals_stationary"))
			if(!SSshuttle.getDock(port_id))
				to_chat(buyer, span_warning("На текущей карте нет штатного причала [port_id]. Путешествие отменено без списания оплаты."))
				return FALSE
		var/list/memory = get_process_memory_mb()
		var/ceiling = SStime_track.process_address_ceiling_mb
		if(!isnum(memory?["vsz"]) || !ceiling || ceiling - memory["vsz"] < loading_reserve_mb)
			to_chat(buyer, span_warning("Для загрузки девяти уровней нужен подтверждённый запас адресного пространства: не менее [loading_reserve_mb] МБ. Сейчас замер недоступен или запас недостаточен. Оплата не списана."))
			return FALSE
	var/buyer_ckey = buyer.ckey
	var/datum/weakref/original_mob = WEAKREF(buyer.mob)
	loading = TRUE
	var/purchased = FALSE
	to_chat(world, span_notice("Готовится путешествие в Golden River. Начало смены отложено до завершения загрузки."))
	try
		if(prepare() && !QDELETED(buyer) && buyer.ckey == buyer_ckey && buyer.mob == original_mob.resolve() && SSstation.trait_purchases_open() && !SSstation.farweb_mode_block())
			activate()
			if(CONFIG_GET(flag/minimaps_enabled))
				SSminimaps.build_minimaps()
			// Загрузка и построение миникарт уступают тик: проверяем покупателя и лобби перед оплатой.
			if(!QDELETED(buyer) && buyer.ckey == buyer_ckey && buyer.mob == original_mob.resolve() && SSstation.trait_purchases_open() && !SSstation.farweb_mode_block())
				purchased = SSmetadollars.try_spend_metadollars(buyer, cost)
	catch(var/exception/error)
		log_game("Farweb: ошибка подготовки сценария: [error]")
		message_admins("Farweb: ошибка подготовки сценария: [error]")
	if(purchased)
		SSstation.metashop_aspect_buyers += buyer_ckey
		log_game("Farweb: [buyer_ckey] приобрёл сценарий за [cost] М$.")
		message_admins("[key_name_admin(buyer)] приобрёл Golden River за [cost] М$.")
		SSstation.announce_metashop_aspect_purchase(buyer_ckey, aspect_title)
		to_chat(world, span_ooc("<b>OOC — Golden River:</b> На этот раунд закреплён Extended; станцию заменяет город Farweb. В меню профессий уже доступны городские названия: Captain — Baron, Security Officer — Tiamat, Station Engineer — Smith, Assistant — Misero. Проверьте выбор роли до готовности. Персонажи, расы и правила BlueMoon сохраняются; путеводитель будет у мест появления."), type = "ooc")
		clear_previous_state()
		previous_docks.Cut()
	else
		try
			restore_activation()
		catch(var/exception/error)
			load_failed = TRUE
			SSticker.SetTimeLeft(-1)
			message_admins("Farweb: ошибка отката состояния станции: [error]. Требуется проверка до начала раунда.")
		try
			if(!restore_docks())
				load_failed = TRUE
				SSticker.SetTimeLeft(-1)
		catch(var/exception/error)
			load_failed = TRUE
			SSticker.SetTimeLeft(-1)
			message_admins("Farweb: не удалось восстановить причалы после отмены: [error]. Требуется проверка Shuttle Manipulator.")
		to_chat(buyer, span_warning("Путешествие отменено: карта не готова, состояние лобби изменилось или оплату не удалось сохранить. Метадоллары не списаны."))
	loading = FALSE
	SSticker.start_immediately = FALSE
	var/time_left = SSticker.GetTimeLeft()
	if(time_left >= 0)
		SSticker.SetTimeLeft(max(time_left, 1 MINUTES))
	for(var/client/player as anything in GLOB.clients)
		if(!QDELETED(player.prefs?.job_menu))
			player.prefs.job_menu.previews.Cut()
			player.prefs.job_menu.pushed_preview = null
		var/mob/dead/new_player/lobby_player = player.mob
		if(istype(lobby_player) && !QDELETED(lobby_player.job_menu))
			lobby_player.job_menu.previews.Cut()
			lobby_player.job_menu.pushed_preview = null
		player.refresh_job_menus()
	SStitle_bm.reload_lobby_html()
	return purchased

/datum/farweb_scenario/proc/prepare()
	if(!first_z)
		if(load_failed)
			return FALSE
		// Повторная загрузка после частичного сбоя удвоила бы расход памяти на девять уровней.
		load_failed = TRUE
		map_config = load_map_config('_maps/scenarios/farweb.json')
		if(map_config.defaulted)
			return FALSE
		var/datum/map_template/farweb/template = new
		if(!fexists(template.map_resource) || template.zdepth != level_count || template.width != map_width || template.height != map_height || map_width > world.maxx || map_height > world.maxy)
			qdel(template)
			return FALSE
		var/datum/space_level/first_level = template.load_new_z(centered = FALSE)
		qdel(template)
		if(!first_level)
			return FALSE
		first_z = first_level.z_value
		for(var/obj/effect/farweb_spawn/marker as anything in GLOB.farweb_markers)
			if(marker.z < first_z || marker.z >= first_z + level_count)
				continue
			if(istype(marker, /obj/effect/farweb_dock))
				var/obj/effect/farweb_dock/dock = marker
				dock_points[dock.port_id] = get_turf(dock)
				continue
			if(!spawn_points[marker.job_title])
				spawn_points[marker.job_title] = list()
			var/list/points = spawn_points[marker.job_title]
			points += get_turf(marker)
		if(!length(spawn_points["Assistant"]) || !length(spawn_points["farweb_town_entrance"]))
			return FALSE
		load_failed = FALSE
	if(!validate_docks())
		return FALSE
	for(var/port_id in dock_points)
		var/obj/docking_port/stationary/port = SSshuttle.getDock(port_id)
		if(!port)
			return FALSE
		previous_docks[port_id] = list("turf" = get_turf(port), "area" = port.area_type)
		if(!relocate_dock(port, dock_points[port_id], /area/farweb/harbour))
			return FALSE
	return length(previous_docks) == 3

/datum/farweb_scenario/proc/on_job_spawn(datum/source, datum/job/job, mob/living/spawned, client/player_client)
	SIGNAL_HANDLER
	// ИИ и некоторые другие роли ещё меняют тело или местоположение после этого сигнала.
	addtimer(CALLBACK(src, PROC_REF(finish_spawn), WEAKREF(spawned), job.title), 0)

/datum/farweb_scenario/proc/finish_spawn(datum/weakref/character_ref, job_title)
	var/mob/living/character = character_ref.resolve()
	if(QDELETED(character) || !active)
		return
	if(!istype(get_area(character), /area/farweb))
		var/list/points = spawn_points[job_title] || spawn_points["Assistant"]
		character.forceMove(pick(points))
	if(!ishuman(character))
		return
	var/mob/living/carbon/human/human = character
	var/obj/item/card/id/card = human.get_idcard(TRUE)
	if(card)
		card.custom_job = role_titles[job_title] || job_title
		card.update_label()
		human.sec_hud_set_ID()
	to_chat(human, span_notice("Вы — [role_titles[job_title] || job_title]. Путеводитель по городу лежит у мест появления. Правила и расовые особенности BlueMoon сохраняются."))

/datum/map_template/farweb
	name = "Golden River"
	mappath = "_maps/map_files/Farweb/golden_river.dmm"
	ztraits = list(ZTRAIT_AWAY = TRUE, ZTRAIT_GRAVITY = STANDARD_GRAVITY)
	var/static/map_resource = '_maps/map_files/Farweb/golden_river.dmm'
