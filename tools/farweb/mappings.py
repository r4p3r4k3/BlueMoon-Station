# Правила адаптации типов Farweb к существующим системам BlueMoon.

PREFIX = '/obj/structure/farweb_'

EXACT = {
    '/obj/reagent/WELL': PREFIX + 'well',
    '/obj/machinery/telecomms/allinone': '/obj/machinery/telecomms/allinone/farweb',
    '/obj/item/weapon/arrow': '/obj/item/ammo_casing/arrow',
    '/obj/item/weapon/crossbow': '/obj/item/gun/ballistic/bow',
    '/obj/item/device/flashlight': '/obj/item/flashlight',
    '/obj/item/weapon/reagent_containers/glass/drinkingglass': '/obj/item/reagent_containers/food/drinks/drinkingglass',
    '/obj/item/clothing/gloves/combat/gauntlet/steel': '/obj/item/clothing/gloves/plate',
    '/obj/item/clothing/shoes/lw/paladin': '/obj/item/clothing/shoes/plate',
    '/obj/machinery/disposal': '/obj/structure/closet/crate/wooden',
    '/obj/machinery/disposal/deliveryChute': '/obj/structure/closet/crate/wooden',
    '/obj/machinery/portable_atmospherics/hydroponics/soil': '/obj/machinery/hydroponics/soil',
    '/obj/structure/anvil': PREFIX + 'anvil',
    '/obj/structure/millstone': '/obj/machinery/reagentgrinder',
    '/obj/item/weapon/storage/forge': PREFIX + 'furnace',
    '/obj/item/weapon/storage/forge/bigForge': PREFIX + 'furnace',
    '/obj/structure/torchwall': PREFIX + 'lamp',
    '/obj/structure/fireplace': PREFIX + 'lamp/hearth',
    '/obj/structure/fireplace/hearth/lighted': PREFIX + 'lamp/hearth',
    '/obj/structure/door_protect': '/obj/structure/mineral_door/wood',
    '/obj/structure/bee_hive': '/obj/structure/beebox',
    '/obj/structure/optable': '/obj/structure/table/optable',
    '/obj/machinery/optable': '/obj/structure/table/optable',
    '/obj/structure/railing': '/obj/structure/railing',
    '/obj/structure/railing/fake': '/obj/structure/railing',
    '/obj/structure/grille/reinforced/bars': '/obj/structure/grille',
    '/obj/structure/grille/reinforced/bars/east': '/obj/structure/grille',
    '/obj/structure/window/full/reinforced/black': '/obj/structure/window/reinforced/fulltile',
    '/obj/structure/stool': '/obj/structure/chair/stool',
    '/obj/structure/stool/bed': '/obj/structure/bed',
    '/obj/structure/stool/bed/chair': '/obj/structure/chair/wood',
    '/obj/structure/stool/bed/sleepingbag': '/obj/structure/bed',
    '/obj/structure/morgueslab': '/obj/structure/table/optable',
    '/obj/structure/morgueplate': '/obj/structure/sign',
    '/obj/item/weapon/stone': '/obj/item/stack/ore/glass',
    '/obj/item/weapon/hammer': '/obj/item/melee/smith/hammer',
    '/obj/item/weapon/smithing/hammer': '/obj/item/melee/smith/hammer',
    '/obj/item/weapon/pickaxe': '/obj/item/pickaxe',
    '/obj/item/weapon/shovel': '/obj/item/shovel',
    '/obj/item/weapon/handcuffs': '/obj/item/restraints/handcuffs',
    '/obj/item/weapon/kitchen/utensil/knife': '/obj/item/kitchen/knife',
    '/obj/item/weapon/kitchen/utensil/knife/combat': '/obj/item/kitchen/knife/combat',
    '/obj/item/weapon/flame/candle': '/obj/item/candle',
    '/obj/item/weapon/flame/torch': '/obj/item/flashlight/flare/torch',
    '/obj/item/weapon/flame/lighter': '/obj/item/lighter',
    '/obj/item/weapon/book': '/obj/item/book/manual/farweb',
    '/obj/item/weapon/sword': '/obj/item/melee/smith/shortsword',
    '/obj/item/weapon/whip': '/obj/item/melee/chainofcommand',
    '/obj/item/weapon/reagent_containers/glass/wood': '/obj/item/reagent_containers/food/drinks/mug',
    '/obj/item/weapon/reagent_containers/glass/beaker/bowl': '/obj/item/reagent_containers/glass/bowl',
    '/obj/item/weapon/reagent_containers/glass/beaker/stewpan': '/obj/item/reagent_containers/glass/bowl',
    '/obj/item/weapon/reagent_containers/glass/beaker/chalice': '/obj/item/reagent_containers/food/drinks/drinkingglass',
    '/obj/item/weapon/reagent_containers/food/drinks/flour': '/obj/item/reagent_containers/food/condiment/flour',
    '/obj/item/weapon/reagent_containers/food/snacks/sliceable/cheesewheel': '/obj/item/reagent_containers/food/snacks/store/cheesewheel',
    '/obj/item/weapon/reagent_containers/food/snacks/meat': '/obj/item/reagent_containers/food/snacks/meat/slab',
    '/obj/item/weapon/reagent_containers/food/snacks/sugar': '/obj/item/reagent_containers/food/condiment/sugar',
    '/obj/item/weapon/reagent_containers/food/snacks/egg': '/obj/item/reagent_containers/food/snacks/egg',
    '/obj/structure/lifeweb/statue/well': PREFIX + 'well',
}

# Названия профессий остаются внутренними ключами BlueMoon.
ROLES = {
    'Weaponsmith': 'Station Engineer', 'Armorsmith': 'Station Engineer',
    'Metalsmith': 'Station Engineer', 'Apprentice': 'Station Engineer',
    'Esculap': 'Chief Medical Officer', 'Serpent': 'Medical Doctor',
    'Chemsister': 'Chemist', 'Counselor': 'Psychologist', 'Hump': 'Station Engineer',
    'Incarn': 'Warden', 'Sheriff': 'Detective', 'Ordinator': 'Security Officer',
    'Baron': 'Captain', 'Hand': 'Head of Personnel', 'Marduk': 'Head of Security',
    'Tiamat': 'Security Officer', 'Inquisitor': 'Detective', 'Meister': 'Chief Engineer',
    'Artificer': 'Station Engineer', 'Smith': 'Station Engineer', 'Squire': 'Assistant',
    'Merchant': 'Quartermaster', 'Docker': 'Cargo Technician', 'Digger': 'Shaft Miner',
    'Aesculap': 'Chief Medical Officer', 'Doctor': 'Medical Doctor', 'Medic': 'Medical Doctor',
    'Surgeon': 'Medical Doctor', 'Alchemist': 'Chemist', 'Bishop': 'Chaplain',
    'Priest': 'Chaplain', 'Soiler': 'Botanist', 'Cook': 'Cook', 'Innkeeper': 'Bartender',
    'Amuser': 'Clown', 'Jester': 'Clown', 'Bum': 'Assistant', 'Misero': 'Assistant',
    'Servant': 'Assistant', 'Scuff': 'Assistant', 'Mortus': 'Janitor', 'Bouncer': 'Bouncer',
    'Tribunal Veteran': 'Warden', 'Archivist': 'Curator', 'Consyte': 'Scientist',
}

# Служебные маркеры исходного движка не должны превращаться в игровые предметы.
OMIT_PREFIXES = (
    '/obj/effect/', '/obj/item/projectile', '/obj/structure/disposalpipe',
    '/obj/structure/sign/', '/obj/structure/beatiful_carpet', '/obj/structure/ceiling',
    '/obj/structure/lifeweb/s_stone', '/obj/machinery/power', '/obj/machinery/atmospherics',
    '/obj/machinery/telecomms/',
    '/obj/structure/cable', '/obj/structure/wallvent', '/obj/structure/bigfloors',
)

FAMILIES = (
    ('/obj/structure/rack/lwtable', '/obj/structure/table/wood'),
    ('/obj/structure/rack', '/obj/structure/rack'),
    ('/obj/structure/fireplace', PREFIX + 'lamp/hearth'),
    ('/obj/structure/bridge_small', '/obj/structure/lattice'),
    ('/obj/item/weapon/flame/candle', '/obj/item/candle'),
    ('/obj/item/weapon/flame/torch', '/obj/item/flashlight/flare/torch'),
    ('/obj/item/weapon/melee/classic_baton', '/obj/item/melee/classic_baton'),
    ('/obj/item/weapon/throwingknife', '/obj/item/kitchen/knife/combat'),
    ('/obj/structure/mineral_door', '/obj/structure/mineral_door/wood'),
    ('/obj/machinery/door', '/obj/structure/mineral_door/wood'),
    ('/obj/structure/closet', '/obj/structure/closet/crate/wooden'),
    ('/obj/structure/bookcase', '/obj/structure/bookcase'),
    ('/obj/structure/sink', '/obj/structure/sink'),
    ('/obj/structure/mirror', '/obj/structure/mirror'),
    ('/obj/structure/toilet', '/obj/structure/toilet'),
    ('/obj/structure/grille', '/obj/structure/grille'),
    ('/obj/structure/window', '/obj/structure/window/reinforced/fulltile'),
    ('/obj/structure/lattice', '/obj/structure/lattice'),
    ('/obj/structure/bed', '/obj/structure/bed'),
    ('/obj/structure/stool/bed/chair', '/obj/structure/chair/wood'),
    ('/obj/structure/stool/bed', '/obj/structure/bed'),
    ('/obj/structure/chair', '/obj/structure/chair/wood'),
    ('/obj/structure/statue', '/obj/structure/statue/sandstone/assistant'),
    ('/obj/structure/lifeweb/statue', '/obj/structure/statue/sandstone/assistant'),
    ('/obj/structure/lifeweb/mushroom', '/obj/structure/glowshroom'),
    ('/obj/structure/lifeweb/tallshroom', '/obj/structure/glowshroom'),
    ('/obj/machinery/glowshroom', '/obj/structure/glowshroom'),
    ('/obj/machinery/light', PREFIX + 'lamp'),
    ('/obj/machinery/redlamp', PREFIX + 'lamp'),
    ('/obj/machinery/floodlight', PREFIX + 'lamp'),
    ('/obj/machinery/web_recharger', '/obj/machinery/recharger'),
    ('/obj/machinery/recharger', '/obj/machinery/recharger'),
    ('/obj/machinery/hydroponics', '/obj/machinery/hydroponics/soil'),
    ('/obj/item/weapon/sword', '/obj/item/melee/smith/shortsword'),
    ('/obj/item/weapon/claymore', '/obj/item/melee/smith/twohand/broadsword'),
    ('/obj/item/weapon/hatchet', '/obj/item/hatchet'),
    ('/obj/item/weapon/axe', '/obj/item/fireaxe'),
    ('/obj/item/weapon/spear', '/obj/item/spear'),
    ('/obj/item/weapon/shield', '/obj/item/shield/riot/roman'),
    ('/obj/item/weapon/storage/backpack', '/obj/item/storage/backpack/satchel'),
    ('/obj/item/weapon/storage/firstaid', '/obj/item/storage/firstaid/regular'),
    ('/obj/item/weapon/storage', '/obj/item/storage/box'),
    ('/obj/item/weapon/reagent_containers/glass/bottle/lifeweb', '/obj/item/reagent_containers/glass/bottle/epinephrine'),
    ('/obj/item/weapon/reagent_containers/glass/goblet', '/obj/item/reagent_containers/food/drinks/drinkingglass'),
    ('/obj/item/weapon/reagent_containers/pill/lifeweb', '/obj/item/reagent_containers/pill/patch/styptic'),
    ('/obj/item/weapon/reagent_containers/food/snacks/grown/mushroom', '/obj/item/reagent_containers/food/snacks/grown/mushroom/plumphelmet'),
)


def turf_target(path, variables):
    if path == '/turf/space':
        return '/turf/open/openspace'
    if '/wall/' in path or path.endswith('/wall'):
        if '/cave' in path:
            return '/turf/closed/mineral/random/low_chance'
        if 'wood' in path:
            return '/turf/closed/wall/mineral/wood'
        return '/turf/closed/wall/mineral/sandstone'
    if variables.get('density') == '1':
        return '/turf/closed/wall/mineral/iron'
    if path.endswith('/open'):
        return '/turf/open/openspace'
    if '/water' in path:
        return '/turf/open/water/farweb'
    if 'snow' in path:
        return '/turf/open/floor/plating/asteroid/snow'
    if 'magma' in path or '/hell' in path:
        return '/turf/open/lava/smooth'
    if 'carpet' in path:
        return '/turf/open/floor/carpet'
    if 'dirt' in path:
        return '/turf/open/floor/plating/dirt'
    if 'wood' in path:
        return '/turf/open/floor/wood'
    if 'rail' in path:
        return '/turf/open/floor/wood'
    return '/turf/open/floor/stone'


def object_target(path, known_types):
    if path in EXACT:
        return EXACT[path], 'explicit'
    if path.startswith(OMIT_PREFIXES):
        return None, 'service_or_decoration'
    if path in known_types:
        return path, 'existing'
    for prefix, target in FAMILIES:
        if path == prefix or path.startswith(prefix + '/'):
            return target, 'analogue'
    for prefix in ('/obj/item/weapon/', '/obj/item/device/'):
        if path.startswith(prefix):
            candidate = '/obj/item/' + path[len(prefix):]
            if candidate in known_types:
                return candidate, 'legacy_path'
    if path.startswith('/mob/'):
        # Не подменяем неизвестного монстра случайным враждебным мобом.
        return None, 'unported_mob'
    if path.startswith('/obj/'):
        return '/obj/structure/farweb_relic', 'unported_prop'
    raise ValueError('Неизвестный корень типа: ' + path)
