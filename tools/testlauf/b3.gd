extends Node
## B3-Fixtures: echte Kampfmethoden, feste Wege und manuelle 60-Hz-Schritte.

const MeasuredTower := preload("res://tools/testlauf/b3_tower.gd")


class MeasuredGame:
	extends "res://scripts/game/game.gd"
	var escaped_hp := 0.0
	var escaped_count := 0
	var spawned_count := 0
	var spawned_hp := 0.0
	var stationary := false
	func _refresh_hud() -> void:
		pass
	# Profilwerte sind endgültige Versuchswerte, keine Rohwerte einer Schwierigkeitsstufe.
	func _apply_enemy_difficulty(_e: Enemy, _group: Dictionary) -> void:
		pass
	func _apply_ascension(_e: Enemy) -> void:
		pass
	func _spawn_enemy(group: Dictionary, lane := -1) -> void:
		var before := enemies.size()
		super(group, lane)
		for e in enemies.slice(before):
			spawned_count += 1
			spawned_hp += e.max_hp
			e.set_meta("b3_spawn", spawned_count)
			if stationary:
				e.pos = Board3D.cell_center(Vector2i(28, 20))
	func on_enemy_leaked(e: Enemy) -> void:
		escaped_hp += maxf(e.hp, 0.0)
		escaped_count += 1
		super(e)


func _ready() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var p := a.trim_prefix("--").split("=", true, 1)
		if p.size() == 2:
			args[p[0]] = p[1]
	var spec: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(str(args.spec)))
	Sfx.audible = false
	var probe := {}
	if str(spec.scenario) == "S06":
		var probe_spec: Dictionary = spec.duplicate(true)
		probe_spec.stationary_probe = true
		probe_spec.profile_name = "stationary_30s"
		probe_spec.profile = {"enemy": "rockmen", "count": 1, "interval": 1.0, "hp": 1000000000.0,
			"speed": 0.0, "armor": 0.0, "armor_type": "fortified", "spell_factor": 1.0, "bounty": 0}
		probe = await _run(probe_spec)
	var result: Dictionary = await _run(spec)
	if not probe.is_empty():
		result.rate_probe = probe
		for error in probe.validation_errors:
			result.validation_errors.append("Ratenprobe: " + str(error))
	print("ERGEBNIS ", JSON.stringify(result))
	for error in result.validation_errors:
		printerr("FAIL ", error)
	get_tree().quit(0 if result.validation_errors.is_empty() else 1)


func _create_game(spec: Dictionary) -> MeasuredGame:
	Session.skip_setup = true
	Session.difficulty = 1
	Session.score_mode = false
	Session.rogue = false
	Session.coop = {}
	Session.load_state = {}
	Session.auto_wave = {}
	Session.speed = 1.0
	Session.game_kind = "gemtd"
	seed(int(spec.seed))
	var layout: Dictionary = spec.layout
	var points: Array = layout.path
	var map_id := "b3_" + str(spec.layout_name)
	Session.map_override = MapData.from_dict({"format": 2, "id": map_id,
		"width": int(layout["size"][0]), "height": int(layout["size"][1]),
		"spawn": points[0], "goal": points[-1], "checkpoints": points.slice(1, points.size() - 1),
		"lives": 1000000, "start_gold": 0, "variance": {"random_rocks": 0}, "marker_radius": 0})
	var g := MeasuredGame.new()
	g.process_mode = Node.PROCESS_MODE_DISABLED
	g.stationary = bool(spec.get("stationary_probe", false))
	add_child(g)
	g.rng.seed = int(spec.seed)
	return g


func _place_towers(g: MeasuredGame, spec: Dictionary) -> Dictionary:
	var layout: Dictionary = spec.layout
	var towers := {}
	for xy in layout.get("rocks", []):
		var anchor := Vector2i(int(xy[0]), int(xy[1]))
		g.rocks[anchor] = true
		g._occupy(anchor, true, true)
	for slot in layout.slots:
		var xy: Array = layout.slots[slot]
		var anchor := Vector2i(int(xy[0]), int(xy[1]))
		if not spec.build.has(slot):
			g.rocks[anchor] = true
			g._occupy(anchor, true, true)
			continue
		var parts: PackedStringArray = str(spec.build[slot]).split(":")
		var t := MeasuredTower.new()
		t.is_new = false
		g.board.add_child(t)
		t.setup(g, anchor, parts[0], int(parts[1]))
		t.stats = t.stats.duplicate(true)
		var removed: Array = spec.get("remove", {}).get(slot, [])
		t.stats.abilities = (t.stats.get("abilities", []) as Array).filter(func(a): return not str(a.type) in removed)
		t._lv = {}
		t.set_ep(0.0)
		t.cooldown_left = 0.0
		g._register(t)
		towers[slot] = t
	return towers


func _validate_path(g: MeasuredGame, layout: Dictionary, errors: Array) -> void:
	var points: Array = layout.path
	var expected_cells := 1
	var expected_way: Array = layout.get("weg", [])
	if not expected_way.is_empty():
		expected_cells = expected_way.size()
	else:
		for i in range(1, points.size()):
			expected_cells += int(absf(float(points[i][0]) - float(points[i - 1][0])) + absf(float(points[i][1]) - float(points[i - 1][1])))
	if g.ground_path.size() != expected_cells:
		errors.append("Weg weicht vom festgelegten Rasterpfad ab")
	elif not expected_way.is_empty():
		for i in expected_way.size():
			var xy: Array = expected_way[i]
			if g.ground_path[i] != Board3D.cell_center(Vector2i(int(xy[0]), int(xy[1]))):
				errors.append("Maze-Weg weicht an Feld %d von der vollständigen Vorlage ab" % i)
				break
	for xy in points:
		if not g.ground_path.has(Board3D.cell_center(Vector2i(int(xy[0]), int(xy[1])))):
			errors.append("Wegpunkt fehlt im tatsächlichen Pfad")


func _validate_auras(spec: Dictionary, towers: Dictionary, errors: Array) -> void:
	if str(spec.scenario) == "S05":
		var expected := 0.2
		if spec.remove.has("S0"):
			expected = 0.0 if spec.remove.has("S1") else 0.15
		for slot in ["D0", "D1", "D2"]:
			if not is_equal_approx(towers[slot].speed_bonus, expected):
				errors.append("Aura-Maximum stimmt nicht: " + slot)
	if str(spec.scenario) == "S06":
		var speed_expected := 0.0 if spec.remove.get("S0", []).has("speed_aura") else 0.2
		var damage_expected := 0.0 if spec.remove.get("S1", []).has("damage_aura") else 0.3
		for slot in ["D0", "D1"]:
			if not is_equal_approx(towers[slot].speed_bonus, speed_expected) or not is_equal_approx(towers[slot].damage_bonus, damage_expected):
				errors.append("Empfänger-Aurawerte stimmen nicht: " + slot)


func _measure_towers(g: MeasuredGame, spec: Dictionary, towers: Dictionary,
		live_in_range: Dictionary, has_target: Dictionary, errors: Array) -> Dictionary:
	var measured := {}
	for slot in towers:
		var t = towers[slot]
		var path_in_range := 0
		for p in g.ground_path:
			if p.distance_to(t.pos) <= t.range_cells():
				path_in_range += 1
		measured[slot] = {"tower": str(spec.build[slot]), "damage": t.total_damage, "attacks": t.attacks,
			"target_seconds": float(live_in_range.get(slot, 0.0)), "has_target_seconds": float(has_target.get(slot, 0.0)),
			"speed_bonus": t.speed_bonus, "damage_bonus": t.damage_bonus, "cooldown": t.cooldown(),
			"nominal_rate_ratio": (1.0 + t.damage_bonus) * float(t.stats.get("cooldown", 1.0)) / t.cooldown(),
			"position_world": [t.pos.x, t.pos.y], "level": t.lvl,
			"range_world": t.range_cells(), "ground_path_cells_in_range": path_in_range}
		measured[slot].merge(t.measurement())
		if t.total_damage > 0.0 and t.hit_metric_supported() and t.positive_hit_contacts == 0:
			errors.append("Schaden ohne beobachteten positiven Treffer: " + slot)
		if str(spec.scenario) == "S01b" and not t.hit_metric_supported():
			errors.append("Nicht unterstützter Schadenspfad für AoE-Zählung: " + slot)
		if str(spec.scenario) == "S01b":
			if t.off_cycle_hit_contacts != 0:
				errors.append("Treffer außerhalb eines unmittelbaren Schusszyklus: " + slot)
			var limit := int(spec.profile.count)
			if t.tower_id == "topaz":
				limit = mini(limit, int(t.ability("multishot").targets))
			for count in t.damaged_targets_per_cycle:
				if int(count) > limit:
					errors.append("Mehr getroffene Ziele als mechanisch möglich: " + slot)
					break
		if t.lvl != 0:
			errors.append("Kampfprogression war nicht eingefroren")
	return measured


func _run(spec: Dictionary) -> Dictionary:
	var stationary := bool(spec.get("stationary_probe", false))
	var layout: Dictionary = spec.layout
	var map_id := "b3_" + str(spec.layout_name)
	var g := _create_game(spec)
	var towers := _place_towers(g, spec)
	g._update_paths()
	g._update_auras()
	var errors: Array = []
	_validate_path(g, layout, errors)
	_validate_auras(spec, towers, errors)
	var group: Dictionary = spec.profile.duplicate(true)
	g.waves = [{"groups": [group]}]
	g.wave_index = 0
	g._start_wave()
	var elapsed := 0.0
	var live_in_range := {}
	var has_target := {}
	var slow_seconds := 0.0
	var armor_seconds := 0.0
	var min_armor := float(group.get("armor", 0.0))
	var duration := 30.0 if stationary else 120.0
	const DT := 1.0 / 60.0
	var ticks := 0
	while elapsed < duration and (not g.spawn_queue.is_empty() or not g.enemies.is_empty()):
		g.spawn_timer = g.systems.waves.drain(g.spawn_queue, g.spawn_timer, DT, g._spawn_new,
			func(v): return float(v.get("interval", 1.0)))
		# Alle Eintritte vor dem ersten Towerangriff dieses Takts beobachten.
		for slot in towers:
			towers[slot].sample_entries(g.enemies, elapsed)
		for slot in towers:
			var t: Tower = towers[slot]
			var covered := false
			for e in g.enemies:
				if not e.dead and t.can_target(e) and t.in_range(e):
					live_in_range[slot] = float(live_in_range.get(slot, 0.0)) + DT
					covered = true
			if covered:
				has_target[slot] = float(has_target.get(slot, 0.0)) + DT
			t._process(DT)
		for e in g.enemies.duplicate():
			if e.dead:
				continue
			min_armor = minf(min_armor, e.effective_armor())
			if e.armor_reduction_time > 0.0:
				armor_seconds += DT
			if e.slow_time > 0.0:
				slow_seconds += DT
				if str(spec.scenario) == "S08" and e.slowed_speed() < minf(e.speed, 1.72) - 0.00001:
					errors.append("Slow unterschreitet Mindestgeschwindigkeit")
			e._process(DT)
		elapsed += DT
		ticks += 1
		if ticks % 120 == 0:
			await get_tree().process_frame
	var timed_out := not stationary and (not g.spawn_queue.is_empty() or not g.enemies.is_empty())
	var measured := _measure_towers(g, spec, towers, live_in_range, has_target, errors)
	var damage := 0.0
	for slot in towers:
		damage += towers[slot].total_damage
	var remaining_hp := 0.0
	for e in g.enemies:
		if not e.dead:
			remaining_hp += maxf(e.hp, 0.0)
	var hp_expected := float(group.hp) * int(group.count)
	if not timed_out and absf(damage + g.escaped_hp + remaining_hp - hp_expected) > 0.01:
		errors.append("HP-Erhaltung verletzt")
	if not is_equal_approx(g.spawned_hp, hp_expected) or g.spawned_count != int(group.count):
		errors.append("Spawn-Profil stimmt nicht")
	if stationary and (g.enemies.size() != 1 or g.escaped_count != 0 or elapsed < 30.0 or damage <= 0.0):
		errors.append("Ratenprobe benötigt ein lebendes Ziel ohne Kills und ein vollständiges Messfenster")
	if str(spec.scenario) == "S04" and str(spec.variant) == "ingredients":
		if towers.I0.attacks != 0 or towers.I1.attacks != 0:
			errors.append("Amethyst darf keine Bodengegner angreifen")
	var result := {"modus": "gemtd", "stufe": 0, "seed": int(spec.seed), "schwierigkeit": "fixture", "aufstieg": 0,
		"tempo": 1, "tickrate": 60, "godot": Engine.get_version_info().string, "karte": map_id,
		"beendet": not timed_out, "sieg": not stationary and not timed_out and g.escaped_count == 0, "welle": 1, "wellen": 1,
		"leben": 1000000 - g.escaped_count, "leben_start": 1000000, "verluste": [g.escaped_count],
		"b3": true, "scenario": spec.scenario, "case": spec.case, "profile": spec.profile_name, "enemy_profile": group,
		"variant": spec.variant, "layout_name": spec.layout_name, "permutation": spec.permutation,
		"fixture_stage": int(spec.get("stage", 1)), "case_label": spec.get("case_label", ""),
		"comparison": spec.comparison, "recipe": spec.recipe, "ingredients": spec.ingredients,
		"build": spec.build, "remove": spec.remove, "layout": layout, "hp_total": hp_expected,
		"path_world": Array(g.ground_path).map(func(p): return [p.x, p.y]),
		"path_cells": g.ground_path.size(), "path_matches_expected": errors.filter(func(e): return "Weg" in str(e)).is_empty(),
		"leaks": g.escaped_count, "leak_hp": g.escaped_hp, "remaining_hp": remaining_hp, "damage": damage, "towers": measured,
		"hp_spawned": g.spawned_hp, "spawned": g.spawned_count, "idle_speed_factor": g.idle_speed_factor(),
		"slow_target_seconds": slow_seconds, "armor_reduction_target_seconds": armor_seconds,
		"min_effective_armor": min_armor, "sim_seconds": elapsed, "stationary_probe": stationary, "validation_errors": errors}
	g.queue_free()
	await get_tree().process_frame
	return result
