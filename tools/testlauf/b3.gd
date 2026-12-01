extends Node
## B3: echte GemTD-Kampfmethoden, festes Brett und manuelle 60-Hz-Schritte.
## Aufruf über tools/b3_szenarien.py; zunächst S01/S02/S05/S08, nur Gerade.

class MeasuredTower:
	extends Tower
	var attacks := 0
	func _attack(e) -> void:
		attacks += 1
		super(e)


class MeasuredGame:
	extends "res://scripts/game/game.gd"
	var escaped_hp := 0.0
	var escaped_count := 0
	var spawned_count := 0
	var spawned_hp := 0.0
	func _refresh_hud() -> void:
		pass
	# Die Profilwerte sind bereits die endgültigen Versuchswerte, keine Rohwerte
	# einer regulären Schwierigkeitsstufe. Produktionstreffer/Rüstung bleiben unverändert.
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
	Session.map_override = MapData.from_dict({"format": 2, "id": "b3_straight", "width": 80, "height": 64,
		"spawn": points[0], "goal": points[-1], "checkpoints": [], "lives": 1000000, "start_gold": 0,
		"variance": {"random_rocks": 0}, "marker_radius": 0})
	var g := MeasuredGame.new()
	# Keine Hintergrundsimulation, Kamerafahrten oder renderabhängigen Zufallsaufrufe.
	g.process_mode = Node.PROCESS_MODE_DISABLED
	add_child(g)
	g.rng.seed = int(spec.seed)
	var towers := {}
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
		# Instanzkopie: weder Database noch die exportierten Daten verändern.
		t.stats = t.stats.duplicate(true)
		var removed: Array = spec.get("remove", {}).get(slot, [])
		t.stats.abilities = (t.stats.get("abilities", []) as Array).filter(func(a): return not str(a.type) in removed)
		t._lv = {}
		t.set_ep(0.0)
		t.cooldown_left = 0.0
		g._register(t)
		towers[slot] = t
	g._update_paths()
	g._update_auras()
	var aura_initial := {}
	for slot in towers:
		aura_initial[slot] = towers[slot].speed_bonus
	var errors: Array = []
	if str(spec.scenario) == "S05":
		var expected := 0.2
		if spec.remove.has("S0"):
			expected = 0.0 if spec.remove.has("S1") else 0.15
		for slot in ["D0", "D1", "D2"]:
			if not is_equal_approx(towers[slot].speed_bonus, expected):
				errors.append("Aura-Maximum stimmt nicht: " + slot)
	var group: Dictionary = spec.profile.duplicate(true)
	g.waves = [{"groups": [group]}]
	g.wave_index = 0
	g._start_wave()
	var elapsed := 0.0
	var live_in_range := {}
	var slow_seconds := 0.0
	const DT := 1.0 / 60.0
	var ticks := 0
	while elapsed < 120.0 and (not g.spawn_queue.is_empty() or not g.enemies.is_empty()):
		# Produktions-Spawnplanung ohne automatisches Partieende/Profil-Schreiben.
		g.spawn_timer = g.systems.waves.drain(g.spawn_queue, g.spawn_timer, DT, g._spawn_new,
			func(v): return float(v.get("interval", 1.0)))
		for slot in towers:
			var t: Tower = towers[slot]
			for e in g.enemies:
				if not e.dead and t.can_target(e) and t.in_range(e):
					live_in_range[slot] = float(live_in_range.get(slot, 0.0)) + DT
			t._process(DT)
		for e in g.enemies.duplicate():
			if e.dead:
				continue
			if e.slow_time > 0.0:
				slow_seconds += DT
				if str(spec.scenario) == "S08" and e.slowed_speed() < minf(e.speed, 1.72) - 0.00001:
					errors.append("Slow unterschreitet Mindestgeschwindigkeit")
			e._process(DT)
		elapsed += DT
		ticks += 1
		if ticks % 120 == 0:
			await get_tree().process_frame
	var timed_out := not g.spawn_queue.is_empty() or not g.enemies.is_empty()
	var damage := 0.0
	var measured := {}
	for slot in towers:
		var t = towers[slot]
		damage += t.total_damage
		measured[slot] = {"tower": str(spec.build[slot]), "damage": t.total_damage, "attacks": t.attacks,
			"target_seconds": float(live_in_range.get(slot, 0.0)), "speed_bonus": aura_initial[slot], "level": t.lvl}
		if t.lvl != 0:
			errors.append("Kampfprogression war nicht eingefroren")
	var hp_expected := float(group.hp) * int(group.count)
	if not timed_out and absf(damage + g.escaped_hp - hp_expected) > 0.01:
		errors.append("HP-Erhaltung verletzt")
	if not is_equal_approx(g.spawned_hp, hp_expected) or g.spawned_count != int(group.count):
		errors.append("Spawn-Profil stimmt nicht")
	var result := {"modus": "gemtd", "stufe": 0, "seed": int(spec.seed), "schwierigkeit": "fixture", "aufstieg": 0,
		"tempo": 1, "tickrate": 60, "godot": Engine.get_version_info().string, "karte": "b3_straight",
		"beendet": not timed_out, "sieg": not timed_out and g.escaped_count == 0, "welle": 1, "wellen": 1,
		"leben": 1000000 - g.escaped_count, "leben_start": 1000000, "verluste": [g.escaped_count],
		"b3": true, "scenario": spec.scenario, "case": spec.case, "profile": spec.profile_name, "variant": spec.variant,
		"build": spec.build, "remove": spec.remove, "layout": layout, "hp_total": hp_expected,
		"leaks": g.escaped_count, "leak_hp": g.escaped_hp, "damage": damage, "towers": measured,
		"hp_spawned": g.spawned_hp, "spawned": g.spawned_count, "idle_speed_factor": g.idle_speed_factor(),
		"slow_target_seconds": slow_seconds, "sim_seconds": elapsed, "validation_errors": errors}
	print("ERGEBNIS ", JSON.stringify(result))
	for error in errors:
		printerr("FAIL ", error)
	g.queue_free()
	await get_tree().process_frame
	get_tree().quit(0 if errors.is_empty() else 1)
