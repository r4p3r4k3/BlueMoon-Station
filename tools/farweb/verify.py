# Статическая проверка геометрии и регистрации адаптированной карты.
from collections import Counter, deque
import json
from pathlib import Path
import re
import sys

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT))
from tools.mapmerge2.dmm import DMM, parse_map_atom
from tools.farweb.convert import MAP, SPAWN, STAIR, known_types


def verify():
    world = DMM.from_file(MAP)
    assert tuple(world.size) == (200, 200, 9), world.size
    assert len(world.grid) == 200 * 200 * 9, 'В геометрии есть пропуски'
    known = known_types()
    summaries = {}
    errors = []
    for key, tile in world.dictionary.items():
        atoms = [parse_map_atom(a) for a in tile]
        paths = [path for path, _ in atoms]
        assert sum(p.startswith('/turf/') for p in paths) == 1
        assert sum(p.startswith('/area/') for p in paths) == 1
        for path in paths:
            assert path in known, 'Отсутствует тип: ' + path
        terrain = next(p for p in paths if p.startswith('/turf/'))
        walkable = terrain.startswith('/turf/open/') and not terrain.startswith(('/turf/open/lava', '/turf/open/chasm'))
        if terrain == '/turf/open/openspace' and STAIR not in paths:
            walkable = False
        blocking = any(p.startswith(('/obj/structure/grille', '/obj/structure/window/', '/obj/effect/spawner/structure/window')) for p in paths)
        summaries[key] = (atoms, walkable and not blocking)
    walkable = set()
    stairs = set()
    spawns = []
    docks = {}
    passages = {}
    for position, key in world.grid.items():
        atoms, can_walk = summaries[key]
        if can_walk:
            walkable.add(position)
        for path, variables in atoms:
            if path == STAIR:
                stairs.add(position)
            if path == SPAWN:
                spawns.append((position, variables.get('job_title', '').strip('"')))
                if not can_walk:
                    errors.append(('spawn_blocked', position))
            if path == '/obj/effect/farweb_dock':
                docks[variables['port_id'].strip('"')] = position
            if path == '/obj/structure/farweb_passage':
                passages[variables['destination'].strip('"')] = position
    assert set(docks) == {'emergency_home', 'supply_home', 'arrivals_stationary'}
    assert set(passages) == {'town', 'harbour'}
    assert all(p in walkable for p in docks.values())
    assert len(spawns) >= 100
    spawn_roles = Counter(role for _, role in spawns)
    assert all(role in spawn_roles for role in ['Captain', 'Head of Personnel', 'Head of Security', 'Medical Doctor', 'Station Engineer', 'Assistant'])
    origin = passages['harbour']
    visited = {origin}
    queue = deque([origin])
    while queue:
        x, y, z = queue.popleft()
        neighbours = [(x + 1, y, z), (x - 1, y, z), (x, y + 1, z), (x, y - 1, z)]
        if (x, y, z) in stairs:
            neighbours.extend(p for p in [(x, y, z - 1), (x, y, z + 1)] if p in stairs)
        if (x, y, z) == origin:
            neighbours.append((100, 21, 9))
        if (x, y, z) == passages['town']:
            neighbours.append(origin)
        for neighbour in neighbours:
            if neighbour in walkable and neighbour not in visited:
                visited.add(neighbour)
                queue.append(neighbour)
    isolated_spawns = [(position, role) for position, role in spawns if position not in visited]
    for position, role in isolated_spawns:
        errors.append(('spawn_unreachable', position, role))
    for position in stairs:
        x, y, z = position
        if not any(p in stairs for p in [(x, y, z - 1), (x, y, z + 1)]):
            errors.append(('stair_unconnected', position))
    includes = (ROOT / 'tgstation.dme').read_text()
    for source in (ROOT / 'modular_bluemoon/code/modules/farweb').glob('*.dm'):
        assert '#include "' + str(source.relative_to(ROOT)).replace('/', '\\') + '"' in includes
    print(json.dumps({'size': list(world.size), 'reachable': len(visited), 'spawns': len(spawns), 'roles': spawn_roles, 'stairs': len(stairs), 'errors': errors}, ensure_ascii=False, indent=2))
    return not errors


if __name__ == '__main__':
    sys.exit(0 if verify() else 1)
