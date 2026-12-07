"""B3-Geometrie: feste 2x2-Blocker und unveränderter Spiralweg je Build."""
from collections import deque
import copy
import json

MAZE = "docs/balance/b3-maze.json"


def layout_fuer(catalog, name, scenario):
    layout = copy.deepcopy(catalog["layouts"][name])
    if name == "maze" and scenario in ("S03", "S04"):
        # Vier zentrale Plätze: die Quellen I0/I1 übernehmen D2/D3.
        layout["slots"]["I0"] = layout["slots"].pop("D2")
        layout["slots"]["I1"] = layout["slots"].pop("D3")
        extra = [17, 20]
        if extra not in layout["rocks"]:
            raise ValueError("Zusatzplatz muss einen vorhandenen Innenwandstein ersetzen")
        layout["rocks"].remove(extra)
        layout["slots"]["I2"] = extra
        layout["central_role_aliases"] = {"I0": "D2", "I1": "D3"}
    return layout


def rasterweg(layout):
    """Kardinaler Rasterweg inklusive 2x2-Towerflächen und inaktiver Plätze."""
    anchors = layout.get("rocks", []) + list(layout["slots"].values())
    occupied = set()
    width, height = layout["size"]
    for x, y in anchors:
        cells = {(x + dx, y + dy) for dx in (0, 1) for dy in (0, 1)}
        if cells & occupied or any(not (0 <= cx < width and 0 <= cy < height) for cx, cy in cells):
            raise ValueError("Überlappende oder außerhalb liegende 2x2-Fläche")
        occupied.update(cells)
    start, goal = map(tuple, (layout["path"][0], layout["path"][-1]))
    if start in occupied or goal in occupied:
        raise ValueError("Start/Ziel blockiert")
    previous, queue = {start: None}, deque([start])
    while queue:
        p = queue.popleft()
        for dx, dy in ((1, 0), (0, 1), (-1, 0), (0, -1)):
            n = p[0] + dx, p[1] + dy
            if 0 <= n[0] < width and 0 <= n[1] < height and n not in occupied and n not in previous:
                previous[n] = p
                queue.append(n)
    if goal not in previous:
        raise ValueError("Kein Weg zum Ziel")
    path, p = [], goal
    while p is not None:
        path.append(list(p))
        p = previous[p]
    return list(reversed(path))


def maze_pruefen(catalog, root):
    source = json.loads((root / MAZE).read_text(encoding="utf-8"))
    for key in ("size", "slots", "rocks", "path", "weg", "weg_felder"):
        if catalog["layouts"]["maze"].get(key) != source.get(key):
            raise ValueError("Katalog und maßgebliche Maze-Datei verschieden: " + key)
    for scenario in ("S01", "S01b", "S03", "S04"):
        layout = layout_fuer(catalog, "maze", scenario)
        if rasterweg(layout) != source["weg"] or len(source["weg"]) != source["weg_felder"]:
            raise ValueError("Maze-Weg stimmt nicht mit der vollständigen Vorlage überein")
