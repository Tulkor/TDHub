"""B3-Versuchsplanung und Rezeptprüfung, ohne Prozess- oder Dateiausgabe."""
from collections import Counter
import copy
import json

from b3_layout import layout_fuer, maze_pruefen


def katalog_pruefen(catalog, ids, root):
    if "maze" in catalog["layouts"]:
        maze_pruefen(catalog, root)
    for s in catalog["scenarios"]:
        if s["id"] not in ids or "recipe" not in s:
            continue
        tower, tier = s["recipe"].split(":")
        definition = json.loads((root / "data/towers" / (tower + ".json")).read_text(encoding="utf-8"))
        recipe = Counter("%s:%s" % (r["tower"], r["tier"]) for r in definition["recipe"])
        common = Counter(s["variants"]["crafted"].values()) - Counter({s["recipe"]: 1})
        if int(tier) != 0 or recipe != Counter(s["ingredients"]) or (
                Counter(s["variants"]["ingredients"].values()) != common + recipe):
            raise ValueError("Zutateninventar passt nicht zum Rezept: " + s["id"])


def faelle(catalog, ids, seeds, stufe2=False, stufe3=False, layouts_filter=None):
    for s in catalog["scenarios"]:
        if s["id"] not in ids:
            continue
        profiles = s["profiles"] if stufe2 or stufe3 or s["id"] == "S08" else s["profiles"][:1]
        if stufe3:
            layouts = s.get("layouts_stage3", s["layouts"])
        elif stufe2:
            layouts = s["layouts"]
        else:
            layouts = ["straight"]
        if layouts_filter is not None:
            layouts = [name for name in layouts if name in layouts_filter]
        placements = ("original", "swapped_D0_D1") if (stufe2 or stufe3) and s["id"] in ("S01", "S01b", "S08") else ("original",)
        for case_index, case in enumerate(s.get("cases", [s])):
            variants = [(n, build, {}) for n, build in case["variants"].items()]
            for index, ab in enumerate(case.get("ablations", s.get("ablations", []))):
                variants.append((ab.get("name", "control_%d" % index),
                                 case["variants"][ab["base"]], ab["remove"]))
            for layout_name in layouts:
                for placement in placements:
                    layout = layout_fuer(catalog, layout_name, s["id"])
                    if placement != "original":
                        layout["slots"]["D0"], layout["slots"]["D1"] = layout["slots"]["D1"], layout["slots"]["D0"]
                    for profile in profiles:
                        for variant, build, remove in variants:
                            for seed in seeds:
                                yield {"scenario": s["id"], "case": case_index, "variant": variant,
                                       "build": copy.deepcopy(build), "remove": copy.deepcopy(remove),
                                       "profile_name": profile, "profile": copy.deepcopy(catalog["enemy_profiles"][profile]),
                                       "layout_name": layout_name, "permutation": placement,
                                       "layout": copy.deepcopy(layout), "seed": seed,
                                       "comparison": s["comparison"], "recipe": s.get("recipe", ""),
                                       "ingredients": s.get("ingredients", []), "stufe2": stufe2,
                                       "stage": 3 if stufe3 else 2 if stufe2 else 1,
                                       "case_label": case.get("damage_tower", "")}
