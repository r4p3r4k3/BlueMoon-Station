# Общая проверка маршрутов: двери считаются открываемыми, окна и решётки — преградами.
from collections import deque
from tools.mapmerge2.dmm import parse_map_atom

STAIR = '/obj/structure/ladder/farweb'


def summarize(world):
    summaries = {}
    for key, tile in world.dictionary.items():
        atoms = [parse_map_atom(value) for value in tile]
        paths = [path for path, _ in atoms]
        terrain = next(path for path in paths if path.startswith('/turf/'))
        walkable = terrain.startswith('/turf/open/') and not terrain.startswith(('/turf/open/lava', '/turf/open/chasm'))
        if terrain == '/turf/open/openspace' and STAIR not in paths:
            walkable = False
        blocking = any(path.startswith(('/obj/structure/grille', '/obj/structure/window/', '/obj/effect/spawner/structure/window')) for path in paths)
        summaries[key] = (atoms, walkable and not blocking)
    return summaries


def reachable(world):
    summaries = summarize(world)
    walkable = set()
    stairs = set()
    passages = {}
    for position, key in world.grid.items():
        atoms, can_walk = summaries[key]
        if can_walk:
            walkable.add(position)
        for path, variables in atoms:
            if path == STAIR:
                stairs.add(position)
            if path == '/obj/structure/farweb_passage':
                passages[variables['destination'].strip('"')] = position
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
    return visited
