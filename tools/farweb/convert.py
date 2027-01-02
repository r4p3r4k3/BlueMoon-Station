# Воспроизводимый перенос геометрии Golden River без внешних спрайтов и звуков.
import argparse
import csv
import hashlib
import json
import random
import re
from collections import Counter
from pathlib import Path
import sys

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT))
from tools.mapmerge2.dmm import Coordinate, DMM, parse_map_atom
from tools.asset_lint.references import included_sources
from tools.farweb.geometry import reachable
from tools.farweb.mappings import EXACT, ROLES, object_target, turf_target

SOURCE_COMMIT = 'b8217e58c6a9617fdca950597066cf58d3a07d9f'
SOURCE_SHA256 = '67e29439b1c5a0c851162f6de351599fd28efeec3c00dbc96fd13075709c808a'
MAP = ROOT / '_maps/map_files/Farweb/golden_river.dmm'
REPORT = ROOT / 'docs/farweb'
STAIR = '/obj/structure/ladder/farweb'
SPAWN = '/obj/effect/farweb_spawn'
ROCK = '/turf/closed/indestructible/farweb_rock'


def known_types():
    paths = set()
    for name in sorted(included_sources(str(ROOT / 'tgstation.dme'))):
        filename = ROOT / name
        if filename.suffix != '.dm' or not filename.exists() or 'unit_tests' in filename.parts:
            continue
        for match in re.finditer(r'^(/(?:obj|mob|turf|area)(?:/\w+)*)\b', filename.read_text(encoding='utf-8-sig', errors='replace'), re.M):
            path = match[1]
            while path:
                paths.add(path)
                path = path.rpartition('/')[0]
    return paths


def atom(path, variables=None):
    if not variables:
        return path
    return path + '{' + '; '.join(k + ' = ' + str(v) for k, v in variables.items()) + '}'


def area_target(path):
    suffix = re.sub(r'[^a-z0-9_]', '_', path.lower().removeprefix('/area/').replace('/', '_'))
    return '/area/farweb/' + suffix


def is_stair(path):
    return path.startswith(('/obj/multiz/stairs', '/obj/multiz/ladder', '/obj/structure/lifeweb/stairs'))


def convert(source_path):
    random.seed(13013)
    if hashlib.sha256(source_path.read_bytes()).hexdigest() != SOURCE_SHA256:
        raise ValueError('Исходник отличается от закреплённой версии Golden River')
    source = DMM.from_file(source_path)
    if tuple(source.size) != (200, 200, 8):
        raise ValueError('Ожидалась исходная карта 200×200×8 из закреплённого коммита')
    types = known_types()
    output = DMM(3, Coordinate(200, 200, 9))
    converted = {}
    audit = Counter()
    area_names = {}
    count = Counter(source.grid.values())
    for key, contents in source.dictionary.items():
        objects, turfs, areas = [], [], []
        for raw in contents:
            path, variables = parse_map_atom(raw)
            if path.startswith('/area'):
                target = area_target(path)
                area_names[target] = path
                areas.append(target)
                reason = 'region'
            elif path.startswith('/turf'):
                target = turf_target(path, variables)
                if '/wall/r_wall/cave' in path:
                    target = ROCK
                turfs.append(target)
                reason = 'terrain'
            elif path == '/obj/effect/landmark/start':
                title = variables.get('name', '"Assistant"').strip('"')
                target = atom(SPAWN, {'job_title': json.dumps(ROLES.get(title, 'Assistant'))})
                objects.append(target)
                reason = 'spawn'
            elif is_stair(path):
                target = STAIR
                objects.append(target)
                reason = 'stairs'
            else:
                target, reason = object_target(path, types)
                if target:
                    edits = {}
                    if 'dir' in variables and variables['dir'] in ('1', '2', '4', '8'):
                        edits['dir'] = variables['dir']
                    objects.append(atom(target, edits))
            audit[(path, target or '', reason)] += count[key]
        if not turfs or not areas:
            raise ValueError('На клетке отсутствует покрытие или область: ' + str(key))
        # В старом формате несколько покрытий обозначали последовательную замену.
        turf = turfs[-1]
        if turf.startswith('/turf/closed'):
            objects = []
        objects = normalize_objects(objects)
        converted[key] = tuple(objects + [turf, areas[-1]])
    for position, key in source.grid.items():
        output.set_tile(position, converted[key])
    stairs = normalize_stairs(output)
    install_harbour(output)
    isolated_spawns = remove_isolated_spawns(output)
    add_supplies(output)
    referenced = {parse_map_atom(a)[0] for tile in output.dictionary.values() for a in tile}
    missing = sorted(referenced - types - set(area_names))
    if missing:
        raise ValueError('Отсутствующие типы BlueMoon: ' + ', '.join(missing))
    MAP.parent.mkdir(parents=True, exist_ok=True)
    output.to_file(MAP)
    write_areas(area_names)
    write_audit(audit)
    metadata = {
        'source_repository': 'https://github.com/SS13-Source-Archive/Farweb',
        'source_commit': SOURCE_COMMIT,
        'source_file': 'maps/new/goldenriver-low.dmm',
        'source_sha256': hashlib.sha256(source_path.read_bytes()).hexdigest(),
        'size': list(output.size),
        'stairs': stairs,
        'isolated_spawn_points_removed': isolated_spawns,
        'objects_by_result': dict(sum_reasons(audit)),
    }
    (REPORT / 'conversion.json').write_text(json.dumps(metadata, ensure_ascii=False, indent=2) + '\n')
    print(json.dumps(metadata, ensure_ascii=False, indent=2))


def normalize_objects(objects):
    result = []
    seen = set()
    paths = {parse_map_atom(value)[0] for value in objects}
    window = '/obj/structure/window/reinforced/fulltile'
    grille_window = '/obj/structure/grille' in paths and window in paths
    for value in objects:
        path = parse_map_atom(value)[0]
        if grille_window and path in ('/obj/structure/grille', window):
            continue
        if not path.startswith('/obj/item/'):
            if path in seen:
                continue
            seen.add(path)
        result.append(value)
    if grille_window:
        result = [value for value in result if not parse_map_atom(value)[0].startswith('/obj/structure/')]
        result.append(atom('/obj/effect/spawner/structure/window/reinforced', {'install_airbags': '0'}))
    return result


def sum_reasons(audit):
    result = Counter()
    for (_, _, reason), number in audit.items():
        result[reason] += number
    return result


def passable(tile):
    return any(a.startswith('/turf/open/') and a != '/turf/open/openspace' for a in tile)


def normalize_stairs(output):
    stairs = {pos for pos in output.grid if STAIR in output.get_tile(pos)}
    added = set()
    isolated = []
    for x, y, z in sorted(stairs):
        neighbours = [(x, y, z + offset) for offset in (-1, 1) if 1 <= z + offset <= 8]
        if any(p in stairs for p in neighbours):
            continue
        target = next((p for p in neighbours if passable(output.get_tile(p))), None)
        if target:
            added.add(target)
        else:
            isolated.append((x, y, z))
    for position in sorted(added):
        output.set_tile(position, [STAIR] + list(output.get_tile(position)))
    # Изолированные исходные декорации не должны выглядеть рабочими лестницами.
    for position in isolated:
        output.set_tile(position, [a for a in output.get_tile(position) if a != STAIR])
    return {'original': len(stairs), 'added_landings': len(added), 'unconnected_removed': isolated}


def install_harbour(output):
    # Служебный двор вырезается на отдельном уровне, сохраняя все помещения исходника.
    for x in range(1, 201):
        for y in range(1, 201):
            position = (x, y, 9)
            output.set_tile(position, ['/turf/open/floor/stone', '/area/farweb/harbour'])
    output.set_tile((100, 20, 9), [atom('/obj/structure/farweb_passage', {'destination': '"town"'}), '/turf/open/floor/stone', '/area/farweb/harbour'])
    for title, x, y in [('emergency_home', 60, 100), ('supply_home', 145, 100), ('arrivals_stationary', 145, 40)]:
        output.set_tile((x, y, 9), [atom('/obj/effect/farweb_dock', {'port_id': json.dumps(title)}), '/turf/open/floor/stone', '/area/farweb/harbour'])
    services = {
        (30, 25, 9): '/obj/machinery/computer/cargo',
        (33, 25, 9): '/obj/machinery/computer/communications',
        (36, 25, 9): '/obj/machinery/recharge_station',
        (39, 25, 9): '/obj/structure/farweb_well',
        (42, 25, 9): '/obj/machinery/telecomms/allinone/farweb',
        (45, 25, 9): '/obj/item/book/manual/farweb',
        (48, 25, 9): '/obj/structure/farweb_lamp',
    }
    for position, service in services.items():
        output.set_tile(position, [service, '/turf/open/floor/stone', '/area/farweb/harbour'])
    # Связь с двором не зависит от сквозного прохода через семь этажей.
    positions = sorted(p for p in output.grid if p[2] == 3 and passable(output.get_tile(p)) and 80 <= p[0] <= 130 and 90 <= p[1] <= 150)
    position = next(p for p in positions if len(output.get_tile(p)) == 2)
    output.set_tile(position, [atom('/obj/structure/farweb_passage', {'destination': '"harbour"'}), atom(SPAWN, {'job_title': '"farweb_town_entrance"'})] + list(output.get_tile(position)))


def remove_isolated_spawns(output):
    visited = reachable(output)
    removed = []
    for position, key in list(output.grid.items()):
        if position in visited:
            continue
        tile = output.dictionary[key]
        markers = [a for a in tile if a.startswith(SPAWN)]
        if not markers:
            continue
        for marker in markers:
            title = parse_map_atom(marker)[1]['job_title'].strip('"')
            if title != 'Assistant':
                raise ValueError('Недостижимая точка основной профессии: ' + str((position, title)))
        output.set_tile(position, [a for a in tile if not a.startswith(SPAWN)])
        removed.append(position)
    return removed


def add_supplies(output):
    # Поставки размещаем у точек появления; старый лодаут персонажа не заменяется.
    supplied = set()
    for position in sorted(output.grid):
        tile = list(output.get_tile(position))
        for value in tile:
            if not value.startswith(SPAWN):
                continue
            _, variables = parse_map_atom(value)
            title = variables['job_title'].strip('"')
            if title == 'farweb_town_entrance' or title in supplied:
                continue
            supplied.add(title)
            tile.insert(0, '/obj/item/book/manual/farweb')
            tile.insert(0, '/obj/structure/closet/crate/farweb_supplies')
            output.set_tile(position, tile)
            break


def write_areas(areas):
    lines = ['// Области сохраняют разделение помещений исходной карты Farweb.', '/area/farweb', '\tname = "Golden River"', '\trequires_power = FALSE', '\thas_gravity = STANDARD_GRAVITY', '\tambientsounds = null', '']
    for target, original in sorted(areas.items()):
        label = original.removeprefix('/area/').replace('/', ' ')
        lines.extend([target, '\tname = ' + json.dumps(label), ''])
    destination = ROOT / 'modular_bluemoon/code/modules/farweb/areas.dm'
    destination.write_text('\n'.join(lines), encoding='utf-8')


def write_audit(audit):
    REPORT.mkdir(parents=True, exist_ok=True)
    rows = sorted(audit.items())
    for offset in range(0, len(rows), 500):
        filename = REPORT / ('types_' + str(offset // 500 + 1) + '.tsv')
        with filename.open('w', newline='', encoding='utf-8') as stream:
            writer = csv.writer(stream, delimiter='\t', lineterminator='\n')
            writer.writerow(['source', 'target', 'result', 'occurrences'])
            for (source, target, reason), number in rows[offset:offset + 500]:
                writer.writerow([source, target, reason, number])


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description='Адаптация Golden River из закреплённой версии Farweb')
    parser.add_argument('source', type=Path)
    args = parser.parse_args()
    convert(args.source)
