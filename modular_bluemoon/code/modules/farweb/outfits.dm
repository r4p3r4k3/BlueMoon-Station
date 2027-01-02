/datum/farweb_scenario
	var/list/role_titles = list(
		"Captain" = "Baron", "Head of Personnel" = "Hand",
		"Head of Security" = "Marduk", "Security Officer" = "Tiamat",
		"Warden" = "Incarn", "Detective" = "Sheriff",
		"Chief Engineer" = "Meister", "Station Engineer" = "Smith",
		"Atmospheric Technician" = "Hump",
		"Chief Medical Officer" = "Esculap", "Medical Doctor" = "Serpent",
		"Paramedic" = "Полевой лекарь", "Chemist" = "Chemsister",
		"Virologist" = "Чумной доктор", "Psychologist" = "Counselor",
		"Research Director" = "Великий учёный", "Scientist" = "Consyte",
		"Roboticist" = "Artificer", "Geneticist" = "Натуралист",
		"Quartermaster" = "Merchant", "Cargo Technician" = "Носильщик",
		"Shaft Miner" = "Digger", "Bartender" = "Innkeeper",
		"Cook" = "Cook", "Botanist" = "Soiler", "Chaplain" = "Bishop",
		"Curator" = "Archivist", "Janitor" = "Mortus", "Clown" = "Amuser",
		"Mime" = "Безмолвный шут", "Assistant" = "Misero",
		"AI" = "Оракул", "Cyborg" = "Голем",
	)

/datum/farweb_scenario/proc/create_outfit(datum/job/job)
	if(!active || !ispath(job.outfit, /datum/outfit/job))
		return null
	var/datum/outfit/job/outfit = new job.outfit
	outfit.uniform = /obj/item/clothing/under/tunic
	outfit.head = null
	outfit.suit = null
	outfit.suit_store = null
	outfit.shoes = /obj/item/clothing/shoes/jackboots
	if(job.departments & (DEPARTMENT_BITFLAG_SECURITY | DEPARTMENT_BITFLAG_COMMAND))
		outfit.suit = /obj/item/clothing/suit/armor/riot/knight
		outfit.head = /obj/item/clothing/head/helmet/knight
	if(job.title == "Captain")
		outfit.head = /obj/item/clothing/head/crown
	if(job.title == "Chaplain")
		outfit.suit = /obj/item/clothing/suit/hooded/chaplain_hoodie
	return outfit
