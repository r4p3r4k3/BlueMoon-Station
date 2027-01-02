/datum/unit_test/metashop_station_trait/Run()
	var/old_state = SSticker.current_state
	var/old_mapvote_restart = SSticker.mapvote_restarter_in_progress
	var/list/old_buyers = SSstation.metashop_aspect_buyers
	SSstation.metashop_aspect_buyers = list()
	SSticker.current_state = GAME_STATE_PREGAME
	SSticker.mapvote_restarter_in_progress = FALSE
	var/open_in_pregame = SSstation.trait_purchases_open()
	var/first_purchase = SSstation.metashop_aspect_purchase_block("aspectbuyer")
	SSstation.metashop_aspect_buyers += "aspectbuyer"
	var/repeat_purchase = SSstation.metashop_aspect_purchase_block("aspectbuyer")
	for(var/index in 2 to METASHOP_ASPECT_ROUND_LIMIT)
		SSstation.metashop_aspect_buyers += "aspectbuyer[index]"
	var/extra_purchase = SSstation.metashop_aspect_purchase_block("anotherbuyer")
	SSticker.mapvote_restarter_in_progress = TRUE
	var/open_during_restart = SSstation.trait_purchases_open()
	SSticker.current_state = GAME_STATE_SETTING_UP
	SSticker.mapvote_restarter_in_progress = FALSE
	var/open_during_setup = SSstation.trait_purchases_open()
	SSticker.current_state = old_state
	SSticker.mapvote_restarter_in_progress = old_mapvote_restart
	SSstation.metashop_aspect_buyers = old_buyers

	TEST_ASSERT(open_in_pregame, "Аспекты должны продаваться в предраундовом лобби.")
	TEST_ASSERT(!open_during_restart, "Лобби, ожидающее перезапуска, не должно продавать аспекты.")
	TEST_ASSERT(!open_during_setup, "Продажа аспектов должна закрываться до подготовки раунда.")
	TEST_ASSERT_NULL(first_purchase, "Игрок должен иметь возможность купить первый аспект в лобби.")
	TEST_ASSERT(repeat_purchase, "Один игрок не должен покупать больше одного аспекта.")
	TEST_ASSERT(extra_purchase, "Достигнутый лимит смены должен блокировать новых покупателей.")
	TEST_ASSERT(!SSstation.can_purchase_trait(/datum/station_trait/overflow_job_bureaucracy), "Черты, зависящие от инициализации подсистем, продавать поздно.")
	TEST_ASSERT(!SSstation.can_purchase_trait(/datum/station_trait/deathrattle_department), "Абстрактные черты не должны быть доступны для покупки.")
	TEST_ASSERT(SSstation.can_purchase_trait(/datum/station_trait/strong_supply_lines), "Доступную черту без конфликтов можно купить.")
	var/datum/metadollar_shop/shop = new(null)
	allocated += shop
	var/list/aspects = shop.build_aspect_list()
	TEST_ASSERT(length(aspects), "Каталог должен содержать доступные аспекты.")
	var/regex/cyrillic = regex(@"[А-ЯЁа-яё]")
	var/list/prices = list()
	for(var/list/aspect as anything in aspects)
		TEST_ASSERT(cyrillic.Find(aspect["name"], 1), "У аспекта [aspect["id"]] нет русского названия.")
		TEST_ASSERT(cyrillic.Find(aspect["desc"], 1), "У аспекта [aspect["id"]] нет русского описания.")
		TEST_ASSERT(length(aspect["sprite"]), "У аспекта [aspect["id"]] нет спрайта в метамагазине.")
		var/cost = aspect["cost"]
		if(aspect["id"] == "[/datum/farweb_scenario]")
			var/datum/farweb_scenario/scenario_type = /datum/farweb_scenario
			TEST_ASSERT_EQUAL(cost, initial(scenario_type.cost), "Цена смены карты должна совпадать с ценой транзакции Farweb.")
		else
			TEST_ASSERT(isnum(cost) && cost >= 50 && cost <= 500, "Цена обычного аспекта [aspect["id"]] должна быть от 50 до 500 М$.")
		prices[aspect["id"]] = cost
	TEST_ASSERT_EQUAL(prices["/datum/station_trait/scarves"], 50, "Косметический аспект должен стоить 50 М$.")
	TEST_ASSERT_EQUAL(prices["/datum/station_trait/radiation_contamination"], 500, "Утечка должна стоить 500 М$.")

	var/datum/station_trait/active_trait = allocate(/datum/station_trait/strong_supply_lines)
	SSstation.station_traits += active_trait
	TEST_ASSERT(!SSstation.can_purchase_trait(active_trait.type), "Активная черта не должна продаваться повторно.")
	TEST_ASSERT(!SSstation.can_purchase_trait(/datum/station_trait/distant_supply_lines), "Несовместимая черта не должна продаваться.")
	TEST_ASSERT(SSstation.can_purchase_trait(/datum/station_trait/bountiful_bounties), "Другие совместимые черты должны оставаться доступны.")

	var/datum/station_trait/blackout/active_hazard = allocate(/datum/station_trait/blackout)
	SSstation.station_traits += active_hazard
	TEST_ASSERT(SSstation.metashop_aspect_hazard_block(/datum/station_trait/radiation_contamination), "Активное осложнение должно блокировать покупку другого опасного аспекта.")
	TEST_ASSERT_NULL(SSstation.metashop_aspect_hazard_block(/datum/station_trait/scarves), "Активное осложнение не должно блокировать косметику.")

	var/datum/round_event_control/carp_migration/carp_event = allocate(/datum/round_event_control/carp_migration)
	TEST_ASSERT_EQUAL(carp_event.signal_procs?[SSticker]?[COMSIG_TICKER_ROUND_STARTING], TYPE_PROC_REF(/datum/round_event_control/carp_migration, apply_station_trait), "Миграция карпов должна применять аспект по сигналу старта раунда от тикера.")
	var/base_weight = carp_event.weight
	var/base_max_occurrences = carp_event.max_occurrences
	var/base_earliest_start = carp_event.earliest_start

	carp_event.apply_station_trait()
	TEST_ASSERT_EQUAL(carp_event.weight, base_weight, "Без аспекта вес события не должен меняться.")
	TEST_ASSERT_EQUAL(carp_event.max_occurrences, base_max_occurrences, "Без аспекта лимит появлений не должен меняться.")
	TEST_ASSERT_EQUAL(carp_event.earliest_start, base_earliest_start, "Без аспекта время первого появления не должно меняться.")

	var/datum/station_trait/carp_infestation/carp_trait = allocate(/datum/station_trait/carp_infestation)
	carp_event.apply_station_trait()
	carp_trait.revert()
	TEST_ASSERT_EQUAL(carp_event.weight, base_weight * 3, "Нашествие карпов должно усиливать событие при старте смены.")
	TEST_ASSERT_EQUAL(carp_event.max_occurrences, base_max_occurrences * 2, "Нашествие карпов должно удваивать лимит появлений.")
	TEST_ASSERT_EQUAL(carp_event.earliest_start, base_earliest_start * 0.5, "Нашествие карпов должно позволять событию начаться вдвое раньше.")

// Проверяем переключение и откат на существующем уровне тестовой арены без загрузки девяти этажей.
/datum/unit_test/metashop_farweb_transition/Run()
	var/datum/farweb_scenario/previous_scenario = SSstation.farweb
	var/old_state = SSticker.current_state
	var/old_restart = SSticker.mapvote_restarter_in_progress
	var/old_time_left = SSticker.timeLeft
	var/old_start_immediately = SSticker.start_immediately
	var/datum/map_config/old_config = SSmapping.config
	var/old_map_name = SSmapping.stat_map_name
	var/old_station_name = station_name()
	var/old_station_start = SSmapping.station_start
	var/list/old_station_index = SSmapping.z_to_station_z_index
	var/list/old_latejoin = SSjob.latejoin_trackers
	var/list/old_minimaps = SSminimaps.station_minimaps
	var/datum/minimap_group/old_minimap = SSminimaps.station_minimap
	var/list/old_traits = list()
	var/list/old_bodies = list()
	var/list/old_jobs = list()
	for(var/datum/space_level/level as anything in SSmapping.z_list)
		old_traits[level] = level.traits
		old_bodies[level] = level.orbital_body
	for(var/datum/job/job as anything in SSjob.occupations)
		old_jobs[job] = list(job.random_spawns_possible, GLOB.jobspawn_overrides[job.title])
	var/datum/orbital_object/z_linked/station/body = astype(SSorbits.station_instance, /datum/orbital_object/z_linked/station)
	var/list/old_orbital_levels = body?.linked_z_level
	var/old_orbital_name = body?.name
	var/datum/farweb_scenario/scenario = allocate(/datum/farweb_scenario)
	scenario.map_config = new /datum/map_config
	scenario.first_z = run_loc_floor_bottom_left.z
	scenario.spawn_points["Assistant"] = list(run_loc_floor_bottom_left)
	SSstation.farweb = scenario
	SSticker.current_state = GAME_STATE_PREGAME
	SSticker.mapvote_restarter_in_progress = FALSE
	SSticker.timeLeft = 0
	SSticker.start_immediately = TRUE
	scenario.loading = TRUE
	var/loading_blocks_purchase = SSstation.metashop_aspect_purchase_block("farwebtest")
	SSticker.fire()
	var/loading_holds_start = SSticker.current_state == GAME_STATE_PREGAME && SSticker.timeLeft == 0
	scenario.loading = FALSE
	scenario.activate()
	var/switched = scenario.active && SSmapping.config == scenario.map_config && SSmapping.station_start == scenario.first_z && station_name() == scenario.name
	var/active_blocks_purchase = SSstation.metashop_aspect_purchase_block("farwebtest")
	var/active_blocks_mode_vote = SSvote.roundtype_vote_block_reason()
	var/levels_match = TRUE
	var/orbit_matches = TRUE
	var/station_index = 0
	for(var/datum/space_level/level as anything in SSmapping.z_list)
		var/in_scenario = level.z_value >= scenario.first_z && level.z_value < scenario.first_z + scenario.level_count
		if(in_scenario)
			station_index++
		if(!!is_station_level(level.z_value) != in_scenario || (in_scenario && SSmapping.z_to_station_z_index["[level.z_value]"] != station_index))
			levels_match = FALSE
		if(body && (body.z_in_contents(level.z_value) != in_scenario || (in_scenario && level.orbital_body != body)))
			orbit_matches = FALSE
	var/jobs_match = TRUE
	for(var/datum/job/job as anything in SSjob.occupations)
		if(job.random_spawns_possible || GLOB.jobspawn_overrides[job.title] != scenario.spawn_points["Assistant"])
			jobs_match = FALSE
	var/minimaps_detached = !length(SSminimaps.station_minimaps) && !SSminimaps.station_minimap
	scenario.restore_activation()
	var/restored = !scenario.active && SSmapping.config == old_config && SSmapping.stat_map_name == old_map_name && station_name() == old_station_name
	restored = restored && SSmapping.station_start == old_station_start && SSmapping.z_to_station_z_index == old_station_index
	restored = restored && SSjob.latejoin_trackers == old_latejoin && SSminimaps.station_minimaps == old_minimaps && SSminimaps.station_minimap == old_minimap
	for(var/datum/space_level/level as anything in SSmapping.z_list)
		if(level.traits != old_traits[level] || level.orbital_body != old_bodies[level])
			restored = FALSE
	for(var/datum/job/job as anything in SSjob.occupations)
		var/list/previous = old_jobs[job]
		if(job.random_spawns_possible != previous[1] || GLOB.jobspawn_overrides[job.title] != previous[2])
			restored = FALSE
	if(body && (body.linked_z_level != old_orbital_levels || body.name != old_orbital_name))
		restored = FALSE
	SSstation.farweb = previous_scenario
	SSticker.current_state = old_state
	SSticker.mapvote_restarter_in_progress = old_restart
	SSticker.timeLeft = old_time_left
	SSticker.start_immediately = old_start_immediately

	TEST_ASSERT(loading_blocks_purchase, "Во время загрузки Farweb новые покупки должны блокироваться.")
	TEST_ASSERT(loading_holds_start, "Даже немедленный старт не должен начинаться посреди загрузки Farweb.")
	TEST_ASSERT(switched, "Сценарий должен заменить активную конфигурацию, начало станции и её название.")
	TEST_ASSERT(active_blocks_purchase, "Выбранный Farweb не должен продаваться повторно.")
	TEST_ASSERT(active_blocks_mode_vote, "После выбора Farweb повторное голосование за режим должно быть закрыто.")
	TEST_ASSERT(levels_match, "Станционными должны стать только этажи Farweb с новым последовательным индексом.")
	TEST_ASSERT(orbit_matches, "Орбитальная станция должна указывать на этажи Farweb.")
	TEST_ASSERT(jobs_match, "Все профессии должны получать точки появления в Farweb.")
	TEST_ASSERT(minimaps_detached, "При подготовке карты прежняя миникарта должна сохраняться отдельно для отката.")
	TEST_ASSERT(restored, "Отмена покупки должна вернуть конфигурацию, списки, профессии, орбиту и миникарты.")

/datum/unit_test/metashop_aspect_announcement/Run()
	var/list/previous_capture = GLOB.unit_test_chat_capture
	GLOB.unit_test_chat_capture = list()
	SSstation.announce_metashop_aspect_purchase("aspectbuyer", "Добро пожаловать в тёмное будущее")
	SSstation.announce_metashop_aspect_purchase("<buyer>", "<aspect>")
	var/list/messages = GLOB.unit_test_chat_capture
	GLOB.unit_test_chat_capture = previous_capture
	TEST_ASSERT_EQUAL(length(messages), 2, "Одна покупка должна давать одно общее объявление.")
	var/list/purchase = messages[1]
	TEST_ASSERT_EQUAL(purchase[1], world, "Объявление покупки должно отправляться всем подключениям.")
	TEST_ASSERT(findtext(purchase[2], "class='ooc'") && findtext(purchase[2], "Игрок aspectbuyer приобрёл аспект «Добро пожаловать в тёмное будущее»!"), "OOC-объявление должно содержать русскую формулировку, ckey и выбранный аспект.")
	var/list/encoded = messages[2]
	TEST_ASSERT(!findtext(encoded[2], "<buyer>") && !findtext(encoded[2], "<aspect>"), "Покупатель и название аспекта должны выводиться текстом, без HTML-разметки.")

/datum/unit_test/metashop_farweb_extended/Run()
	var/previous_state = SSticker.current_state
	var/previous_restart = SSticker.mapvote_restarter_in_progress
	var/previous_modevoted = SSticker.modevoted
	var/previous_master_mode = GLOB.master_mode
	var/previous_round_type = GLOB.round_type
	var/previous_vote_mode = SSvote.mode
	var/datum/farweb_scenario/previous_scenario = SSstation.farweb
	var/list/previous_buyers = SSstation.metashop_aspect_buyers
	SSticker.current_state = GAME_STATE_PREGAME
	SSticker.mapvote_restarter_in_progress = FALSE
	SSticker.modevoted = TRUE
	SSvote.mode = null
	SSstation.farweb = null
	SSstation.metashop_aspect_buyers = list()
	// Старый round_type не должен подменять окончательный выбор текущего лобби.
	GLOB.round_type = ROUNDTYPE_EXTENDED
	var/datum/metadollar_shop/shop = allocate(/datum/metadollar_shop, null)
	var/modes_match = TRUE
	var/catalog_matches_server = TRUE
	for(var/mode_name in list(ROUNDTYPE_EXTENDED, ROUNDTYPE_DYNAMIC_MEDIUM, ROUNDTYPE_DYNAMIC_LIGHT, ROUNDTYPE_DYNAMIC_HARD, "secret_extended", "dynamic"))
		GLOB.master_mode = mode_name
		var/purchase_block = SSstation.farweb_purchase_block("farwebtest")
		if(!!purchase_block != (mode_name != ROUNDTYPE_EXTENDED))
			modes_match = FALSE
		var/found_scenario = FALSE
		for(var/list/entry as anything in shop.build_aspect_list())
			if(entry["id"] != "[/datum/farweb_scenario]")
				continue
			found_scenario = TRUE
			if(entry["purchaseBlock"] != purchase_block)
				catalog_matches_server = FALSE
		if(!found_scenario)
			catalog_matches_server = FALSE
	GLOB.master_mode = ROUNDTYPE_EXTENDED
	var/pending_votes_blocked = TRUE
	for(var/vote_mode in list("roundtype", "gamemode", "dynamic", "mode tiers"))
		SSvote.mode = vote_mode
		if(!SSstation.farweb_purchase_block("farwebtest"))
			pending_votes_blocked = FALSE
	SSvote.mode = null
	SSticker.modevoted = FALSE
	var/unselected_mode_blocked = SSstation.farweb_purchase_block("farwebtest")
	SSticker.modevoted = TRUE
	SSticker.current_state = GAME_STATE_PLAYING
	var/midround_blocked = SSstation.farweb_purchase_block("farwebtest")
	SSticker.current_state = previous_state
	SSticker.mapvote_restarter_in_progress = previous_restart
	SSticker.modevoted = previous_modevoted
	GLOB.master_mode = previous_master_mode
	GLOB.round_type = previous_round_type
	SSvote.mode = previous_vote_mode
	SSstation.farweb = previous_scenario
	SSstation.metashop_aspect_buyers = previous_buyers

	TEST_ASSERT(modes_match, "Farweb должен продаваться только при окончательно выбранном Extended, независимо от старого round_type.")
	TEST_ASSERT(catalog_matches_server, "Каталог Farweb и серверная транзакция должны показывать одну причину блокировки.")
	TEST_ASSERT(pending_votes_blocked, "Нельзя покупать смену карты, пока голосование ещё может изменить режим.")
	TEST_ASSERT(unselected_mode_blocked, "Сохранённый с прошлого запуска Extended не должен обходить предстоящий выбор режима.")
	TEST_ASSERT(midround_blocked, "Даже в Extended сценарий нельзя покупать после начала раунда.")
