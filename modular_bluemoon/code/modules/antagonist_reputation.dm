/datum/traitor_reputation_contract
	var/contract_id
	var/title
	var/description
	var/reward_tc = 0
	var/reputation_reward = 0
	var/required_item
	var/completed = FALSE
	var/contract_type = "item_retrieval"
	var/datum/weakref/target_ref
	var/target_name
	var/target_species
	var/target_role
	var/datum/weakref/required_item_ref
	var/required_item_name
	var/required_item_owner_name
	var/datum/weakref/required_owner_ref
	var/datum/weakref/action_tracker_ref
	var/datum/weakref/capsule_ref
	var/theft_completed = FALSE
	var/quality_grade = "Стандарт"
	var/required_zone
	var/required_damage_type
	var/required_damage = 0

/datum/traitor_reputation_contract/proc/Initialize(contract_id_input, title_input, description_input, required_item_input, reward_tc_input, reputation_reward_input)
	contract_id = contract_id_input
	title = title_input
	description = description_input
	required_item = required_item_input
	reward_tc = reward_tc_input
	reputation_reward = reputation_reward_input
	return src

/datum/objective/traitor_reputation
	name = "InteQ assignment"
	var/goal_type

/datum/objective/traitor_reputation/proc/get_progress(datum/traitor_reputation_system/system)
	if(!system)
		return 0
	var/theft_count = LAZYACCESS(system.completed_contracts_by_type, "steal_item")
	var/delivery_count = LAZYACCESS(system.completed_contracts_by_type, "item_retrieval")
	var/injury_count = LAZYACCESS(system.completed_contracts_by_type, "injure_zone")
	var/knockout_count = LAZYACCESS(system.completed_contracts_by_type, "knock_out")
	if(!isnum(theft_count))
		theft_count = 0
	if(!isnum(delivery_count))
		delivery_count = 0
	if(!isnum(injury_count))
		injury_count = 0
	if(!isnum(knockout_count))
		knockout_count = 0
	switch(goal_type)
		if("recruit")
			return system.successful_recruits
		if("contracts")
			return system.completed_goals
		if("theft")
			return theft_count
		if("delivery")
			return delivery_count
		if("force")
			return injury_count + knockout_count
		if("reputation")
			return system.reputation
		if("quality")
			return system.high_quality_contracts
	return 0

/datum/objective/traitor_reputation/check_completion()
	var/datum/antagonist/traitor/traitor_datum = owner?.has_antag_datum(/datum/antagonist/traitor)
	var/datum/traitor_reputation_system/system = traitor_datum?.reputation_system
	if(!system)
		return FALSE
	return target_amount && get_progress(system) >= target_amount

GLOBAL_LIST_INIT(traitor_reputation_event_occurrences, list())
GLOBAL_VAR_INIT(traitor_reputation_event_round, 0)

/datum/traitor_reputation_system
	var/static/author = "motespeck"
	var/datum/weakref/owner_ref
	var/reputation = 0
	var/earned_tc = 0
	var/spent_tc = 0
	var/completed_goals = 0
	var/successful_recruits = 0
	var/high_quality_contracts = 0
	var/list/completed_contracts_by_type = list()
	var/quality_score = 0
	var/quality_contracts = 0
	var/threat_level = "neutral"
	var/passive_reputation_timer
	var/next_reroll = 0
	var/next_comms_perk = 0
	var/next_recruit_perk = 0
	var/next_alert_perk = 0
	var/next_evac_perk = 0
	var/list/active_contracts = list()
	var/list/contract_pool = list()
	var/static/list/reputation_tiers = list(
		list("threshold" = 150, "bonus_tc" = 4, "threat_level" = "caution", "label" = "Повышенная настороженность"),
		list("threshold" = 300, "bonus_tc" = 6, "threat_level" = "warning", "label" = "Подозрение подтверждено"),
		list("threshold" = 600, "bonus_tc" = 10, "threat_level" = "high_alert", "label" = "Активная охота"),
		list("threshold" = 1000, "bonus_tc" = 13, "threat_level" = "critical", "label" = "Критическая угроза"),
	)
	var/static/list/contract_templates = list(
		list("title" = "Антикварный лазерный пистолет", "description" = "Достаньте капитанский антикварный лазерный пистолет и сдайте его через аплинк.", "item" = /obj/item/gun/energy/laser/captain, "tc" = 8, "rep" = 140),
		list("title" = "Ручной телепортатор", "description" = "Достаньте ручной телепортатор и сдайте его через аплинк.", "item" = /obj/item/hand_tele, "tc" = 8, "rep" = 140),
		list("title" = "Многофазный пистолет", "description" = "Достаньте многофазный пистолет главы службы безопасности и сдайте его через аплинк.", "item" = /obj/item/gun/energy/e_gun/hos, "tc" = 8, "rep" = 140),
	)

/datum/traitor_reputation_system/New(datum/antagonist/traitor/owner_input)
	. = ..()
	if(GLOB.traitor_reputation_event_round != SSticker.round_start_time)
		GLOB.traitor_reputation_event_round = SSticker.round_start_time
		GLOB.traitor_reputation_event_occurrences.Cut()
	if(owner_input)
		owner_ref = WEAKREF(owner_input)
		generate_contract_set()
		generate_action_contract_pool()
	schedule_passive_reputation()

/datum/traitor_reputation_system/Destroy()
	if(passive_reputation_timer)
		deltimer(passive_reputation_timer)
		passive_reputation_timer = null
	active_contracts.Cut()
	owner_ref = null
	return ..()

/datum/traitor_reputation_system/proc/schedule_passive_reputation()
	if(passive_reputation_timer)
		deltimer(passive_reputation_timer)
	passive_reputation_timer = addtimer(CALLBACK(src, PROC_REF(passive_reputation_tick)), TRAITOR_REPUTATION_PASSIVE_INTERVAL, TIMER_STOPPABLE)

/datum/traitor_reputation_system/proc/passive_reputation_tick()
	passive_reputation_timer = null
	if(!owner_ref?.resolve())
		return
	add_reputation(TRAITOR_REPUTATION_PASSIVE_GAIN)
	schedule_passive_reputation()

/datum/traitor_reputation_system/proc/get_owner()
	var/datum/antagonist/traitor/owner = owner_ref?.resolve()
	return owner

/datum/traitor_reputation_system/proc/get_current_tier()
	var/list/current_tier
	for(var/list/tier as anything in reputation_tiers)
		if(reputation >= tier["threshold"])
			current_tier = tier
		else
			break
	return current_tier

/datum/traitor_reputation_system/proc/get_next_tier()
	for(var/list/tier as anything in reputation_tiers)
		if(reputation < tier["threshold"])
			return tier
	return null

/datum/traitor_reputation_system/proc/add_reputation(amount)
	if(amount < 0)
		CRASH("Reputation gain must be non-negative.")
	var/old_reputation = reputation
	reputation += amount
	update_threat_level()
	for(var/list/tier as anything in reputation_tiers)
		var/threshold = tier["threshold"]
		if(old_reputation >= threshold || reputation < threshold)
			continue
		var/datum/antagonist/traitor/owner = get_owner()
		if(owner?.uplink)
			owner.uplink.telecrystals += tier["bonus_tc"]
			earned_tc += tier["bonus_tc"]
			owner.uplink.uplink_catalog_seed = rand(1, 999999)
			SStgui.update_uis(owner.uplink)
		minor_announce("Уровень активности вражеского агента повышен до «[tier["label"]]».", "Центральное командование", TRUE)
	return reputation

/datum/traitor_reputation_system/proc/update_threat_level()
	var/list/current_tier = get_current_tier()
	threat_level = current_tier ? current_tier["threat_level"] : "neutral"
	return threat_level

/datum/traitor_reputation_system/proc/has_perk(perk_name)
	switch(perk_name)
		if("agent_chat")
			return reputation >= 150
		if("comms_blackout", "crew_recruit")
			return reputation >= 300
		if("false_alert")
			return reputation >= 600
		if("evac_priority")
			return reputation >= 1000
	return FALSE

/datum/traitor_reputation_system/proc/send_agent_chat(mob/living/user, message)
	if(!has_perk("agent_chat"))
		return FALSE
	if(!istext(message))
		return FALSE
	message = trim(sanitize(copytext_char(message, 1, 201)))
	if(!length(message))
		return FALSE
	var/datum/antagonist/traitor/owner = get_owner()
	var/sender_name = owner?.owner?.name || "Агент"
	for(var/datum/mind/mind as anything in SSticker.mode.traitors)
		var/datum/antagonist/traitor/traitor_datum = mind?.has_antag_datum(/datum/antagonist/traitor)
		if(traitor_datum?.reputation_system)
			to_chat(mind.current, span_notice("[sender_name] по защищённому каналу: [message]"))
	return TRUE

/datum/traitor_reputation_system/proc/activate_comms_blackout(mob/living/user)
	if(!has_perk("comms_blackout"))
		return FALSE
	if(world.time < next_comms_perk)
		return FALSE
	next_comms_perk = world.time + TRAITOR_REPUTATION_COMMS_COOLDOWN
	var/list/disabled = list()
	for(var/obj/machinery/telecomms/machine as anything in GLOB.telecomms_list)
		if(machine.toggled)
			disabled += machine
			machine.toggled = FALSE
			machine.update_power()
	if(!length(disabled))
		return FALSE
	addtimer(CALLBACK(src, PROC_REF(restore_comms), disabled), 90 SECONDS, TIMER_STOPPABLE)
	to_chat(user, span_notice("Защищённый канал отключит телекоммуникации на 90 секунд."))
	minor_announce("Кратковременное нарушение работы телекоммуникационной сети.", "Система связи")
	return TRUE

/datum/traitor_reputation_system/proc/restore_comms(list/disabled)
	for(var/obj/machinery/telecomms/machine as anything in disabled)
		if(!QDELETED(machine))
			machine.toggled = TRUE
			machine.update_power()

/datum/traitor_reputation_system/proc/send_false_head_alert(mob/living/user)
	if(!has_perk("false_alert"))
		return FALSE
	if(world.time < next_alert_perk)
		return FALSE
	next_alert_perk = world.time + TRAITOR_REPUTATION_ALERT_COOLDOWN
	var/list/heads = SSjob.get_living_heads()
	if(!length(heads))
		return FALSE
	for(var/datum/mind/head as anything in heads)
		if(head.current)
			to_chat(head.current, span_warning("В документах отдела обнаружено несоответствие штатному составу. Проверьте кадровые записи."))
	to_chat(user, span_notice("Канал InteQ отправил руководителям ложное кадровое уведомление."))
	return TRUE

/datum/traitor_reputation_system/proc/recruit_crew(mob/living/user, target_ref)
	if(!has_perk("crew_recruit"))
		return FALSE
	if(world.time < next_recruit_perk)
		return FALSE
	if(!istext(target_ref))
		return FALSE
	var/mob/living/carbon/human/target = locate(target_ref)
	if(!ishuman(target) || QDELETED(target) || target.stat == DEAD || !target.mind || target.mind.antag_datums.len)
		return FALSE
	INVOKE_ASYNC(src, PROC_REF(offer_recruitment), user, target)
	next_recruit_perk = world.time + TRAITOR_REPUTATION_RECRUIT_COOLDOWN
	return TRUE

/datum/traitor_reputation_system/proc/offer_recruitment(mob/living/user, mob/living/carbon/human/target)
	if(!target?.mind)
		return
	to_chat(target, span_warning("Вам поступило предложение скрытого сотрудничества с InteQ."))
	if(tgui_alert(target, "Присоединиться к агентам InteQ?", "Канал InteQ", list("Принять", "Отказаться")) != "Принять")
		return
	var/datum/antagonist/traitor/owner = get_owner()
	var/datum/mind/target_mind = target.mind
	if(QDELETED(target) || target.stat == DEAD || target.mind != target_mind || target_mind.antag_datums.len || user?.mind != owner?.owner || user.stat == DEAD)
		return
	target_mind.add_antag_datum(/datum/antagonist/traitor)
	successful_recruits++
	to_chat(user, span_notice("Контакт [target.real_name] принял предложение InteQ."))
	if(owner?.uplink)
		SStgui.update_uis(owner.uplink)

/datum/traitor_reputation_system/proc/activate_evac_priority(mob/living/user)
	if(!has_perk("evac_priority"))
		return FALSE
	if(world.time < next_evac_perk)
		return FALSE
	var/obj/docking_port/mobile/emergency/shuttle = SSshuttle.emergency
	if(!shuttle || shuttle.mode != SHUTTLE_CALL)
		to_chat(user, span_warning("Экстренное ускорение доступно только после вызова эвакуационного шаттла."))
		return FALSE
	next_evac_perk = world.time + TRAITOR_REPUTATION_EVAC_COOLDOWN
	shuttle.setTimer(min(shuttle.timeLeft(), 2 MINUTES))
	minor_announce("В эвакуационной программе обнаружено вмешательство. Отправление ускорено.", "Система эвакуации")
	to_chat(user, span_notice("InteQ ускорил отправление эвакуационного шаттла."))
	return TRUE

/datum/traitor_reputation_system/proc/minimum_reputation_for_item(datum/uplink_item/item)
	if(!item || !(item.purchasable_from & UPLINK_TRAITORS))
		return 0
	var/item_cost = initial(item.cost)
	if(item_cost >= 30)
		return 1000
	if(item_cost >= 20)
		return 600
	if(item_cost >= 10)
		return 300
	if(item_cost >= 5)
		return 150
	return 0

/datum/traitor_reputation_system/proc/generate_contract_set()
	for(var/datum/traitor_reputation_contract/old_contract as anything in active_contracts.Copy())
		if(old_contract.contract_type == "item_retrieval")
			active_contracts -= old_contract
			qdel(old_contract)
	for(var/list/template as anything in contract_templates)
		generate_contract(template)

/datum/traitor_reputation_system/proc/generate_action_contract_pool()
	for(var/datum/traitor_reputation_contract/old_contract as anything in contract_pool)
		qdel(old_contract)
	contract_pool.Cut()
	var/datum/antagonist/traitor/owning_antag = get_owner()
	var/list/targets = list()
	for(var/mob/living/carbon/human/target as anything in GLOB.human_list)
		if(QDELETED(target) || target.stat == DEAD || !target.mind || !target.client)
			continue
		if(target.mind == owning_antag?.owner)
			continue
		if(target.mind.antag_datums.len)
			continue
		targets += target
	if(!length(targets))
		return
	var/list/generated_contracts = list()
	var/list/body_zones = list(
		list("zone" = BODY_ZONE_HEAD, "name" = "головы"),
		list("zone" = BODY_ZONE_CHEST, "name" = "груди"),
		list("zone" = BODY_ZONE_PRECISE_GROIN, "name" = "паха"),
		list("zone" = BODY_ZONE_L_ARM, "name" = "левой руки"),
		list("zone" = BODY_ZONE_R_ARM, "name" = "правой руки"),
		list("zone" = BODY_ZONE_L_LEG, "name" = "левой ноги"),
		list("zone" = BODY_ZONE_R_LEG, "name" = "правой ноги"),
	)
	var/list/damage_profiles = list(
		list("type" = BRUTE, "label" = "Удар", "name" = "ударного урона"),
		list("type" = BURN, "label" = "Ожог", "name" = "ожогового урона"),
		list("type" = STAMINA, "label" = "Выносливость", "name" = "урона выносливости"),
	)
	var/list/damage_thresholds = list(5, 10, 15)
	var/contract_index = 0
	for(var/mob/living/carbon/human/target as anything in shuffle(targets))
		var/datum/job/target_job = SSjob.GetJob(target.mind.assigned_role)
		var/target_role = target_job?.title || target.mind.assigned_role || "экипаж"
		var/target_species = target.dna?.custom_species || target.dna?.species?.name || "не установлена"
		for(var/obj/item/item as anything in target.GetAllContents())
			if(QDELETED(item))
				continue
			contract_index++
			var/datum/traitor_reputation_contract/theft_contract = new
			theft_contract.contract_id = REF(src) + "-pool-[world.time]-[contract_index]-[rand(1, 999999)]"
			theft_contract.contract_type = "steal_item"
			theft_contract.target_ref = WEAKREF(target)
			theft_contract.target_name = target.real_name
			theft_contract.target_species = target_species
			theft_contract.target_role = target_role
			theft_contract.required_item_ref = WEAKREF(item)
			theft_contract.required_item_name = item.name
			theft_contract.required_item_owner_name = target.real_name
			theft_contract.required_owner_ref = WEAKREF(target)
			theft_contract.title = "Изъятие: [item.name]"
			theft_contract.description = "Незаметно заберите [item.name] у [target.real_name] и отправьте предмет капсулой InteQ."
			theft_contract.reward_tc = 3
			theft_contract.reputation_reward = 55
			generated_contracts += theft_contract

		for(var/list/body_zone as anything in body_zones)
			for(var/list/damage_profile as anything in damage_profiles)
				for(var/damage_threshold in damage_thresholds)
					contract_index++
					var/datum/traitor_reputation_contract/damage_contract = new
					damage_contract.contract_id = REF(src) + "-pool-[world.time]-[contract_index]-[rand(1, 999999)]"
					damage_contract.contract_type = "injure_zone"
					damage_contract.target_ref = WEAKREF(target)
					damage_contract.target_name = target.real_name
					damage_contract.target_species = target_species
					damage_contract.target_role = target_role
					damage_contract.required_zone = body_zone["zone"]
					damage_contract.required_damage_type = damage_profile["type"]
					damage_contract.required_damage = damage_threshold
					damage_contract.title = "[damage_profile["label"]]: [body_zone["name"]] — [damage_threshold]"
					damage_contract.description = "Нанесите [damage_threshold] единиц [damage_profile["name"]] в область [body_zone["name"]] персонажа [target.real_name]. Урон суммируется только от агента."
					damage_contract.reward_tc = 3 + round(damage_threshold / 10)
					damage_contract.reputation_reward = 45 + (damage_threshold * 3)
					generated_contracts += damage_contract

		contract_index++
		var/datum/traitor_reputation_contract/knockout_contract = new
		knockout_contract.contract_id = REF(src) + "-pool-[world.time]-[contract_index]-[rand(1, 999999)]"
		knockout_contract.contract_type = "knock_out"
		knockout_contract.target_ref = WEAKREF(target)
		knockout_contract.target_name = target.real_name
		knockout_contract.target_species = target_species
		knockout_contract.target_role = target_role
		knockout_contract.title = "Вывести из строя: [target.real_name]"
		knockout_contract.description = "Оглушите [target.real_name] в прямом столкновении, не убивая цель."
		knockout_contract.reward_tc = 5
		knockout_contract.reputation_reward = 85
		generated_contracts += knockout_contract

	shuffle_inplace(generated_contracts)
	var/selected_contracts = 0
	var/selected_contract_limit = 60
	for(var/datum/traitor_reputation_contract/contract as anything in generated_contracts)
		if(selected_contracts < selected_contract_limit)
			contract_pool += contract
			selected_contracts++
		else
			qdel(contract)

/datum/traitor_reputation_system/proc/count_active_action_contracts()
	var/active_action_contracts = 0
	for(var/datum/traitor_reputation_contract/active_contract as anything in active_contracts)
		if(active_contract.contract_type != "item_retrieval")
			active_action_contracts++
	return active_action_contracts

/datum/traitor_reputation_system/proc/activate_contract(contract_id)
	if(count_active_action_contracts() >= 3)
		return FALSE
	var/datum/traitor_reputation_contract/contract
	for(var/datum/traitor_reputation_contract/candidate as anything in contract_pool)
		if(candidate.contract_id == contract_id)
			contract = candidate
			break
	if(!contract)
		return FALSE
	var/mob/living/carbon/human/target = contract.target_ref?.resolve()
	if(!target || target.stat == DEAD)
		return FALSE
	if(contract.contract_type == "steal_item")
		var/obj/item/required_item = contract.required_item_ref?.resolve()
		var/mob/living/carbon/human/required_owner = contract.required_owner_ref?.resolve()
		if(!required_item || !required_owner || !(required_item in required_owner.GetAllContents()))
			return FALSE
	contract_pool -= contract
	active_contracts += contract
	var/datum/traitor_reputation_action_tracker/tracker = new(contract, src)
	contract.action_tracker_ref = WEAKREF(tracker)
	if(uplink_owner())
		SStgui.update_uis(uplink_owner())
	return TRUE

/datum/traitor_reputation_system/proc/send_contract_capsule(mob/living/user, contract_id)
	var/datum/antagonist/traitor/owner = get_owner()
	var/datum/mind/owner_mind = owner?.owner
	if(!user || user.stat == DEAD || user.mind != owner_mind)
		return FALSE
	var/datum/traitor_reputation_contract/contract
	for(var/datum/traitor_reputation_contract/active_contract as anything in active_contracts)
		if(active_contract.contract_id == contract_id)
			contract = active_contract
			break
	if(!contract)
		to_chat(user, span_warning("Это задание больше не активно."))
		return FALSE
	if(contract.contract_type != "steal_item")
		return FALSE
	if(!contract.theft_completed)
		to_chat(user, span_warning("Сначала изымите указанный предмет у цели."))
		return FALSE
	if(contract.capsule_ref?.resolve())
		to_chat(user, span_warning("Капсула для этого задания уже отправлена."))
		return FALSE
	var/obj/item/required_item = contract.required_item_ref?.resolve()
	if(!required_item || !(required_item in user.GetAllContents()))
		to_chat(user, span_warning("Для отправки капсулы у вас должен быть украденный предмет."))
		return FALSE
	var/turf/launch_turf = get_turf(user)
	if(!launch_turf || !is_station_level(launch_turf.z))
		to_chat(user, span_warning("Капсулу можно отправить только со станции."))
		return FALSE
	var/obj/structure/closet/supplypod/centcompod/inteq_contract/pod = new(null, FALSE, src, contract, required_item)
	contract.capsule_ref = WEAKREF(pod)
	new /obj/effect/pod_landingzone(launch_turf, pod)
	to_chat(user, span_notice("Капсула прибудет через несколько секунд. Положите на её клетку только [contract.required_item_name]; пустая капсула или посторонний груз не засчитываются."))
	return TRUE

/datum/traitor_reputation_system/proc/uplink_owner()
	var/datum/antagonist/traitor/owner = get_owner()
	return owner?.uplink

/datum/traitor_reputation_system/proc/generate_contract(list/template)
	var/datum/traitor_reputation_contract/contract = new
	contract.Initialize(
		REF(src) + "-[world.time]-[rand(1, 999999)]",
		template["title"],
		template["description"],
		template["item"],
		template["tc"],
		template["rep"],
	)
	active_contracts += contract
	return contract

/datum/traitor_reputation_system/proc/reroll_contract()
	if(world.time < next_reroll)
		return FALSE
	next_reroll = world.time + TRAITOR_REPUTATION_CONTRACT_REROLL_COOLDOWN
	generate_contract_set()
	generate_action_contract_pool()
	return TRUE

/datum/traitor_reputation_system/proc/can_spawn_repeated_event(event_type)
	if(!(event_type in GLOB.traitor_reputation_event_occurrences))
		GLOB.traitor_reputation_event_occurrences[event_type] = 0
	return GLOB.traitor_reputation_event_occurrences[event_type] < TRAITOR_REPUTATION_EVENT_MAX_OCCURRENCES

/datum/traitor_reputation_system/proc/register_repeated_event(event_type)
	if(!(event_type in GLOB.traitor_reputation_event_occurrences))
		GLOB.traitor_reputation_event_occurrences[event_type] = 0
	GLOB.traitor_reputation_event_occurrences[event_type]++

/datum/traitor_reputation_system/proc/record_contract_completion(contract_type, quality_grade)
	if(!(contract_type in completed_contracts_by_type))
		completed_contracts_by_type[contract_type] = 0
	completed_contracts_by_type[contract_type]++
	if(quality_grade == "Безупречно" || quality_grade == "Надёжно")
		high_quality_contracts++

/datum/traitor_class/human/proc/forge_reputation_objectives(datum/antagonist/traitor/traitor_datum)
	var/exchange_objective_count = 0
	if(!SSticker.mode.exchange_blue && SSticker.mode.traitors.len >= 8)
		if(!SSticker.mode.exchange_red)
			SSticker.mode.exchange_red = traitor_datum.owner
		else
			SSticker.mode.exchange_blue = traitor_datum.owner
			traitor_datum.assign_exchange_role(SSticker.mode.exchange_red)
			traitor_datum.assign_exchange_role(SSticker.mode.exchange_blue)
		exchange_objective_count++
	var/datum/objective/traitor_reputation/recruit_objective = new
	recruit_objective.owner = traitor_datum.owner
	recruit_objective.goal_type = "recruit"
	recruit_objective.target_amount = 1
	recruit_objective.explanation_text = "Завербуйте одного члена экипажа в InteQ."
	traitor_datum.add_objective(recruit_objective)
	var/datum/objective/traitor_reputation/contracts_objective = new
	contracts_objective.owner = traitor_datum.owner
	contracts_objective.goal_type = "contracts"
	contracts_objective.target_amount = rand(10, 20)
	contracts_objective.explanation_text = "Выполните [contracts_objective.target_amount] контрактов InteQ."
	traitor_datum.add_objective(contracts_objective)
	var/list/random_goal_types = list("theft", "delivery", "force", "reputation", "quality")
	var/random_goal_count = 2 - exchange_objective_count
	for(var/goal_index in 1 to random_goal_count)
		var/goal_type = pick_n_take(random_goal_types)
		var/datum/objective/traitor_reputation/random_objective = new
		random_objective.owner = traitor_datum.owner
		random_objective.goal_type = goal_type
		switch(goal_type)
			if("theft")
				random_objective.target_amount = 2
				random_objective.explanation_text = "Выполните два контракта на кражу и доставку предметов капсулой."
			if("delivery")
				random_objective.target_amount = 1
				random_objective.explanation_text = "Сдайте один заказ на ценный предмет через аплинк."
			if("force")
				random_objective.target_amount = 3
				random_objective.explanation_text = "Выполните три силовых поручения."
			if("reputation")
				random_objective.target_amount = 300
				random_objective.explanation_text = "Доведите репутацию InteQ до [random_objective.target_amount]."
			if("quality")
				random_objective.target_amount = 3
				random_objective.explanation_text = "Выполните три контракта с оценкой «Надёжно» или выше."
		traitor_datum.add_objective(random_objective)

/datum/traitor_reputation_system/proc/pvp_events_enabled()
	if(GLOB.round_type == ROUNDTYPE_DYNAMIC_MEDIUM)
		return TRUE
	if(GLOB.round_type == ROUNDTYPE_DYNAMIC_HARD)
		return TRUE
	if(GLOB.round_type == ROUNDTYPE_DYNAMIC_TEAMBASED)
		return TRUE
	return FALSE

/datum/traitor_reputation_system/proc/spawn_pvp_contract()
	var/datum/antagonist/traitor/owner = get_owner()
	var/datum/mind/owner_mind = owner?.owner
	var/mob/living/owner_mob = owner_mind?.current
	if(!owner_mob)
		return FALSE
	if(!pvp_events_enabled())
		to_chat(owner_mob, span_warning("Заказ на устранение недоступен в текущем режиме."))
		return FALSE
	if(!can_spawn_repeated_event("pvp_contract"))
		to_chat(owner_mob, span_warning("Лимит заказов на устранение на эту смену исчерпан."))
		return FALSE
	for(var/datum/traitor_reputation_contract/active_contract as anything in active_contracts)
		if(active_contract.contract_type == "pvp_contract")
			to_chat(owner_mob, span_warning("Заказ на устранение уже получен."))
			return FALSE
	if(count_active_action_contracts() >= 3)
		to_chat(owner_mob, span_warning("Сначала завершите одно из трёх активных заданий."))
		return FALSE
	var/list/targets = list()
	for(var/mob/living/carbon/human/target as anything in GLOB.human_list)
		if(QDELETED(target) || target.stat == DEAD || !target.mind || !target.client)
			continue
		if(target.mind == owner.owner)
			continue
		if(target.mind.antag_datums.len)
			continue
		targets += target
	if(!length(targets))
		to_chat(owner_mob, span_warning("Для заказа на устранение сейчас нет подходящей цели."))
		return FALSE
	var/mob/living/carbon/human/target = pick(targets)
	var/target_species_name = target.dna?.custom_species || target.dna?.species?.name || "не установлена"
	var/datum/job/target_job = SSjob.GetJob(target.mind.assigned_role)
	var/target_role_name = target_job?.title || target.mind.assigned_role || "экипаж"
	var/list/target_slots = list(
		ITEM_SLOT_OCLOTHING,
		ITEM_SLOT_ICLOTHING,
		ITEM_SLOT_GLOVES,
		ITEM_SLOT_EYES,
		ITEM_SLOT_MASK,
		ITEM_SLOT_HEAD,
		ITEM_SLOT_FEET,
		ITEM_SLOT_BELT,
		ITEM_SLOT_BACK,
		ITEM_SLOT_NECK,
		ITEM_SLOT_UNDERWEAR,
		ITEM_SLOT_SOCKS,
		ITEM_SLOT_SHIRT,
		ITEM_SLOT_TOP,
	)
	var/list/target_items = list()
	for(var/slot in target_slots)
		var/obj/item/equipment = target.get_item_by_slot(slot)
		if(equipment)
			target_items += equipment
	if(!length(target_items))
		target_items += target.GetAllContents()
	if(!length(target_items))
		to_chat(owner_mob, span_warning("На цели нет подходящей вещи для заказа на устранение."))
		return FALSE
	var/obj/item/required_item = pick(target_items)
	var/datum/traitor_reputation_contract/contract = new
	contract.contract_id = REF(src) + "-pvp-[world.time]-[rand(1, 999999)]"
	contract.contract_type = "pvp_contract"
	contract.title = "Целевая ликвидация"
	contract.description = "Украдите указанную вещь с цели и ликвидируйте цель."
	contract.target_ref = WEAKREF(target)
	contract.target_name = target.real_name
	contract.target_species = target_species_name
	contract.target_role = target_role_name
	contract.reward_tc = 6
	contract.reputation_reward = 120
	contract.required_item_ref = WEAKREF(required_item)
	contract.required_item_name = required_item.name
	contract.required_item_owner_name = target.real_name
	active_contracts += contract
	register_repeated_event("pvp_contract")
	new /datum/traitor_reputation_kill_tracker(target, src, contract)
	to_chat(owner_mob, span_notice("Получен заказ на устранение: [contract.target_name], [contract.target_role]."))
	owner_mob.playsound_local(owner_mob, 'sound/machines/uplinkpurchase.ogg', 50, FALSE)
	SStgui.update_uis(owner.uplink)
	return TRUE

/datum/traitor_reputation_system/proc/submit_item_contract(mob/living/user, contract_id)
	if(!user || user.stat == DEAD)
		return FALSE
	var/datum/traitor_reputation_contract/contract
	for(var/datum/traitor_reputation_contract/active_contract as anything in active_contracts)
		if(active_contract.contract_id == contract_id)
			contract = active_contract
			break
	if(!contract)
		return FALSE
	var/obj/item/turned_in
	for(var/obj/item/item as anything in user.GetAllContents())
		if(istype(item, contract.required_item))
			turned_in = item
			break
	if(!turned_in)
		to_chat(user, span_warning("Для этого контракта у вас нет требуемого предмета."))
		return FALSE
	contract.completed = TRUE
	var/quality_grade = get_contract_quality(turned_in)
	var/quality_multiplier = 1
	var/quality_bonus_tc = 0
	switch(quality_grade)
		if("Безупречно")
			quality_multiplier = 1.25
			quality_bonus_tc = 1
		if("Надёжно")
			quality_multiplier = 1
		else
			quality_multiplier = 0.75
	contract.quality_grade = quality_grade
	var/reputation_reward = round(contract.reputation_reward * quality_multiplier)
	var/tc_reward = contract.reward_tc + quality_bonus_tc
	qdel(turned_in)
	add_reputation(reputation_reward)
	completed_goals += 1
	record_contract_completion(contract.contract_type, quality_grade)
	quality_contracts += 1
	quality_score = round(((quality_score * (quality_contracts - 1)) + (quality_grade == "Безупречно" ? 100 : quality_grade == "Надёжно" ? 75 : 50)) / quality_contracts)
	var/obj/item/traitor_reputation_evidence/evidence = new(get_turf(user))
	evidence.configure(src, contract, user)
	var/datum/antagonist/traitor/owner = get_owner()
	if(owner?.uplink)
		owner.uplink.telecrystals += tc_reward
		earned_tc += tc_reward
		SStgui.update_uis(owner.uplink)
	active_contracts -= contract
	generate_contract(contract_templates[rand(1, length(contract_templates))])
	to_chat(user, span_notice("Контракт «[contract.title]» выполнен с оценкой «[quality_grade]». Начислено [reputation_reward] репутации и [tc_reward] CR."))
	qdel(contract)
	return TRUE

/datum/traitor_reputation_system/proc/get_contract_quality(obj/item/item)
	if(!item)
		return "Обычно"
	if(istype(item, /obj/item/stack))
		var/obj/item/stack/stack = item
		if(stack.amount >= 20)
			return "Безупречно"
		if(stack.amount >= 10)
			return "Надёжно"
		return "Обычно"
	if(item.max_integrity > 0 && item.obj_integrity >= item.max_integrity)
		return "Безупречно"
	if(item.max_integrity > 0 && item.obj_integrity >= item.max_integrity * 0.75)
		return "Надёжно"
	return "Обычно"

/datum/traitor_reputation_system/proc/record_purchase(amount)
	if(amount > 0)
		spent_tc += amount

/datum/traitor_reputation_system/proc/build_tgui_payload(available_tc = 0)
	var/list/contracts = list()
	var/list/contract_pool = list()
	for(var/datum/traitor_reputation_contract/contract as anything in active_contracts)
		contracts += list(list(
			"contract_id" = contract.contract_id,
			"title" = contract.title,
			"description" = contract.description,
			"reward_tc" = contract.reward_tc,
			"reputation_reward" = contract.reputation_reward,
			"contract_type" = contract.contract_type,
			"target_name" = contract.target_name,
			"target_species" = contract.target_species,
			"target_role" = contract.target_role,
			"required_item_name" = contract.required_item_name,
			"required_item_owner_name" = contract.required_item_owner_name,
			"theft_completed" = contract.theft_completed,
			"quality_grade" = contract.quality_grade,
		))
	for(var/datum/traitor_reputation_contract/contract as anything in src.contract_pool)
		contract_pool += list(list(
			"contract_id" = contract.contract_id,
			"title" = contract.title,
			"description" = contract.description,
			"contract_type" = contract.contract_type,
			"target_name" = contract.target_name,
			"target_role" = contract.target_role,
			"required_item_name" = contract.required_item_name,
			"reward_tc" = contract.reward_tc,
			"reputation_reward" = contract.reputation_reward,
		))
	var/list/current_tier = get_current_tier()
	var/list/next_tier = get_next_tier()
	var/list/recruit_candidates = list()
	var/list/goals = list()
	var/datum/antagonist/traitor/owner = get_owner()
	if(owner)
		for(var/datum/objective/goal as anything in owner.objectives)
			var/list/goal_entry = list(
				"description" = goal.explanation_text,
				"completed" = goal.check_completion(),
			)
			if(istype(goal, /datum/objective/traitor_reputation))
				var/datum/objective/traitor_reputation/reputation_goal = goal
				goal_entry["progress"] = reputation_goal.get_progress(src)
				goal_entry["target"] = reputation_goal.target_amount
			goals += list(goal_entry)
	if(reputation >= 300)
		for(var/mob/living/carbon/human/candidate as anything in GLOB.human_list)
			if(QDELETED(candidate) || candidate.stat == DEAD || !candidate.mind || !candidate.client)
				continue
			if(candidate.mind.antag_datums.len)
				continue
			var/datum/job/candidate_job = SSjob.GetJob(candidate.mind.assigned_role)
			recruit_candidates += list(list(
				"ref" = REF(candidate),
				"name" = candidate.real_name,
				"role" = candidate_job?.title || candidate.mind.assigned_role || "экипаж",
			))
	var/threat_label = "Нет подтверждённых признаков"
	if(current_tier)
		threat_label = current_tier["label"]
	var/owner_name = "Агент"
	if(owner)
		var/datum/mind/owner_mind = owner.owner
		if(owner_mind)
			owner_name = owner_mind.name
	return list(
		"name" = owner_name,
		"author" = author,
		"reputation" = reputation,
		"available_tc" = available_tc,
		"earned_tc" = earned_tc,
		"spent_tc" = spent_tc,
		"completed_goals" = completed_goals,
		"quality_score" = quality_score,
		"quality_contracts" = quality_contracts,
		"goals" = goals,
		"threat_level" = threat_level,
		"threat_label" = threat_label,
		"next_threshold" = next_tier ? next_tier["threshold"] : 0,
		"contracts" = contracts,
		"contract_pool" = contract_pool,
		"reroll_ready" = world.time >= next_reroll,
		"pvp_enabled" = pvp_events_enabled(),
		"perks" = list(
			"agent_chat" = has_perk("agent_chat"),
			"comms_blackout" = has_perk("comms_blackout"),
			"crew_recruit" = has_perk("crew_recruit"),
			"false_alert" = has_perk("false_alert"),
			"evac_priority" = has_perk("evac_priority"),
		),
		"perk_cooldowns" = list(
			"comms" = max(next_comms_perk - world.time, 0),
			"recruit" = max(next_recruit_perk - world.time, 0),
			"alert" = max(next_alert_perk - world.time, 0),
			"evac" = max(next_evac_perk - world.time, 0),
		),
		"recruit_candidates" = recruit_candidates,
	)

/datum/traitor_reputation_action_tracker
	var/datum/weakref/target_ref
	var/datum/weakref/system_ref
	var/datum/weakref/contract_ref
	var/datum/weakref/required_item_ref
	var/last_attacker_ckey
	var/damage_progress = 0

/datum/traitor_reputation_action_tracker/New(datum/traitor_reputation_contract/contract, datum/traitor_reputation_system/system)
	. = ..()
	contract_ref = WEAKREF(contract)
	system_ref = WEAKREF(system)
	var/mob/living/carbon/human/target = contract.target_ref?.resolve()
	target_ref = WEAKREF(target)
	if(target)
		RegisterSignal(target, COMSIG_LIVING_DAMAGE_APPLIED, PROC_REF(on_target_damage_applied))
		RegisterSignal(target, COMSIG_LIVING_ATTACKER_SET, PROC_REF(on_target_attacker_set))
		RegisterSignal(target, COMSIG_LIVING_STATUS_UNCONSCIOUS, PROC_REF(on_target_unconscious))
		RegisterSignal(target, COMSIG_LIVING_DEATH, PROC_REF(on_target_death))
		RegisterSignal(target, COMSIG_PARENT_QDELETING, PROC_REF(on_target_deleted))
		RegisterSignal(target, COMSIG_LIVING_STAMINA_CRITICAL, PROC_REF(on_target_stamina_critical))
	var/obj/item/required_item = contract.required_item_ref?.resolve()
	if(required_item)
		required_item_ref = WEAKREF(required_item)
		RegisterSignal(required_item, COMSIG_ITEM_PICKUP, PROC_REF(on_required_item_pickup))

/datum/traitor_reputation_action_tracker/Destroy()
	var/mob/living/carbon/human/target = target_ref?.resolve()
	if(target)
		UnregisterSignal(target, COMSIG_LIVING_DAMAGE_APPLIED)
		UnregisterSignal(target, COMSIG_LIVING_ATTACKER_SET)
		UnregisterSignal(target, COMSIG_LIVING_STATUS_UNCONSCIOUS)
		UnregisterSignal(target, list(COMSIG_LIVING_DEATH, COMSIG_PARENT_QDELETING))
		UnregisterSignal(target, COMSIG_LIVING_STAMINA_CRITICAL)
	var/obj/item/required_item = required_item_ref?.resolve()
	if(required_item)
		UnregisterSignal(required_item, COMSIG_ITEM_PICKUP)
	target_ref = null
	system_ref = null
	contract_ref = null
	required_item_ref = null
	last_attacker_ckey = null
	return ..()

/datum/traitor_reputation_action_tracker/proc/on_target_attacker_set(datum/source, mob/living/attacker)
	SIGNAL_HANDLER
	last_attacker_ckey = attacker?.ckey

/datum/traitor_reputation_action_tracker/proc/on_target_damage_applied(datum/source, damage, damagetype, requested_zone, actual_zone)
	SIGNAL_HANDLER
	var/datum/traitor_reputation_system/system = system_ref?.resolve()
	var/datum/traitor_reputation_contract/contract = contract_ref?.resolve()
	var/datum/antagonist/traitor/owner = system?.get_owner()
	if(!contract || !owner?.owner?.key || last_attacker_ckey != owner.owner.key)
		return
	if(contract.contract_type == "injure_zone")
		var/damage_zone = requested_zone ? requested_zone : actual_zone
		if(damage_zone != contract.required_zone || damagetype != contract.required_damage_type || damage <= 0)
			return
		damage_progress += damage
		if(damage_progress >= contract.required_damage)
			complete_action()

/datum/traitor_reputation_action_tracker/proc/on_target_stamina_critical(mob/living/carbon/human/source, attacker_ckey, attacker_time)
	SIGNAL_HANDLER
	var/datum/traitor_reputation_system/system = system_ref?.resolve()
	var/datum/traitor_reputation_contract/contract = contract_ref?.resolve()
	var/datum/antagonist/traitor/owner = system?.get_owner()
	if(contract?.contract_type == "knock_out" && owner?.owner?.key && (source.combat_flags & COMBAT_FLAG_HARD_STAMCRIT) && attacker_time == world.time && attacker_ckey == owner.owner.key && last_attacker_ckey == owner.owner.key)
		complete_action()

/datum/traitor_reputation_action_tracker/proc/on_target_unconscious(mob/living/carbon/human/source, amount, updating, ignore_canstun)
	SIGNAL_HANDLER
	var/datum/traitor_reputation_system/system = system_ref?.resolve()
	var/datum/traitor_reputation_contract/contract = contract_ref?.resolve()
	var/datum/antagonist/traitor/owner = system?.get_owner()
	var/datum/mind/owner_mind = owner?.owner
	if(contract?.contract_type == "knock_out" && (source.combat_flags & COMBAT_FLAG_HARD_STAMCRIT) && source.lastattacker_time == world.time && source.lastattackerckey == owner_mind?.key && last_attacker_ckey == owner_mind?.key)
		complete_action()

/datum/traitor_reputation_action_tracker/proc/on_target_death(mob/living/target, gibbed)
	SIGNAL_HANDLER
	expire_contract()

/datum/traitor_reputation_action_tracker/proc/on_target_deleted(datum/source)
	SIGNAL_HANDLER
	expire_contract()

/datum/traitor_reputation_action_tracker/proc/expire_contract()
	var/datum/traitor_reputation_system/system = system_ref?.resolve()
	var/datum/traitor_reputation_contract/contract = contract_ref?.resolve()
	if(system && contract)
		system.active_contracts -= contract
		qdel(contract)
		var/datum/antagonist/traitor/owner = system.get_owner()
		if(owner?.uplink)
			SStgui.update_uis(owner.uplink)
	qdel(src)

/datum/traitor_reputation_action_tracker/proc/on_required_item_pickup(datum/source, mob/living/picker)
	SIGNAL_HANDLER
	var/datum/traitor_reputation_system/system = system_ref?.resolve()
	var/datum/traitor_reputation_contract/contract = contract_ref?.resolve()
	var/datum/antagonist/traitor/owner = system?.get_owner()
	var/datum/mind/owner_mind = owner?.owner
	if(!system || !contract || !owner_mind?.key || picker?.ckey != owner_mind.key)
		return
	var/mob/living/carbon/human/required_owner = contract.required_owner_ref?.resolve()
	var/obj/item/required_item = required_item_ref?.resolve()
	if(!required_owner || required_owner.stat == DEAD || !required_item || !(required_item in required_owner.GetAllContents()))
		return
	addtimer(CALLBACK(src, PROC_REF(confirm_required_item_pickup), picker), 0)

/datum/traitor_reputation_action_tracker/proc/confirm_required_item_pickup(mob/living/picker)
	var/datum/traitor_reputation_system/system = system_ref?.resolve()
	var/datum/traitor_reputation_contract/contract = contract_ref?.resolve()
	var/datum/antagonist/traitor/owner = system?.get_owner()
	var/datum/mind/owner_mind = owner?.owner
	var/obj/item/required_item = required_item_ref?.resolve()
	if(!system || !contract || !owner_mind?.key || picker?.ckey != owner_mind.key || !required_item || !(required_item in picker.GetAllContents()))
		return
	contract.theft_completed = TRUE
	var/mob/living/owner_mob = owner_mind.current
	if(owner_mob)
		to_chat(owner_mob, span_notice("Предмет изъят. Отправьте его капсулой, чтобы завершить контракт."))
		if(owner?.uplink)
			SStgui.update_uis(owner.uplink)

/datum/traitor_reputation_action_tracker/proc/complete_action(obj/item/returned_item)
	var/datum/traitor_reputation_system/system = system_ref?.resolve()
	var/datum/traitor_reputation_contract/contract = contract_ref?.resolve()
	if(!system || !contract || !(contract in system.active_contracts))
		qdel(src)
		return
	var/quality_grade = returned_item ? system.get_contract_quality(returned_item) : "Надёжно"
	var/quality_multiplier = 1
	var/quality_bonus_tc = 0
	switch(quality_grade)
		if("Безупречно")
			quality_multiplier = 1.25
			quality_bonus_tc = 1
		if("Надёжно")
			quality_multiplier = 1
		else
			quality_multiplier = 0.75
	contract.quality_grade = quality_grade
	var/reputation_reward = round(contract.reputation_reward * quality_multiplier)
	var/tc_reward = contract.reward_tc + quality_bonus_tc
	system.active_contracts -= contract
	system.completed_goals += 1
	system.quality_contracts += 1
	var/quality_score = quality_grade == "Безупречно" ? 100 : quality_grade == "Надёжно" ? 75 : 50
	system.quality_score = round(((system.quality_score * (system.quality_contracts - 1)) + quality_score) / system.quality_contracts)
	system.add_reputation(reputation_reward)
	system.earned_tc += tc_reward
	system.record_contract_completion(contract.contract_type, quality_grade)
	var/datum/antagonist/traitor/owner = system.get_owner()
	var/datum/mind/owner_mind = owner?.owner
	if(owner?.uplink)
		owner.uplink.telecrystals += tc_reward
		SStgui.update_uis(owner.uplink)
	var/mob/living/owner_mob = owner_mind?.current
	if(owner_mob)
		to_chat(owner_mob, span_notice("Контракт «[contract.title]» выполнен с оценкой «[quality_grade]»: [reputation_reward] репутации и [tc_reward] CR."))
		var/turf/evidence_turf = get_turf(owner_mob)
		var/obj/item/traitor_reputation_evidence/evidence = new(evidence_turf)
		evidence.configure(system, contract, owner_mob)
	qdel(contract)
	qdel(src)

/obj/structure/closet/supplypod/centcompod/inteq_contract
	reversing = TRUE
	effectQuiet = TRUE
	delays = list(POD_TRANSIT = 8 SECONDS, POD_FALLING = 4, POD_OPENING = 2 SECONDS, POD_LEAVING = 12 SECONDS)
	var/datum/weakref/system_ref
	var/datum/weakref/contract_ref
	var/datum/weakref/required_item_ref

/obj/structure/closet/supplypod/centcompod/inteq_contract/Initialize(mapload, customStyle = FALSE, datum/traitor_reputation_system/system, datum/traitor_reputation_contract/contract, obj/item/required_item)
	. = ..(mapload, customStyle)
	if(!system || !contract || !required_item)
		return INITIALIZE_HINT_QDEL
	system_ref = WEAKREF(system)
	contract_ref = WEAKREF(contract)
	required_item_ref = WEAKREF(required_item)

/obj/structure/closet/supplypod/centcompod/inteq_contract/insertion_allowed(atom/to_insert)
	return istype(to_insert, /obj/item)

/obj/structure/closet/supplypod/centcompod/inteq_contract/handleReturnAfterDeparting(atom/movable/holder = src)
	var/datum/traitor_reputation_system/system = system_ref?.resolve()
	var/datum/traitor_reputation_contract/contract = contract_ref?.resolve()
	var/obj/item/required_item = required_item_ref?.resolve()
	var/datum/traitor_reputation_action_tracker/tracker = contract?.action_tracker_ref?.resolve()
	if(system && contract && required_item && tracker && contract.theft_completed && contract in system.active_contracts && length(contents) == 1 && contents[1] == required_item)
		tracker.complete_action(required_item)
	for(var/atom/movable/cargo as anything in contents)
		qdel(cargo)
	qdel(src)

/obj/item/traitor_reputation_evidence
	name = "аномальная служебная улика"
	desc = "Запечатанный предмет с клеймом канала InteQ. На поверхности сохраняются следы прикосновения."
	icon = 'icons/obj/card.dmi'
	icon_state = "fingerprint0"
	w_class = WEIGHT_CLASS_TINY
	var/datum/weakref/agent_ref
	var/datum/weakref/system_ref
	var/datum/weakref/contract_ref
	var/event_description

/obj/item/traitor_reputation_evidence/proc/configure(datum/traitor_reputation_system/system, datum/traitor_reputation_contract/contract, mob/living/agent)
	system_ref = WEAKREF(system)
	contract_ref = WEAKREF(contract)
	agent_ref = WEAKREF(agent)
	event_description = contract?.title || "неизвестное задание"
	add_fingerprint(agent)
	add_hiddenprint(agent)
	icon_state = "fingerprint1"

/obj/item/traitor_reputation_evidence/examine(mob/user)
	. = ..()
	var/mob/living/agent = agent_ref?.resolve()
	. += span_notice("Тип события: [event_description].")
	if(agent)
		. += span_warning("Криминалистический анализ может связать улику с отпечатком или ДНК агента.")
	else
		. += span_warning("Источник отпечатка уже недоступен для сопоставления.")

/datum/traitor_reputation_kill_tracker
	var/datum/weakref/target_ref
	var/datum/weakref/system_ref
	var/datum/weakref/contract_ref
	var/datum/weakref/required_item_ref

/datum/traitor_reputation_kill_tracker/New(mob/living/carbon/human/target, datum/traitor_reputation_system/system, datum/traitor_reputation_contract/contract)
	. = ..()
	target_ref = WEAKREF(target)
	system_ref = WEAKREF(system)
	contract_ref = WEAKREF(contract)
	RegisterSignal(target, COMSIG_LIVING_DEATH, PROC_REF(on_target_death))
	RegisterSignal(target, COMSIG_PARENT_QDELETING, PROC_REF(on_target_deleted))
	var/obj/item/required_item = contract.required_item_ref?.resolve()
	if(required_item)
		required_item_ref = WEAKREF(required_item)
		RegisterSignal(required_item, COMSIG_ITEM_PICKUP, PROC_REF(on_required_item_pickup))

/datum/traitor_reputation_kill_tracker/Destroy()
	var/mob/living/carbon/human/target = target_ref?.resolve()
	if(target)
		UnregisterSignal(target, list(COMSIG_LIVING_DEATH, COMSIG_PARENT_QDELETING))
	var/obj/item/required_item = required_item_ref?.resolve()
	if(required_item)
		UnregisterSignal(required_item, COMSIG_ITEM_PICKUP)
	system_ref = null
	contract_ref = null
	target_ref = null
	required_item_ref = null
	return ..()

/datum/traitor_reputation_kill_tracker/proc/on_required_item_pickup(datum/source, mob/living/picker)
	SIGNAL_HANDLER
	var/datum/traitor_reputation_contract/contract = contract_ref?.resolve()
	var/datum/traitor_reputation_system/system = system_ref?.resolve()
	var/datum/antagonist/traitor/owner = system?.get_owner()
	var/datum/mind/owner_mind = owner?.owner
	if(!contract || !owner_mind?.key)
		return
	if(picker?.ckey != owner_mind.key)
		to_chat(picker, span_warning("Эта вещь числится по назначенному InteQ-досье другого агента."))
		return
	var/mob/living/carbon/human/target = target_ref?.resolve()
	var/obj/item/required_item = required_item_ref?.resolve()
	if(!target || !required_item || !(required_item in target.GetAllContents()))
		return
	addtimer(CALLBACK(src, PROC_REF(confirm_required_item_pickup), picker), 0)

/datum/traitor_reputation_kill_tracker/proc/confirm_required_item_pickup(mob/living/picker)
	var/datum/traitor_reputation_contract/contract = contract_ref?.resolve()
	var/datum/traitor_reputation_system/system = system_ref?.resolve()
	var/datum/antagonist/traitor/owner = system?.get_owner()
	var/datum/mind/owner_mind = owner?.owner
	var/obj/item/required_item = required_item_ref?.resolve()
	if(!contract || !owner_mind?.key || picker?.ckey != owner_mind.key || !required_item || !(required_item in picker.GetAllContents()))
		return
	contract.theft_completed = TRUE
	to_chat(picker, span_notice("Предмет [contract.required_item_name] изъят с владельца [contract.required_item_owner_name]. Ликвидируйте цель, чтобы закрыть досье."))
	var/mob/living/owner_mob = owner_mind.current
	if(owner_mob)
		owner_mob.playsound_local(owner_mob, 'sound/machines/terminal_off.ogg', 40, FALSE)
		if(owner.uplink)
			SStgui.update_uis(owner.uplink)

/datum/traitor_reputation_kill_tracker/proc/on_target_death(mob/living/carbon/human/target, gibbed)
	SIGNAL_HANDLER
	var/datum/traitor_reputation_system/system = system_ref?.resolve()
	var/datum/traitor_reputation_contract/contract = contract_ref?.resolve()
	if(!system || !contract)
		qdel(src)
		return
	var/datum/antagonist/traitor/owner = system.get_owner()
	var/datum/mind/owner_mind = owner?.owner
	var/mob/living/owner_mob = owner_mind?.current
	if(!owner_mind?.key || !owner_mob || target.lastattackerckey != owner_mind.key)
		system.active_contracts -= contract
		qdel(contract)
		if(owner?.uplink)
			SStgui.update_uis(owner.uplink)
		qdel(src)
		return
	if(!contract.theft_completed)
		to_chat(owner_mob, span_warning("Заказ на устранение не выполнен: сначала украдите [contract.required_item_name] у [contract.required_item_owner_name]."))
		system.active_contracts -= contract
		qdel(contract)
		if(owner?.uplink)
			SStgui.update_uis(owner.uplink)
		qdel(src)
		return
	var/obj/item/required_item = contract.required_item_ref?.resolve()
	var/item_in_agent = FALSE
	if(required_item)
		for(var/obj/item/owned_item as anything in owner_mob.GetAllContents())
			if(owned_item == required_item)
				item_in_agent = TRUE
				break
	if(!item_in_agent)
		to_chat(owner_mob, span_warning("Предмет [contract.required_item_name] не был у вас при ликвидации. Досье закрыто без награды."))
		system.active_contracts -= contract
		qdel(contract)
		if(owner?.uplink)
			SStgui.update_uis(owner.uplink)
		qdel(src)
		return
	system.active_contracts -= contract
	system.completed_goals += 1
	var/witness_free = TRUE
	var/turf/event_turf = get_turf(target)
	for(var/mob/living/carbon/human/witness as anything in GLOB.human_list)
		if(QDELETED(witness) || witness == target || witness.stat == DEAD || !witness.client)
			continue
		if(event_turf && get_dist(witness, event_turf) <= 7)
			witness_free = FALSE
			break
	var/quality_reputation = contract.reputation_reward
	var/quality_tc = contract.reward_tc
	var/quality_grade = "Надёжно"
	if(witness_free)
		quality_reputation = round(quality_reputation * 1.25)
		quality_tc += 2
		quality_grade = "Безупречно"
	contract.quality_grade = quality_grade
	system.add_reputation(quality_reputation)
	system.quality_contracts += 1
	system.record_contract_completion(contract.contract_type, quality_grade)
	system.quality_score = round(((system.quality_score * (system.quality_contracts - 1)) + (witness_free ? 100 : 75)) / system.quality_contracts)
	system.earned_tc += quality_tc
	if(owner?.uplink)
		owner.uplink.telecrystals += quality_tc
		SStgui.update_uis(owner.uplink)
	if(owner_mob)
		owner_mob.playsound_local(owner_mob, 'sound/machines/uplinkpurchase.ogg', 50, FALSE)
		to_chat(owner_mob, span_notice("Заказ на устранение выполнен с оценкой «[quality_grade]»: [quality_reputation] репутации и [quality_tc] CR."))
	var/obj/item/traitor_reputation_evidence/evidence = new(event_turf)
	evidence.configure(system, contract, owner_mob)
	qdel(contract)
	qdel(src)

// Цель удалена до завершения — контракт снимается без награды.
/datum/traitor_reputation_kill_tracker/proc/on_target_deleted(datum/source)
	SIGNAL_HANDLER
	var/datum/traitor_reputation_system/system = system_ref?.resolve()
	var/datum/traitor_reputation_contract/contract = contract_ref?.resolve()
	if(system && contract)
		system.active_contracts -= contract
		qdel(contract)
		var/datum/antagonist/traitor/owner = system.get_owner()
		if(owner?.uplink)
			SStgui.update_uis(owner.uplink)
	qdel(src)
