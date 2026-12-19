class_name HdGame
extends Node3D
## Bollwerk (Arbeitstitel), Hero-Defense-Modus "heroes" (Design: /mnt/project-files/docs/hero-defense/,
## Abschnitte 2, 5a, 6, 13, 15): Feste in der Mitte, 4 Straßen (bei 1–3 Spielern 2) mit je Vorwerk und
## Innentor, 10 Wellen Sumpfvolk mit ausweichbaren Fähigkeiten (Warnflächen), Boss in Welle 10.
## Wirtschaft (Gold, Holz, Shop, Rezepte, Inventar) in HdShop, Straßen in HdRoad.
## Steuerung WASD (Laufen, Maus zielt, Linksklick Angriff) oder Maus (Rechtsklick laufen/angreifen,
## Q W E R mit Zielvorschau), Leertaste Ausweichen. Alle Werte in data/heroes.json.
## Ablauf: setup → play → over. Logik läuft in step(dt), damit Tests und Bilder sie ohne Eingabe treiben.

signal changed
var imprints: Array = []
var event_arena: HdEventArena
var _enemy_cells := {}
var _spatial_ready := false
var _previous_accumulation := true
var arena_layout: HdArena
var persist_settings := true
var lane_ids: Array = []
var imprint_choices: Array = []
var imprint_pending: Dictionary = {}  ## Spieler → drei eigene Prägungen; Pause bis alle gewählt haben.
var imprint_claimed: Array[int] = []
var _imprint_was_paused := false
signal message(text: String)
signal floated(pos: Vector3, text: String, color: Color)
signal ended(victory: bool)

const DATA := "res://data/heroes.json"
const HEROES := "res://data/heroes_helden.json"
const SETTINGS := "user://heroes.cfg"
## Tasten der Fähigkeiten 1–4 je Steuerung (WASD belegt W, deshalb dort Q E F R).
const KEYS := {"wasd": [KEY_Q, KEY_E, KEY_F, KEY_R], "maus": [KEY_Q, KEY_W, KEY_E, KEY_R]}

## Gemeinsame Spielsysteme des Modus (scripts/systems/, data/modes.json → systems), angelegt in _init.
var systems := {}
var cfg: Dictionary = {}
var district := ""  ## Bezirk am Rand, leer = arena.district aus data/heroes.json (Screenshots setzen ihn direkt)
var hero_defs: Dictionary = {}  ## id → Held (data/heroes_helden.json)
var hero_list: Array = []       ## ids in Anzeige-Reihenfolge
var gadget_defs: Dictionary = {}  ## Zix' Baukasten
var hero_id := "torvik"         ## gewählter Held (user://heroes.cfg)
var zix_kit: Array = []         ## Zix: 3 Gebäude auf Q W E
var force_final_boss := ""     ## Optionaler fester Endboss für Tests/Vorschauen.
var final_boss_id := ""        ## Einmal gewählte Variante; Ansage und Spawn bleiben identisch.
var force_hero := ""            ## Tests/Bilder/Sim: diesen Helden statt der gespeicherten Wahl
var ability_defs: Dictionary = {}
var enemy_defs: Dictionary = {}

var state := "setup"
var paused := false
var difficulty := 1
var wave := 0
var wave_time := 0.0
var play_time := 0.0
var lives := 20
var max_lives := 20
var kills := 0
var leaks := 0
var enemies: Array = []
var buildings: Array = []
var spawn_queue: Array = []     ## {t, id}
var projectiles: Array = []     ## {pos, dir, speed, left, width, dmg, node, from_hero, slow, slow_time}
var pools: Array = []           ## {pos, r, dps, until, tele}
var obstacles: Array = []       ## [Vector3, Radius]
var wave_log: Array = []
var debug := false
var bot := false                ## Tests/Bilder: keine Eingabe lesen
var control := "wasd"           ## wasd | maus
var quickcast := false          ## Maus-Modus: Q W E R sofort statt Zielvorschau
var result_news: Dictionary = {}

var roads: Array = []           ## HdRoad, alle aktiven Straßen (Spielerzahl, Einstellung)
var players := 1                ## Etappe 2a: Einzelspieler; bestimmt Straßen und Gegnerleben (players)
var road_choice := 0            ## 0 = nach Spielerzahl, 4 = alle acht Straßen (Einstellung)
var fortress_pos := Vector3.ZERO
var stones: Array = []          ## Teleport-Steine {pos, to, road}
var _road_surfaces := {}        ## Gemeinsame Lane-Segmente nur einmal zeichnen.
var _portal_fx: Array = []      ## Aktive Spawn-Portale: {road, node, pos, surge} für den Plasma-Wirbel.
var shop: HdShop
var _road_root: Node3D
var _tp_cd := 0.0
var tp_hold := 0.0              ## so lange steht der Held schon auf tp_stone
var tp_stone: Dictionary = {}
## Erste aktive Straße (Tests und Etappe-1-Aufrufe ohne Straßenangabe).
var road_len: float:
	get:
		return roads[0].length

var hero: HdHero
var fx: HdFx
var health_orbs
var camera: Camera3D
var hud  ## HdHud
var cam_dist := 24.0
var cam_follow := true
var cam_pos := Vector3.ZERO
var preview_slot := -1
var _preview: HdTelegraph
var _wave_kills := 0
var _wave_leaks := 0
var _wave_damage0 := 0.0
var rng := RandomNumberGenerator.new()
## Etappe 3: Sonderzonen (HdZones), Ereignisse (HdEvents), Fraktionen, Elite-Eigenschaften, Bosse
var zones: HdZones
var exploration: HdExploration
var events: HdEvents
var wave_limit := 0             ## Tests/Sim: Lauf nach dieser Welle beenden (0 = alle)
var blasts: Array = []          ## Warnflächen ohne Gegner (Glut-Todesexplosion, Prüfung): {tele, t, windup, dmg, on_hit}
var boss_road: HdRoad           ## Straße des nächsten Kriegsherrn (wird boss_warn Sekunden vorher angesagt)
var boss_warned := false
var rest_given := false         ## Rast nach dem Kriegsherrn schon gewährt
var perma: Dictionary = {}      ## dauerhafte Werte dieses Runs (Arena-Siege)
var blessing: Dictionary = {}   ## Schrein-Segen {stats, until}
var blood_wave := 0             ## Blutmond liegt auf dieser Welle
var _fly_roads: Dictionary = {} ## Straße → gerade Fluglinie
var _boss_marker: Node3D
## Ereignisse alle 5 Minuten (System timed_events) und Endgebiet (System challenges, HdFinal)
var event_buffs: Array = []     ## Werte auf Zeit aus Ereignissen {name, stats, until}
var event_mods: Array = []      ## Gegner-/Gold-/EP-Faktoren auf Zeit {name, foes, gold, xp, until}
var _party_reward := false
var _script_actions: Array = []
var coop: HdCoop
var _coop_info := {}
var day_cycle: DayCycle
var _previous_skin := UiTheme.ARCADE
var final: HdFinal


func system_mode() -> String:
	return "heroes"


func _init() -> void:
	SystemHost.attach(self, "heroes")


func _ready() -> void:
	_coop_info = Session.coop.duplicate(true)
	Session.coop = {}
	if not _coop_info.is_empty():
		players = _coop_info.get("names", []).size()
	_previous_accumulation = Input.use_accumulated_input
	Input.use_accumulated_input = false
	_previous_skin = UiTheme.skin
	UiTheme.use_skin(UiTheme.BOLLWERK)
	cfg = Database.load_json(DATA)
	HdBossCatalog.install(cfg)
	var hd: Dictionary = Database.load_json(HEROES)
	for h in hd.heroes:
		hero_defs[str(h.id)] = h
		hero_list.append(str(h.id))
	gadget_defs = hd.get("gadgets", {})
	for k in cfg.abilities:
		ability_defs[k] = cfg.abilities[k]
	for e in cfg.enemies:
		enemy_defs[str(e.id)] = e
	rng.randomize()
	_load_settings()
	if hero_defs.has(force_hero):
		hero_id = force_hero
	var f: Array = cfg.arena.fortress
	fortress_pos = Vector3(float(f[0]), 0, float(f[1]))
	arena_layout = HdArena.new(self)
	_build_world()
	health_orbs = load("res://scripts/heroes/hd_health_orbs.gd").new()
	health_orbs.setup(self)
	_build_roads()
	shop = HdShop.new(self)
	zones = HdZones.new(self)
	zones.add_stones()
	event_arena = HdEventArena.new(self)
	events = HdEvents.new(self)
	final = HdFinal.new(self)
	exploration = HdExploration.new()
	exploration.setup(self)
	var atmosphere := HdAtmosphere.new()
	atmosphere.name = "Atmosphere"
	add_child(atmosphere)
	hero.set_bonus(shop.bonus())
	hud = load("res://scripts/heroes/hd_hud.gd").new()
	hud.game = self
	add_child(hud)
	if not _coop_info.is_empty():
		coop = HdCoop.new()
		add_child(coop)
		coop.setup(self, _coop_info)
	if (Session.skip_setup or Session.quick_restart) and (coop == null or coop.host):
		Session.quick_restart = false
		start(clampi(Session.difficulty, 0, cfg.difficulties.size() - 1))
	else:
		hud.show_setup()


func _exit_tree() -> void:
	if coop:
		Net.set_status({"in_game":false})
		if coop.host:
			Net.end_coop()
	if Net.game == self:
		Net.game = null
	Input.use_accumulated_input = _previous_accumulation
	UiTheme.use_skin(_previous_skin)
	Engine.time_scale = 1.0


func _load_settings() -> void:
	var c := ConfigFile.new()
	if c.load(SETTINGS) == OK:
		control = str(c.get_value("steuerung", "modus", "wasd"))
		quickcast = bool(c.get_value("steuerung", "schnellzauber", false))
		road_choice = int(c.get_value("spiel", "strassen", 0))
		lane_ids = Array(c.get_value("spiel", "lanes", []))
		HdTelegraph.palette = int(c.get_value("warnflaechen", "farbe", 0))
		HdTelegraph.outline = int(c.get_value("warnflaechen", "umriss", 0))
		hero_id = str(c.get_value("held", "id", hero_id))
		zix_kit = Array(c.get_value("held", "zix_kit", []))
	if not KEYS.has(control):
		control = "wasd"
	if not hero_defs.has(hero_id):
		hero_id = str(hero_list[0])
	_check_kit()


func save_settings() -> void:
	if not persist_settings:
		return
	var c := ConfigFile.new()
	c.set_value("steuerung", "modus", control)
	c.set_value("steuerung", "schnellzauber", quickcast)
	c.set_value("spiel", "strassen", road_choice)
	c.set_value("spiel", "lanes", lane_ids)
	c.set_value("warnflaechen", "farbe", HdTelegraph.palette)
	c.set_value("warnflaechen", "umriss", HdTelegraph.outline)
	c.set_value("held", "id", hero_id)
	c.set_value("held", "zix_kit", zix_kit)
	c.save(SETTINGS)


## Zix' Auswahl gültig halten: 3 verschiedene bekannte Gebäude, sonst die Vorgabe aus den Daten.
func _check_kit() -> void:
	var ok: Array = []
	for g in zix_kit:
		if gadget_defs.has(str(g)) and not ok.has(str(g)):
			ok.append(str(g))
	if ok.size() != 3 and hero_defs.has("zix"):
		ok = Array(hero_defs.zix.get("default_kit", []))
	zix_kit = ok


## Helden wechseln (Startfenster, Tests). Der alte Held verschwindet, der neue steht am Start.
func set_hero(id: String) -> void:
	if coop and not coop.host and not coop.applying:
		coop.command({"kind":"hero", "id":id})
	if not hero_defs.has(id):
		return
	hero_id = id
	if hero:
		hero.free_kit()
		hero.queue_free()
	hero = HdHero.create(hero_defs[id])
	hero.setup(self, hero_defs[id])
	hero.position = hero_spawn()
	add_child(hero)
	if shop:
		hero.set_bonus(shop.bonus())
	if coop and not coop.executing and not coop.applying and coop.context_depth == 0:
		coop.slots[0 if coop.host else coop.player].hero = hero


## Zix' Baukasten ändern (nur zwischen den Wellen bzw. im Startfenster).
func set_zix_kit(kit: Array) -> bool:
	if not can_change_kit():
		return false
	zix_kit = kit.duplicate()
	_check_kit()
	save_settings()
	if hero and hero.has_method("kit_changed"):
		hero.kit_changed()
	return true


func can_change_kit() -> bool:
	return state == "setup" or (spawn_queue.is_empty() and enemies.is_empty())


func diff() -> Dictionary:
	return systems.difficulty.current()


## Zeile der Spielerzahl-Tabelle (Design Abschnitt 12): Straßen, Gegnerleben, Gold je Kill.
func scaling() -> Dictionary:
	for row in cfg.players:
		if players <= int(row.max):
			return row
	return cfg.players[-1]


func active_road_ids() -> Array:
	var available: Array = cfg.arena.roads.map(func(r): return str(r.id))
	var selected := lane_ids.filter(func(id): return available.has(id))
	if not selected.is_empty():
		return selected
	if road_choice >= 4:
		var all: Array = []
		for rd in cfg.arena.roads:
			all.append(str(rd.id))
		return all
	return scaling().roads


func key_name(slot: int) -> String:
	return OS.get_keycode_string(KEYS[control][slot])


func set_lane_enabled(id: String, enabled: bool) -> bool:
	if state != "setup" or not cfg.arena.roads.any(func(r): return str(r.id) == id):
		return false
	var selected := active_road_ids().duplicate()
	if enabled and not selected.has(id):
		selected.append(id)
	elif not enabled:
		selected.erase(id)
	if selected.is_empty():
		return false
	lane_ids = selected
	_build_roads()
	save_settings()
	return true


# ---------------------------------------------------------------- Straßen

## Aktive Straßen mit Torwerken und Teleport-Steinen bauen (neu bei geänderter Einstellung).
func _build_roads() -> void:
	if _road_root:
		for bl in buildings:
			if bl.road != null:
				bl.queue_free()
		buildings = buildings.filter(func(x): return x.road == null)
		_road_root.queue_free()
	_road_root = Node3D.new()
	add_child(_road_root)
	roads.clear()
	stones.clear()
	_road_surfaces.clear()
	_portal_fx.clear()
	var fast := {}
	for gd in cfg.arena.gates:
		fast[str(gd.kind)] = float(gd.get("fast", 1.0))
	var ids := active_road_ids()
	var rw := float(cfg.arena.road_width)
	var detailed_roads: Array = []
	for rd in cfg.arena.roads:
		detailed_roads.append(HdRoad.new(rd,fast))
	# Gemeinsames Pflaster wird zuerst von einer aktiven Lane gezeichnet.
	for active in [true,false]:
		for r: HdRoad in detailed_roads:
			if ids.has(r.id)==active:_draw_road(r,active)
	for r: HdRoad in detailed_roads:
		var on := ids.has(r.id)
		if not on:
			continue
		roads.append(r)
		for gd in cfg.arena.gates:
			var bl := HdBuilding.new()
			bl.setup(self, gd, r)
			add_child(bl)
			buildings.append(bl)
			r.gates.append(bl)
		# Ein Rückstein direkt neben dem ersten Turm jeder Lane; getrennte Heimsteine auch bei gemeinsamen Wegen.
		var tp: Dictionary = cfg.arena.teleport
		var first_gate: HdBuilding = r.gates[0]
		for gate: HdBuilding in r.gates:
			if float(gate.def.at) < float(first_gate.def.at):
				first_gate = gate
		var vs: float = r.length * float(first_gate.def.at)
		var off := rw * 0.5 + float(tp.offset)
		var home: Vector3 = fortress_pos + (r.points[0] - fortress_pos).normalized() * 12.0
		var out := r.point(vs + 4.0)
		var back := r.point(vs) + r.side(vs) * float(first_gate.def.get("side", 1)) * r.gate_side * off
		stones.append({"pos": home, "to": out, "road": r, "out": true})
		stones.append({"pos": back, "to": hero_spawn(), "road": r, "out": false})
		for st in [home, back]:
			var shrine := HdGothic.waystone(UiTheme.PURPLE_LIGHT)
			shrine.position = st
			# Der Bogen steht quer zum Weg von der Feste, man läuft hindurch auf die Scheibe.
			shrine.rotation.y = atan2(st.x - fortress_pos.x, st.z - fortress_pos.z)
			_road_root.add_child(shrine)
	HdRoadDetails.build(_road_root, detailed_roads, rw, fortress_pos, HdTerrain.plaza_radius(self) if str(cfg.arena.get("theme",""))=="cathedral" else 0.0, get_meta("lane_paving_outlines", []))
	var service_paths: Array = []
	for building: HdBuilding in buildings:
		if building.road != null:
			var route: Vector3 = building.road.point(building.road.length*float(building.def.at))
			service_paths.append([route,building.position])
	preload("res://scripts/map/ground_wear.gd").add_paths(_road_root,service_paths,1.3,"heroes")
	_fly_roads.clear()
	if zones:
		zones.add_stones()


func _draw_road_surface(r: HdRoad, on: bool) -> void:
	var rw := float(cfg.arena.road_width)
	var road_mat: Material = HdCathedral.path_material(on) if str(cfg.arena.get("theme", "")) == "cathedral" else HdDev.mat(Color("8a7356") if on else Color("5d5546"))
	var paving := SurfaceTool.new()
	paving.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cap := CylinderMesh.new()
	cap.top_radius=rw*.5
	cap.bottom_radius=rw*.5
	cap.height=.01
	cap.radial_segments=20
	var count := 0
	for i in r.points.size() - 1:
		var a: Vector3 = r.points[i]
		var c: Vector3 = r.points[i + 1]
		var key := hash([a, c])
		if _road_surfaces.has(key):
			continue
		var sm := PlaneMesh.new()
		sm.size = Vector2(rw, a.distance_to(c))
		paving.append_from(sm,0,Transform3D(Basis(Vector3.UP,atan2(c.x-a.x,c.z-a.z)),(a+c)*.5+Vector3.UP*.005))
		paving.append_from(cap,0,Transform3D(Basis.IDENTITY,a+Vector3.UP*.006))
		_road_surfaces[key] = true
		count+=1
	if count>0:
		var surface := MeshInstance3D.new()
		surface.name="CurvedLanePaving"
		surface.mesh=paving.commit()
		surface.material_override=road_mat
		_road_root.add_child(surface)


func _draw_road(r: HdRoad, on: bool) -> void:
	var rw := float(cfg.arena.road_width)
	if str(cfg.arena.get("theme", "")) != "cathedral":
		_draw_road_surface(r, on)
	# Spawn-Tor, quer zur Straße; gesperrte Straßen haben einen Balken davor
	var sp: Vector3 = r.points[0]
	var sd := r.side(0.0)
	var portal := HdGothic.portal(rw, on)
	portal.position = sp
	portal.rotation.y = atan2(sd.x, sd.z) + PI * 0.5
	_road_root.add_child(portal)
	if on:
		_portal_fx.append({"road": r, "node": portal, "pos": sp, "surge": 0.0})
	if not on:
		var bar := HdDev.box(Vector3(rw + 1.0, 1.0, 0.6), HdGothic.iron(), r.point(3.0) + Vector3(0, 0.8, 0))
		bar.rotation.y = portal.rotation.y
		_road_root.add_child(bar)


func road_point(s: float, lane := 0.0) -> Vector3:
	return roads[0].point(s, lane)


func road_project(pos: Vector3, s0: float, s1: float) -> float:
	return roads[0].project(pos, s0, s1)


func road_by_id(id: String) -> HdRoad:
	for r in roads:
		if r.id == id:
			return r
	return null


## Straße, der der Punkt am nächsten liegt.
func nearest_road(pos: Vector3) -> HdRoad:
	var best: HdRoad = roads[0]
	var bd := INF
	for r in roads:
		var d: float = r.distance(pos)
		if d < bd:
			bd = d
			best = r
	return best


func gate_by_name(label: String):
	for b in buildings:
		if b.label() == label:
			return b
	return null


## Neben der Feste, zwischen den Straßen (diagonal).
func hero_spawn() -> Vector3:
	if event_arena and event_arena.active:
		return event_arena.center
	if final and final.active:
		return final.start_pos()
	return fortress_pos + Vector3(6.5, 0, 6.5)


# ---------------------------------------------------------------- Welt

func _build_world() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("10131a")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("8a96b0")
	e.ambient_light_energy = 0.6
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.glow_enabled = Display.quality > 0
	# Himmel nur für Spiegelungen (Rüstungen, Waffen, Gadgets), sichtbar bleibt der Hintergrund
	Metall.spiegel_himmel(e, Color("5a6a86"), Color("a8b0bc"), Color("2a2e26"))
	env.environment = e
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-58, -30, 0)
	sun.light_energy = 1.1
	sun.shadow_enabled = Display.quality > 0
	add_child(sun)
	day_cycle = DayCycle.new()
	day_cycle.lighting_style = FieldStyle.DRUID
	day_cycle.atmosphere = {"direct": .64, "ambient": .68, "ambient_color": "68758a", "fog_color": "252b38", "fog_density": .008}
	add_child(day_cycle)
	day_cycle.set_process(false)
	day_cycle.attach({"env": e, "sun": sun}, self)
	day_cycle.set_hour(float(cfg.get("day_cycle", {}).get("start", DayCycle.START)))
	day_cycle.speed = float(cfg.get("day_cycle", {}).get("speed", 1.0))
	day_cycle.period_changed.connect(_day_changed)

	var b: Array = cfg.arena.bounds
	var ground := MeshInstance3D.new()
	ground.name="MainTerrainGround"
	ground.set_meta("vegetation_ground",true)
	var gm := PlaneMesh.new()
	gm.size = Vector2(float(b[2]) - float(b[0]) + 30.0, float(b[3]) - float(b[1]) + 30.0)
	ground.mesh = gm
	ground.position = Vector3((float(b[0]) + float(b[2])) * 0.5, -0.02, (float(b[1]) + float(b[3])) * 0.5)
	var cathedral := str(cfg.arena.get("theme", "")) == "cathedral"
	ground.material_override = HdTerrain.material("rock")
	add_child(ground)
	# Felsen (Hindernisse)
	for o in cfg.arena.obstacles:
		var p := Vector3(float(o[0]), 0, float(o[1]))
		var r := float(o[2])
		obstacles.append([p, r])
		var rock := HdDev.cyl(r * 0.7, r, r * 1.2, HdDev.mat(Color("6f6a64"), 0.5), p + Vector3(0, r * 0.6, 0), 7)
		rock.rotation.y = fmod(p.x * 1.7 + p.z, TAU)
		add_child(rock)
	# Feste
	if bool(cfg.arena.get("walls", false)):
		arena_layout.build(self)
	if cathedral:
		HdCathedral.build(self, self)
	else:
		var fr := float(cfg.arena.fortress_radius)
		var wall := HdDev.mat(Color("9a9aa4"), 0.5)
		add_child(HdDev.cyl(fr, fr * 1.05, 3.0, wall, fortress_pos + Vector3(0, 1.5, 0), 8))
		add_child(HdDev.cyl(fr * 0.45, fr * 0.5, 7.0, wall, fortress_pos + Vector3(0, 3.5, 0), 8))
		add_child(HdDev.box(Vector3(1.6, 1.6, 1.6), HdDev.mat(UiTheme.CYAN, 0.5, 1.4), fortress_pos + Vector3(0, 7.8, 0)))
		for k in 6:
			var a := k * TAU / 6.0
			add_child(HdDev.box(Vector3(1.2, 1.4, 1.2), wall, fortress_pos + Vector3(cos(a) * fr * 0.92, 3.5, sin(a) * fr * 0.92)))
	_build_district()
	fx = HdFx.new()
	add_child(fx)
	set_hero(hero_id)
	camera = Camera3D.new()
	camera.fov = 50
	add_child(camera)
	cam_pos = hero.position
	_place_camera()
	var soundscape := HdSoundscape.new()
	soundscape.name = "Soundscape"
	add_child(soundscape)


## Bezirks-Baukasten außerhalb der Arena (rein optisch, außerhalb von bounds, also ohne Kollision).
func _build_district() -> void:
	var d := district if district != "" else str(cfg.arena.get("district", ""))
	if d != BezirkUeberwuchert.ID:
		return
	for lot in cfg.arena.get("district_lots", []):
		var a := deg_to_rad(float(lot[2]))
		BezirkUeberwuchert.bauen(self, Vector3(float(lot[0]), 0.0, float(lot[1])), Vector3(sin(a), 0.0, cos(a)),
				float(lot[3]) if lot.size() > 3 else 1.6)


func _place_camera() -> void:
	var pitch := deg_to_rad(56.0)
	camera.position = cam_pos + Vector3(0, sin(pitch), cos(pitch)) * cam_dist
	camera.look_at(cam_pos + Vector3(0, 0.5, 0), Vector3.UP)


# ---------------------------------------------------------------- Eingabe

func mouse_ground() -> Vector3:
	var mp := get_viewport().get_mouse_position()
	var o := camera.project_ray_origin(mp)
	var d := camera.project_ray_normal(mp)
	if absf(d.y) < 0.0001:
		return hero.position
	var t := -o.y / d.y
	return o + d * t


func _unhandled_input(ev: InputEvent) -> void:
	if not imprint_choices.is_empty():
		return
	if bot:
		return
	if ev is InputEventMouseButton and ev.pressed:
		match ev.button_index:
			MOUSE_BUTTON_WHEEL_UP:
				cam_dist = maxf(12.0, cam_dist - 1.5)
			MOUSE_BUTTON_WHEEL_DOWN:
				cam_dist = minf(44.0, cam_dist + 1.5)
			MOUSE_BUTTON_LEFT:
				if preview_slot >= 0:
					_cast_preview()
			MOUSE_BUTTON_RIGHT:
				if preview_slot >= 0:
					_end_preview()
				elif control == "maus" and state == "play":
					var at := mouse_ground()
					var e = enemy_at(at)
					hero.order = {"kind": "attack", "target": e} if e else {"kind": "move", "point": at}
		return
	if not (ev is InputEventKey and ev.pressed and not ev.echo):
		return
	var key: int = ev.keycode
	if key == KEY_ESCAPE:
		if preview_slot >= 0:
			_end_preview()
		else:
			hud.toggle_menu()
		return
	if state != "play":
		return
	if key == KEY_P:
		if coop and not coop.host:
			coop.command({"kind":"pause", "value":not paused})
			return
		paused = not paused
		changed.emit()
		return
	if key == KEY_Y:
		cam_follow = not cam_follow
		return
	if key == KEY_B:
		hud.econ.toggle()
		return
	if key == KEY_N:
		call_early()
		return
	if paused:
		return
	if key >= KEY_F1 and key <= KEY_F6:
		var why := shop.act({"kind":"use", "i":key - KEY_F1})
		if why != "" and why != "?":
			message.emit(why)
		return
	if key == KEY_SPACE:
		var dir := hero.move_dir if control == "wasd" else mouse_ground() - hero.position
		hero.dodge(dir)
		return
	var slot: int = KEYS[control].find(key)
	if slot < 0 and key >= KEY_1 and key <= KEY_4:
		slot = key - KEY_1
	if slot >= 0:
		if control == "wasd" or quickcast:
			hero.cast(slot, mouse_ground())
		else:
			preview_slot = slot
			changed.emit()


func _cast_preview() -> void:
	hero.cast(preview_slot, mouse_ground())
	_end_preview()


func _end_preview() -> void:
	preview_slot = -1
	if _preview:
		_preview.queue_free()
		_preview = null
	changed.emit()


## Zielvorschau im Maus-Modus: Form der Fähigkeit in Blau am Helden bzw. Mauspunkt.
func _update_preview() -> void:
	if preview_slot < 0:
		return
	var a := hero.ability(preview_slot)
	var want := ""
	if a.has("preview"):
		want = str(a.preview)
	else:
		want = str(a.kind)
	if a.has("preview_radius"):
		a = a.duplicate()
		a.radius = a.preview_radius
	match want:
		"cone":
			want = "cone"
		"line", "skillshot":
			want = "line"
		_:
			want = "circle"
	var key := "%s:%d" % [want, preview_slot]
	if _preview == null or _preview.get_meta("kind", "") != key:
		if _preview:
			_preview.queue_free()
		match want:
			"cone":
				_preview = HdTelegraph.cone(float(a.range), float(a.angle), HdTelegraph.BLUE)
			"line":
				_preview = HdTelegraph.line(float(a.range), float(a.get("width", 1.0)), HdTelegraph.BLUE)
			_:
				_preview = HdTelegraph.circle(float(a.get("radius", 3.0)), HdTelegraph.BLUE)
		_preview.set_meta("kind", key)
		add_child(_preview)
	if bool(a.get("at_point", false)):
		var at := hero.clamp_point(mouse_ground(), float(a.get("range", 10.0)))
		_preview.position = Vector3(at.x, 0.04, at.z)
		_preview.aim(mouse_ground() - hero.position)
		return
	_preview.position = Vector3(hero.position.x, 0.04, hero.position.z)
	_preview.aim(mouse_ground() - hero.position)


func _process(dt: float) -> void:
	if arena_layout:
		for actor: HdHero in playing_heroes():
			if is_instance_valid(actor) and actor._body:
				actor._body.position.y = HdArenaMountains.ground_height(arena_layout,actor.position) if not final.active and not event_arena.active else 0.0
	if state == "play" and not paused:
		_update_preview()
	_step_portal_fx(dt)
	if cam_follow or bot:
		cam_pos = cam_pos.lerp(hero.position, clampf(dt * 6.0, 0.0, 1.0))
	elif not bot:
		var pan := Vector3.ZERO
		if Input.is_key_pressed(KEY_UP):
			pan.z -= 1
		if Input.is_key_pressed(KEY_DOWN):
			pan.z += 1
		if Input.is_key_pressed(KEY_LEFT):
			pan.x -= 1
		if Input.is_key_pressed(KEY_RIGHT):
			pan.x += 1
		cam_pos += pan * dt * 25.0
	_place_camera()


## Spawn-Portale öffnen ihren Wirbel kurz vor einem Spawn auf ihrer Straße und solange frisch
## gespawnte Gegner noch im Bogen stehen (letzteres sehen auch Koop-Clients ohne Spawn-Liste).
func _step_portal_fx(dt: float) -> void:
	for fx_entry: Dictionary in _portal_fx:
		var node: Node3D = fx_entry.node
		if not is_instance_valid(node):
			continue
		var road: HdRoad = fx_entry.road
		var at: Vector3 = fx_entry.pos
		var open := false
		if state == "play":
			for q: Dictionary in spawn_queue:
				if float(q.t) - play_time > 1.6:
					break
				var qr = q.get("road")
				if qr == road or (qr is HdRoad and qr.id == road.id):
					open = true
					break
			if not open:
				for e in enemies:
					if is_instance_valid(e) and Vector2(e.position.x - at.x, e.position.z - at.z).length_squared() < 16.0:
						open = true
						break
		var target := 1.0 if open else 0.0
		var rate := 2.5 if open else 0.9
		fx_entry.surge = move_toward(float(fx_entry.surge), target, dt * rate)
		HdGothic.set_portal_surge(node, fx_entry.surge)


func _sample_input() -> void:
	if state == "play" and not bot and not paused:
		var aim := mouse_ground()
		hero.aim = aim
		if control == "wasd":
			var v := Vector3.ZERO
			if Input.is_key_pressed(KEY_W):
				v.z -= 1
			if Input.is_key_pressed(KEY_S):
				v.z += 1
			if Input.is_key_pressed(KEY_A):
				v.x -= 1
			if Input.is_key_pressed(KEY_D):
				v.x += 1
			hero.move_dir = v.normalized()
			hero.attack_held = Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and not UiUtil.mouse_over_ui(get_viewport())
			hero.auto_attack = false
		else:
			hero.move_dir = Vector3.ZERO
			hero.attack_held = false
			hero.auto_attack = true
			if Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) and hero.order.get("kind", "") == "move" and preview_slot < 0:
				hero.order.point = aim


func _physics_process(dt: float) -> void:
	if state == "play" and not paused:
		_sample_input()
		if coop == null or coop.host:
			step(dt)


# ---------------------------------------------------------------- Ablauf

func start(diff_index: int) -> void:
	if coop and not coop.host:
		return
	final_boss_id = ""
	difficulty = diff_index
	Session.difficulty = diff_index
	lives = int(diff().get("lives", 20))
	max_lives = lives
	if active_road_ids().size() != roads.size():
		_build_roads()
	_check_kit()
	state = "play"
	start_wave(1)
	hud.on_started()


## Wellenzahl dieses Runs (wave_limit für Tests/Sim).
func wave_count() -> int:
	return wave_limit if wave_limit > 0 else int(cfg.waves.count)


## Dauer der Welle n (Kriegsherren länger).
func wave_len(n: int) -> float:
	if n >= 1 and n <= cfg.waves.list.size() and bool(cfg.waves.list[n - 1].get("boss", false)):
		return float(cfg.waves.get("boss_time", cfg.waves.time))
	return float(cfg.waves.time)


func is_boss_wave(n: int) -> bool:
	return n >= 1 and n <= cfg.waves.list.size() and bool(cfg.waves.list[n - 1].get("boss", false))


## Fraktion der Welle n (nach dem ersten Gegner der Welle).
func faction_of(n: int) -> Dictionary:
	var w: Dictionary = cfg.waves.list[clampi(n, 1, cfg.waves.list.size()) - 1]
	var id := str(enemy_defs[str(w.groups[0][0])].get("faction", "sumpf"))
	return cfg.factions.get(id, {})


func start_wave(n: int) -> void:
	if n > wave and _exploration_checkpoint_pending():
		return
	if event_arena and event_arena.active:
		if events.busy() and not (str(events.active.get("id", "")) == "gefangener" and events.active.has("ally")):
			return
		event_arena.leave()
	if wave > 0 and n > wave and _imprint_due():
		if wave_enemies() == 0 and spawn_queue.is_empty():
			offer_imprint()
		return
	if wave > 0:
		_wave_reward(wave)
		wave_log.append({"wave": wave, "kills": _wave_kills, "leaks": _wave_leaks, "damage": roundi(hero.damage_done - _wave_damage0)})
	var fac_old := faction_of(wave) if wave > 0 else {}
	wave = n
	wave_time = 0.0
	boss_warned = false
	rest_given = false
	_wave_kills = 0
	_wave_leaks = 0
	_wave_damage0 = hero.damage_done
	var w: Dictionary = cfg.waves.list[n - 1]
	# Gruppen reihum mischen und gleichmäßig über das Spawn-Fenster verteilen
	var left: Array = []
	for g in HdBossCatalog.groups(self, n):
		left.append([str(g[0]), int(g[1])])
	var order: Array = []
	var any := true
	while any:
		any = false
		for g in left:
			if g[1] > 0:
				order.append(g[0])
				g[1] -= 1
				any = true
	# reihum auf die aktiven Straßen, gleichzeitig an allen Toren; der Boss nimmt eine zufällige
	# Ab Welle 31 (double): zwei Straßen gleichzeitig verstärkt, die übrigen bekommen weniger
	var window := float(cfg.waves.spawn_window)
	var weights: Array = []
	var strong: Array = []
	if bool(w.get("double", false)) and roads.size() > 2:
		var pick := roads.duplicate()
		pick.shuffle()
		strong = pick.slice(0, 2)
	for r in roads:
		weights.append(2.0 if strong.has(r) else 1.0)
	if boss_road == null or not roads.has(boss_road):
		boss_road = roads[rng.randi() % roads.size()]
	var pattern: Array = []
	for k in roads.size():
		for m in int(weights[k]):
			pattern.append(roads[k])
	var road_of: Array = []
	for i in order.size():
		road_of.append(pattern[i % pattern.size()])
	var per_road := {}
	for i in order.size():
		var id: String = order[i]
		var rd: HdRoad = road_of[i]
		var nth := int(per_road.get(rd, 0))
		per_road[rd] = nth + 1
		var cnt := road_of.count(rd)
		var t := window * nth / maxf(cnt, 1.0)
		var d: Dictionary = enemy_defs[id]
		if str(d.get("rank", "")) == "boss":
			t = minf(6.0, window)
			rd = boss_road
		spawn_queue.append({"t": play_time + t, "id": id, "road": rd})
	# Elite-Eigenschaften: einzelne normale Gegner der Welle bekommen eine
	var el := int(w.get("elites", 0))
	if el > 0 and n >= int(cfg.elites.get("from", 11)):
		var cand: Array = []
		for k in spawn_queue.size():
			var q: Dictionary = spawn_queue[k]
			if q.t >= play_time and str(enemy_defs[q.id].get("rank", "")) == "normal" and not q.has("trait"):
				cand.append(q)
		cand.shuffle()
		for k in mini(el, cand.size()):
			cand[k].trait = cfg.elites.traits[rng.randi() % cfg.elites.traits.size()]
	spawn_queue.sort_custom(func(a, b): return a.t < b.t)
	var fac := faction_of(n)
	if is_boss_wave(n):
		var bd := _boss_def(n)
		message.emit(tr("Welle %d: %s kommt über die %s!") % [n, tr(str(bd.name)), tr(boss_road.name)])
		if bool(bd.get("land", false)):
			message.emit(tr("Welle %d: %s landet vor der Feste!") % [n, tr(str(bd.name))])
	elif str(fac.get("name", "")) != str(fac_old.get("name", "")) and not fac_old.is_empty():
		message.emit(tr("Welle %d: %s! %s") % [n, tr(str(fac.name)), tr(str(fac.get("desc", "")))])
	elif strong.size() == 2:
		message.emit(tr("Welle %d: Verstärkt über %s und %s") % [n, tr(strong[0].name), tr(strong[1].name)])
	else:
		message.emit(tr("Welle %d") % n)
	if blood_wave == n:
		message.emit(tr("Blutmond! Welle %d ist doppelt so stark.") % n)
	# Straße des nächsten Kriegsherrn auswürfeln (Ansage boss_warn Sekunden vor seiner Welle)
	if is_boss_wave(n + 1) and n + 1 <= wave_count():
		boss_road = roads[rng.randi() % roads.size()]
	_place_boss_marker(null)
	if events:
		events.on_wave(n)
	changed.emit()


## Daten des Kriegsherrn der Welle n.
func _boss_def(n: int) -> Dictionary:
	for g in HdBossCatalog.groups(self, n):
		if str(enemy_defs[str(g[0])].get("rank", "")) == "boss":
			return enemy_defs[str(g[0])]
	return {}


## Roter Leuchtpfeiler am Spawn-Tor der angesagten Kriegsherrn-Straße (null = weg).
func _place_boss_marker(r) -> void:
	if _boss_marker:
		_boss_marker.queue_free()
		_boss_marker = null
	if r == null:
		return
	_boss_marker = Node3D.new()
	add_child(_boss_marker)
	var p: Vector3 = r.point(6.0)
	_boss_marker.add_child(HdDev.cyl(0.9, 0.9, 14.0, HdDev.flat(Color(1.0, 0.2, 0.25), 0.45), p + Vector3(0, 7.0, 0), 10))
	_boss_marker.add_child(HdDev.cyl(2.6, 2.6, 0.08, HdDev.mat(UiTheme.MISSING, 0.5, 1.6), p + Vector3(0, 0.05, 0), 20))


## Kriegsherr in die Ansage: boss_warn Sekunden vor seiner Welle Name und Straße zeigen.
func _step_boss_warning() -> void:
	if boss_warned or not is_boss_wave(wave + 1) or wave + 1 > wave_count() or boss_road == null:
		return
	if wave_time >= wave_len(wave) - float(cfg.waves.get("boss_warn", 20.0)):
		boss_warned = true
		var bd := _boss_def(wave + 1)
		if bool(bd.get("land", false)):
			message.emit(tr("In 20 s: %s landet vor der Feste und ruft alle Straßen!") % tr(str(bd.name)))
		else:
			message.emit(tr("In 20 s: %s über die %s!") % [tr(str(bd.name)), tr(boss_road.name)])
			_place_boss_marker(boss_road)


func can_call_early() -> bool:
	if state != "play" or paused or _imprint_due() or event_arena.active or final.active:
		return false
	if exploration.active:
		return true
	return not _exploration_checkpoint_pending() and spawn_queue.is_empty() and wave < wave_count() and not boss_alive()


## Ein Zehnerblock endet erst nach allen Gegnern und der anschließenden Erkundung.
func _exploration_checkpoint_pending() -> bool:
	return exploration != null and wave_limit == 0 and not final.active and wave > 0 and wave % 10 == 0 and exploration.completed < wave


func _step_exploration_break(dt: float) -> void:
	if exploration == null or event_arena.active or final.active:
		return
	if exploration.active:
		exploration.tick_break(dt)
		if not exploration.active:
			wave_time = wave_len(wave)
	elif _exploration_checkpoint_pending() and spawn_queue.is_empty() and wave_enemies() == 0 and not _imprint_due():
		exploration.begin(wave)


func _boss_queued() -> bool:
	for q in spawn_queue:
		if str(enemy_defs[q.id].get("rank", "")) == "boss":
			return true
	return false


func boss_alive() -> bool:
	for e in enemies:
		if not e.dead and e.rank == "boss":
			return true
	return false


## Gegner, die zur Welle zählen (nicht in Sonderzonen/Ereignissen).
func wave_enemies() -> int:
	var n := 0
	for e in enemies:
		if not e.dead and (e.zone == "" or e.zone == "siege"):
			n += 1
	return n


func call_early() -> void:
	if coop and not coop.host:
		coop.command({"kind":"early"})
		return
	if can_call_early():
		if exploration.active:
			exploration.tick_break(exploration.remaining)
			wave_time = wave_len(wave)
			if wave < wave_count():
				start_wave(wave + 1)
			else:
				step(0.0)
			return
		var bonus := roundi(maxf(0.0, wave_len(wave) - wave_time) * float(cfg.economy.early_gold))
		if bonus > 0:
			shop.add_gold(bonus)
			message.emit(tr("Früher gerufen: +%d Gold") % bonus)
		start_wave(wave + 1)


## Belohnung für eine überstandene Welle (beim Start der nächsten bzw. beim Sieg).
func _wave_reward(n: int) -> void:
	if coop and not _party_reward:
		_party_reward = true
		for index in coop.slots:
			coop.with_player(index, func(): _wave_reward(n))
		_party_reward = false
		return
	shop.add_gold(roundi(shop.wave_gold(n) * (float(events.blood().get("reward", 2.0)) if blood_wave == n else 1.0)))
	var w: Dictionary = cfg.waves.list[n - 1]
	var wd := int(cfg.economy.boss_wood) if bool(w.get("boss", false)) else int(cfg.economy.wave_wood)
	shop.add_wood(maxi(1, roundi(wd * float(diff().get("wood", 1.0)))))


func step(dt: float) -> void:
	if paused:
		return
	if state != "play":
		return
	play_time += dt
	day_cycle.advance(dt)
	_step_script_actions(dt)
	var now := play_time
	_step_exploration_break(dt)
	if event_arena.active or exploration.active:
		for queued in spawn_queue:
			queued.t += dt
	else:
		if not exploration.active:
			wave_time += dt
		while not spawn_queue.is_empty() and spawn_queue[0].t <= now:
			var s: Dictionary = spawn_queue.pop_front()
			_spawn_queued(s)
		if not exploration.active:
			_step_boss_warning()
		# Rast: Kriegsherr gefallen → höchstens noch rest Sekunden bis zur nächsten Welle
		if is_boss_wave(wave) and not _exploration_checkpoint_pending() and not rest_given and not boss_alive() and not _boss_queued():
			rest_given = true
			var rest := float(cfg.waves.get("rest", 45.0))
			if wave < wave_count() and wave_len(wave) - wave_time > rest:
				wave_time = wave_len(wave) - rest
				message.emit(tr("Rast: %d s bis zur nächsten Welle") % roundi(rest))
		if wave < wave_count() and wave_time >= wave_len(wave):
			start_wave(wave + 1)
	_rebuild_spatial()
	hero.step(dt, now)
	if coop:
		coop.step_others(dt, now)
	health_orbs.step(now)
	if not event_arena.active:
		_step_stones(dt)
	for e in enemies:
		if e.dead or event_arena.frozen(e):
			continue
		if coop:
			coop.enemy_step(e, dt, now)
		else:
			e.step(dt, now)
		if not e.dead:
			e.step_debuffs(dt, now)
		if not e.dead and now < e.burn_until:
			hero_hit(e, e.burn_dps * dt, "burn", true)
	for b in buildings.duplicate():
		if not event_arena.frozen(b):
			b.step(dt)
	_step_projectiles(dt)
	_step_pools(dt, now)
	_step_blasts(dt)
	if not event_arena.active:
		zones.step(dt)
		if not final.active:
			exploration.step(dt)
	events.step(dt)
	event_arena.step(dt)
	_step_event_buffs()
	if systems.has("timed_events"):
		systems.timed_events.tick(dt)
	final.step(dt)
	enemies = enemies.filter(func(e): return not e.dead)
	if not event_arena.active and _imprint_due() and wave_enemies() == 0 and spawn_queue.is_empty():
		offer_imprint()
	if state == "play" and not event_arena.active and not final.active and not _exploration_checkpoint_pending() and wave >= wave_count() and spawn_queue.is_empty() and wave_enemies() == 0:
		if systems.has("challenges") and wave_limit == 0:
			exploration.close_encounters()
			final.enter()
		else:
			_finish(true)


## Teleport-Steine: Held steht kurz drauf (teleport.hold) → zur anderen Seite (Feste ↔ vor das Vorwerk).
func _step_stones(dt: float) -> void:
	_tp_cd = maxf(0.0, _tp_cd - dt)
	if _tp_cd > 0.0 or not hero.alive() or hero.dodge_invulnerable():
		return
	var tp: Dictionary = cfg.arena.teleport
	for st in stones:
		if st.has("zone") and not zones.is_open(str(st.zone)):
			continue
		var d: Vector3 = hero.position - st.pos
		d.y = 0.0
		if d.length() <= float(tp.radius):
			tp_stone = st
			tp_hold += dt
			if tp_hold >= float(tp.get("hold", 0.8)):
				teleport_hero(st.to)
			return
	tp_hold = 0.0
	tp_stone = {}


func teleport_hero(to: Vector3) -> void:
	fx.nova(hero.position, 2.0, UiTheme.PURPLE_LIGHT)
	hero.position = to
	hero.order = {}
	_resolve(hero)
	fx.nova(hero.position, 2.0, UiTheme.PURPLE_LIGHT)
	_tp_cd = float(cfg.arena.teleport.cooldown)
	tp_hold = 0.0
	tp_stone = {}
	if not bot and (not coop or int(hero.get_meta("player",0))==coop.player):
		cam_pos = hero.position


func spawn(id: String, at = null, road_s := 0.0, rd = null) -> HdEnemy:
	var e := HdEnemy.new()
	e.road = rd if rd != null else roads[0]  ## ohne Angabe: erste Straße, wie road_point/road_len
	e.setup(self, enemy_defs[id], wave)
	if e.fly:
		e.fly_road = fly_road(e.road)
		if at != null:
			road_s = e.fly_road.project(at, 0.0, e.fly_road.length)
	e.road_s = road_s
	e.position = at if at != null else e.path().point(road_s, e.lane)
	if blood_wave == wave and events:
		var bm = events.blood()
		e.max_hp *= float(bm.get("hp", 2.0))
		e.hp = e.max_hp
		e.max_shield *= float(bm.get("hp", 2.0))
		e.shield = e.max_shield
		e.dmg_mult *= float(bm.get("damage", 1.25))
		e.reward = float(bm.get("reward", 2.0))
	_apply_foe_mods(e)
	add_child(e)
	enemies.append(e)
	_spatial_ready = false
	return e


## Gegner ohne Straße an einem festen Ort (Sonderzonen, Ereignisse, gelandeter Endboss).
func spawn_home(id: String, at: Vector3, zone_id: String, home = null) -> HdEnemy:
	var e := HdEnemy.new()
	e.road = nearest_road(at)
	e.zone = zone_id
	e.home = home if home != null else at
	e.setup(self, enemy_defs[id], wave)
	e.position = at
	e.gold_free = zone_id != "siege"
	add_child(e)
	enemies.append(e)
	_resolve(e)
	return e


## Eintrag der Spawn-Warteschlange ausführen (Straße, Elite-Eigenschaft, Wiederauferstehen, gelandeter Endboss).
func _spawn_queued(s: Dictionary) -> HdEnemy:
	var d: Dictionary = enemy_defs[s.id]
	var e: HdEnemy
	if bool(d.get("land", false)):
		var rd: HdRoad = s.get("road", roads[0])
		var p := fortress_pos + (rd.point(rd.length - 12.0) - fortress_pos).normalized() * 13.0
		e = spawn_home(s.id, p, "siege")
		fx.nova(p, 8.0, UiTheme.PURPLE_LIGHT)
	elif s.has("at"):
		e = spawn(s.id, s.at, float(s.get("s", 0.0)), s.get("road"))
	else:
		e = spawn(s.id, null, 0.0, s.get("road"))
	if s.has("trait"):
		e.add_trait(s.trait)
	if s.has("hp"):
		e.max_hp *= float(s.hp)
		e.hp = e.max_hp
		e.max_shield = 0.0
		e.shield = 0.0
	if s.has("zone"):
		e.zone = str(s.zone)
		e.home = s.get("home", e.position)
		e.gold_free = true
	e.risen = bool(s.get("risen", false))
	e.split_done = bool(s.get("split_done", false))
	return e


## Gerade Fluglinie vom Spawn-Tor der Straße bis vor die Feste (Flieger ignorieren Torwerke und Felsen).
func fly_road(r: HdRoad) -> HdRoad:
	if bool(cfg.arena.get("walls", false)):
		return r
	if not _fly_roads.has(r):
		var a: Vector3 = r.points[0]
		var b: Vector3 = fortress_pos + (a - fortress_pos).normalized() * (float(cfg.arena.fortress_radius) + 2.0)
		_fly_roads[r] = HdRoad.new({"id": r.id + "_luft", "name": r.name, "points": [[a.x, a.z], [b.x, b.z]]}, {})
	return _fly_roads[r]


## Beschwörerkreis: neue Gegner um den Beschwörer, sie laufen ab seiner Stelle die Straße weiter.
func summon(src: HdEnemy, id: String, count: int, r: float) -> void:
	if src is HdScriptCaster:
		var previous := buildings.duplicate()
		var result = effect_script_action("Summon", [id, count, 15.0], src.script_owner, src.script_owner)
		if result is String:
			EffectScript.report_errors(src.script_owner, [result])
		else:
			var added: Array = buildings.filter(func(b): return not previous.has(b))
			for index in added.size():
				var angle := TAU * index / maxf(added.size(), 1)
				added[index].position = free_point(src.position + Vector3(cos(angle), 0, sin(angle)) * r * 0.7, added[index].radius)
		return
	if src.boss_brain != null:
		count = mini(count, src.boss_brain.remaining_adds())
		for k in count:
			var angle := TAU * k / maxf(count, 1)
			var at := src.position + Vector3(cos(angle), 0, sin(angle)) * r * 0.7
			var add := spawn_home(id, at, "boss_add", src.home)
			add.set_meta("boss_owner", src.get_instance_id())
			add.gold_free = true
		return
	for k in count:
		var a := TAU * k / maxf(count, 1)
		var p := src.position + Vector3(cos(a), 0, sin(a)) * r * 0.7
		if src.zone != "" and src.zone != "siege":
			spawn_home(id, p, src.zone, src.home)
			continue
		var e := spawn(id, p, src.road.project(p, 0.0, src.road.length) if src.zone == "siege" else src.road_s, src.road)
		_resolve(e)


func leak(e: HdEnemy) -> void:
	if e.dead:
		return
	_remove(e)
	if e.event_tag != "":
		events.kinds.on_leak(e)
		if lives <= 0:
			lives = 0
			_finish(false)
		return
	leaks += 1
	_wave_leaks += 1
	lives -= int(e.def.get("lives", 1))
	message.emit(tr("%s hat die Feste erreicht!") % tr(str(e.def.name)))
	if lives <= 0:
		lives = 0
		_finish(false)
	changed.emit()


func _remove(e: HdEnemy) -> void:
	if e.dead:
		return
	e.dead = true
	if e.boss_brain != null:
		e.boss_brain.cleanup()
	for t in e.cast.get("tele", []):
		if is_instance_valid(t):
			t.queue_free()
	e.cast = {}
	e.queue_free()


func _kill(e: HdEnemy) -> void:
	if e.dead:
		return
	health_orbs.drop_for(e)
	e.leave_corpse()
	_remove(e)
	if e.plagued():
		_spread_plague(e)
	kills += 1
	hero.kills += 1
	hero.script_event(e, "kill")
	if coop:
		for index in coop.slots:
			coop.with_player(index, func(): hero.add_xp(float(e.def.get("xp", 10)) * event_xp_mult()))
	else:
		hero.add_xp(float(e.def.get("xp", 10)) * event_xp_mult())
	if exploration.on_kill(e) or zones.on_kill(e) or events.on_kill(e) or final.on_kill(e) or event_arena.active:
		changed.emit()
		return
	_wave_kills += 1
	var g := roundi(shop.kill_gold(e) * e.reward * event_gold_mult())
	if playing_heroes().any(func(h): return h is HdHeroRoster and h.lantern_lights(e.position)):
		g = roundi(g * 1.2)
	if g > 0 and not e.gold_free:
		if coop:
			for slot in coop.slots.values():
				slot.shop.add_gold(g)
		else:
			shop.add_gold(g)
		floater(e.position + Vector3(0, e.height() + 1.0, 0), "+%d" % g, UiTheme.COIN)
	_on_death_traits(e)
	if e.rank == "boss":
		shop.trophies += 1
		message.emit(tr("%s ist gefallen! +1 Trophäe") % tr(str(e.def.name)))
	changed.emit()


## Fraktion und Elite-Eigenschaften beim Tod: Knochen stehen wieder auf, Glut explodiert, Teiler teilt sich.
func _on_death_traits(e: HdEnemy) -> void:
	var fac: Dictionary = cfg.factions.get(str(e.def.get("faction", "")), {})
	var at := e.position
	match str(fac.get("trait", "")):
		"rise":
			if not e.risen and e.rank == "normal" and rng.randf() < float(fac.get("chance", 0.4)):
				spawn_queue.append({"t": play_time + float(fac.get("delay", 2.0)), "id": e.id, "road": e.road, "at": at,
					"s": e.road_s, "hp": float(fac.get("hp", 0.4)), "risen": true, "split_done": true})
				spawn_queue.sort_custom(func(a, b): return a.t < b.t)
				floater(at + Vector3(0, 1.4, 0), tr("Erhebt sich …"), Color("d8d2c0"))
		"explode":
			if e.rank != "boss":
				ground_blast(at, float(fac.get("radius", 2.2)), float(fac.get("windup", 1.0)), float(fac.get("damage", 100)) * e.out_mult())
	if e.traits.has("teiler") and not e.split_done:
		var t: Dictionary = {}
		for x in cfg.elites.traits:
			if str(x.id) == "teiler":
				t = x
		for k in int(t.get("split", 2)):
			var off := Vector3(cos(k * PI), 0, sin(k * PI)) * 0.8
			spawn_queue.append({"t": play_time, "id": e.id, "road": e.road, "at": at + off, "s": e.road_s,
				"hp": float(t.get("hp", 0.35)), "risen": true, "split_done": true})
		spawn_queue.sort_custom(func(a, b): return a.t < b.t)


## Endboss erreicht eine neue Phase: neue Fähigkeiten, schneller, ruft Gegner über alle Straßen.
func boss_phase(e: HdEnemy, ph: Dictionary) -> void:
	if e.boss_brain != null:
		e.boss_brain.enter_phase(play_time)
	for aid in ph.get("add", []):
		e.extra_abilities.append(str(aid))
		e.ab_ready[str(aid)] = play_time + 1.5
	e.cd_mult *= float(ph.get("cooldown", 1.0))
	message.emit(tr(str(ph.get("name", "Neue Phase"))))
	fx.nova(e.position, 10.0, UiTheme.PURPLE_LIGHT)
	var sm: Dictionary = ph.get("summon", {})
	if not sm.is_empty() and final.active:
		final.summon(e, sm)
	elif not sm.is_empty():
		for r in roads:
			for k in int(sm.count):
				spawn_queue.append({"t": play_time + k * 1.2, "id": str(sm.id), "road": r})
		spawn_queue.sort_custom(func(a, b): return a.t < b.t)


## Gelandeter Endboss ohne Ziel belagert die Feste.
func siege_hit(e: HdEnemy, n: int) -> void:
	lives -= n
	fx.beam(e.position + Vector3(0, e.height() * 0.7, 0), fortress_pos + Vector3(0, 6.0, 0), UiTheme.PURPLE_LIGHT, 0.35)
	message.emit(tr("%s zehrt an der Feste! −%d") % [tr(str(e.def.name)), n])
	if lives <= 0:
		lives = 0
		_finish(false)
	changed.emit()


## Warnfläche ohne Gegner: füllt sich in windup Sekunden, trifft dann den Helden (on_hit statt Schaden).
func ground_blast(at: Vector3, r: float, windup: float, dmg: float, on_hit := Callable()) -> void:
	var t := HdTelegraph.circle(r)
	t.position = at
	add_tele(t)
	blasts.append({"tele": t, "t": 0.0, "windup": windup, "dmg": dmg, "on_hit": on_hit})


func _step_blasts(dt: float) -> void:
	for i in range(blasts.size() - 1, -1, -1):
		var b: Dictionary = blasts[i]
		b.t += dt
		var t: HdTelegraph = b.tele
		if not is_instance_valid(t):
			blasts.remove_at(i)
			continue
		t.progress = b.t / maxf(float(b.windup), 0.01)
		if b.t >= b.windup:
			blasts.remove_at(i)
			for actor: HdHero in playing_heroes():
				if actor.alive() and not actor.dodge_invulnerable() and t.contains(actor.position, actor.radius):
					call_as_hero(actor, func():
						if b.on_hit.is_valid():
							b.on_hit.call()
						if float(b.dmg) > 0:
							damage_hero(float(b.dmg), null))

			for bl in buildings:
				if float(b.dmg) > 0.0 and bl.alive() and t.contains(bl.position, bl.radius):
					damage_building(bl, float(b.dmg) * 0.5)
			t.trigger()


## Rattenseuche springt beim Tod auf bis zu jumps Gegner in der Nähe über.
func _spread_plague(e: HdEnemy) -> void:
	var p: Dictionary = e.plague
	var skip: Array = [e]
	for k in int(p.get("jumps", 2)):
		var n := nearest_enemy(e.position, float(p.get("range", 6.0)), skip)
		if n == null:
			break
		skip.append(n)
		if not n.plagued():
			n.apply_plague(p)
			fx.bolt(e.position + Vector3(0, 0.6, 0), n.position + Vector3(0, 0.6, 0), Color("9ac23a"))


func on_level_up() -> void:
	message.emit(tr("Stufe %d!") % hero.level)
	floater(hero.position + Vector3(0, 2.6, 0), tr("Stufe %d") % hero.level, UiTheme.COIN)
	changed.emit()


func _imprint_due() -> bool:
	return wave_limit == 0 and not final.active and wave in hero.skills.cfg.milestones and not imprint_claimed.has(wave)


func offer_imprint() -> void:
	if not imprint_pending.is_empty() or imprint_claimed.has(wave):
		return
	for actor in playing_heroes():
		var choices: Array = actor.skills.cfg.get("hero_imprints", {}).get(str(actor.def.id), []).filter(func(p): return int(p.milestone) == wave)
		imprint_pending[hero_slot(actor)] = choices.duplicate(true)
		actor.attack_held = false
	imprint_choices = imprint_pending.get(hero_slot(hero), [])
	if imprint_choices.is_empty():
		imprint_claimed.append(wave)
		imprint_pending.clear()
		return
	_imprint_was_paused = paused
	paused = true
	hero.attack_held = false
	if bot:
		for index in imprint_pending.keys():
			if coop:
				coop.with_player(index, func(): choose_imprint(0))
			else:
				choose_imprint(0)
	changed.emit()


func choose_imprint(index: int) -> bool:
	if coop and not coop.host:
		coop.command({"kind":"imprint", "index":index})
		return true
	var player := hero_slot(hero)
	var choices: Array = imprint_pending.get(player, [])
	if index < 0 or index >= choices.size():
		return false
	var selected: Dictionary = choices[index].duplicate(true)
	selected.owner = player
	imprints.append(selected)
	hero._apply_level()
	hero.skills.refresh_constructs()
	imprint_pending.erase(player)
	imprint_choices = imprint_pending.get(0, [])
	if imprint_pending.is_empty():
		imprint_claimed.append(wave)
		paused = _imprint_was_paused
	changed.emit()
	return true


func withdraw_imprint(player: int) -> void:
	if not imprint_pending.has(player):
		return
	imprint_pending.erase(player)
	imprint_choices = imprint_pending.get(0, [])
	if imprint_pending.is_empty():
		imprint_claimed.append(wave)
		paused = _imprint_was_paused
	changed.emit()


# ---------------------------------------------------------------- Bewegung

## Bewegt eine Einheit (Held oder Gegner) mit Ausweichen: Gegner halten Abstand zueinander und zum
## Helden und lenken vor Felsen/Gebäuden seitlich weg. Danach werden Überlappungen aufgelöst, damit
## niemand in einem Hindernis landet. direct = ohne Lenken (Ansturm, Rückstoß, Ausweichen).
func move_unit(u: Node3D, dir: Vector3, spd: float, dt: float, direct := false) -> void:
	if not direct and play_time < float(u.get_meta("root_until", -1)):
		return
	dir.y = 0.0
	var v := dir * spd
	if u is HdEnemy and not direct:
		var push := Vector3.ZERO
		for o in nearby_enemies(u.position, float(u.radius) + 3.5):
			if o == u or o.dead:
				continue
			push += _sep(u, o.position, o.radius)
		if hero.alive():
			push += _sep(u, hero.position, hero.radius)
		v += push * spd * 1.5
		var lat := Vector3(-dir.z, 0, dir.x)
		for ob in _all_obstacles():
			var to: Vector3 = ob[0] - u.position
			to.y = 0.0
			var dist := to.length()
			var clear: float = ob[1] + u.radius
			if dist < clear + 2.5 and to.dot(dir) > 0.0:
				var side := -signf(to.dot(lat))
				if side == 0.0:
					side = 1.0
				v += lat * side * spd * (clear + 2.5 - dist) / 2.5 * 1.3
		if v.length() > spd * 1.3:
			v = v.normalized() * spd * 1.3
	var steps := maxi(ceili(v.length() * dt / maxf(float(u.radius) * 0.5, 0.2)), 1)
	for _i in mini(steps, 128):
		u.position += v * dt / mini(steps, 128)
		_resolve(u)


func _sep(u: Node3D, p: Vector3, r: float) -> Vector3:
	var d: Vector3 = u.position - p
	d.y = 0.0
	var min_d: float = u.radius + r + 0.15
	var l := d.length()
	if l >= min_d:
		return Vector3.ZERO
	if l < 0.001:
		return Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)).normalized()
	return d / l * (min_d - l) / min_d


func _all_obstacles() -> Array:
	var all := obstacles.duplicate()
	for b in buildings:
		if b.alive():
			all.append([b.position, b.radius, b])
	all.append([fortress_pos, float(cfg.arena.fortress_radius)])
	return all


## Neues Gebäude (Zix) frei stellen: aus Felsen, Feste und anderen Gebäuden schieben.
func place_free(u: Node3D) -> void:
	_resolve(u)


## Punkt mit Abstand r aus Felsen, Gebäuden und Feste schieben (Käfig, Ereignis-Orte).
func free_point(p: Vector3, r: float) -> Vector3:
	for k in 3:
		for ob in _all_obstacles():
			var d: Vector3 = p - ob[0]
			d.y = 0.0
			var min_d: float = ob[1] + r
			if d.length() < min_d:
				p += (d.normalized() if d.length() > 0.001 else Vector3.RIGHT) * (min_d - d.length())
	var area: Array = _movement_bounds(p)
	p.x = clampf(p.x, float(area[0]) + r, float(area[2]) - r)
	p.z = clampf(p.z, float(area[1]) + r, float(area[3]) - r)
	if final != null and final.active and final.layout != null:
		p = final.layout.constrain(p, r)
	if arena_layout and not final.active and not event_arena.active and bool(cfg.arena.get("walls", false)):
		p = arena_layout.constrain(p, r)
	return p


## Spielfeld [x0, z0, x1, z1]: die Karte oder das Endgebiet.
func bounds() -> Array:
	if event_arena and event_arena.active:
		return event_arena.bounds()
	if final and final.active:
		return final.bounds()
	return cfg.arena.bounds


## Höhlen liegen räumlich getrennt; eine Einheit bleibt in ihrem eigenen Gebiet.
func _movement_bounds(p: Vector3) -> Array:
	if p.x < -400.0 and not final.active and not event_arena.active:
		var nearest: Dictionary = {}
		var distance := INF
		for room: Dictionary in HdExplorationLayout.rooms():
			var d: float = p.distance_squared_to(room.center)
			if d < distance:
				distance = d
				nearest = room
		if not nearest.is_empty():
			var c: Vector3 = nearest.center
			var r: float = nearest.radius
			return [c.x - r, c.z - r, c.x + r, c.z + r]
	return bounds()


## Aus Hindernissen herausschieben und im Spielfeld halten.
func _resolve(u: Node3D) -> void:
	var flying: bool = u is HdEnemy and u.fly
	for ob in ([] if flying else _all_obstacles()):
		if ob.size() > 2 and ob[2] == u:
			continue
		var d: Vector3 = u.position - ob[0]
		d.y = 0.0
		var min_d: float = ob[1] + u.radius
		var l := d.length()
		if l < min_d:
			if l < 0.001:
				d = Vector3(1, 0, 0)
				l = 1.0
			u.position += d / l * (min_d - l)
	var b: Array = _movement_bounds(u.position)
	u.position.x = clampf(u.position.x, float(b[0]), float(b[2]))
	u.position.z = clampf(u.position.z, float(b[1]), float(b[3]))
	if final.active and final.layout != null:
		u.position = final.layout.constrain(u.position, float(u.radius))
	if arena_layout != null and not final.active and not (event_arena and event_arena.active) and bool(cfg.arena.get("walls", false)):
		u.position = arena_layout.constrain_hero(u.position,float(u.radius)) if u is HdHero else arena_layout.constrain(u.position,float(u.radius))
	u.position.y = 0.0


# ---------------------------------------------------------------- Abfragen

## Weiterleitung → System  targeting
func nearest_enemy(at: Vector3, r: float, skip: Array = []) -> HdEnemy:
	var best: HdEnemy = null
	var distance := INF
	for enemy in nearby_enemies(at, r + 4.0):
		if enemy.dead or event_arena.frozen(enemy) or skip.has(enemy):
			continue
		var d: float = at.distance_to(enemy.position) - enemy.radius
		if d <= r and d < distance:
			best = enemy
			distance = d
	return best


func enemy_at(at: Vector3) -> HdEnemy:
	return nearest_enemy(at, 0.8)


## Nächster Gegner im Bogen (Grad) vor dem Helden.
func enemy_in_arc(at: Vector3, dir: Vector3, r: float, arc: float) -> HdEnemy:
	var best: HdEnemy = null
	var best_d := INF
	for e in enemies:
		if e.dead:
			continue
		if HdTelegraph.in_shape(HdTelegraph.CONE, at, dir, r, 0, arc, 0, 0, e.position, e.radius):
			var d := at.distance_to(e.position)
			if d < best_d:
				best_d = d
				best = e
	return best


func enemies_in(kind: int, origin: Vector3, dir: Vector3, r: float, r_in: float, deg: float, l: float, w: float) -> Array:
	var out: Array = []
	for e in enemies:
		if not e.dead and not event_arena.frozen(e) and HdTelegraph.in_shape(kind, origin, dir, r, r_in, deg, l, w, e.position, e.radius):
			out.append(e)
	return out


## Mitspieler für Heil- und Stärkungsfähigkeiten: der Held selbst und eigene Gebäude (im
## Einzelspieler gibt es keine anderen Helden).
func allies() -> Array:
	var out: Array = []
	for actor in playing_heroes():
		if actor.alive():
			out.append(actor)
	for b in buildings:
		if b.alive() and not event_arena.frozen(b):
			out.append(b)
	return out


## Mitspieler nächst at im Umkreis r (Held oder Gebäude), sonst null.
func ally_near(at: Vector3, r: float) -> Node3D:
	var best: Node3D = null
	var best_d := r
	for a in allies():
		var d: float = Vector2(a.position.x - at.x, a.position.z - at.z).length() - a.radius
		if d <= best_d:
			best_d = d
			best = a
	return best


## Heilung durch den Helden (zählt für die Auswertung).
func heal_target(t: Node3D, amount: float, quiet := false) -> float:
	var got: float = t.heal(amount, quiet)
	hero.healing_done += got
	return got


func building_near(at: Vector3, r: float) -> HdBuilding:
	for b in buildings:
		if b.alive() and at.distance_to(b.position) - b.radius <= r:
			return b
	return null


# ---------------------------------------------------------------- Schaden

static func armor_factor(a: float) -> float:
	if a >= 0.0:
		return 1.0 - 0.06 * a / (1.0 + 0.06 * a)
	return 2.0 - pow(0.94, -a)


## Schaden des Helden an einem Gegner (zieht dessen Aufmerksamkeit auf den Helden).
func hero_hit(e: HdEnemy, amount: float, kind: String, quiet := false) -> void:
	if e.dead or event_arena.frozen(e):
		return
	if amount > 0.0:
		hero.mark_combat()
	var dmg := amount * hero.out_mult() * armor_factor(e.armor - e.cc.armor_reduction(play_time))
	var exposed: Dictionary = e.get_meta("roster_expose", {})
	if play_time < float(exposed.get("until", -1)):
		dmg *= 1.0 + float(exposed.get("value", 0))
	e.take(dmg)
	e.hit_flash = 0.12
	if play_time >= float(e.get_meta("impact_at", -1.0)):
		e.set_meta("impact_at", play_time + 0.12)
		fx.impact(e.position + Vector3.UP * e.height() * 0.6, damage_element(kind), (e.position - hero.position).normalized())
	hero.damage_done += dmg
	if hero.b("lifesteal") > 0.0 and hero.alive():
		hero.hp = minf(hero.max_hp, hero.hp + dmg * hero.b("lifesteal"))
	e.provoke(hero)
	if e.event_tag != "":
		events.kinds.on_hit(e)
	if not quiet:
		floater(e.position + Vector3(0, e.height() + 0.4, 0), str(roundi(dmg)), UiTheme.TEXT)
	if e.hp <= 0.0:
		_kill(e)
	if kind not in ["burn", "rat", "rats", "plague", "dot", "drain"]:
		hero.script_event(e, "hit")


func building_hit(e: HdEnemy, amount: float, b: HdBuilding) -> void:
	if coop and b is HdGadget and b.zix != hero:
		call_as_hero(b.zix, func(): building_hit(e, amount, b))
		return
	if e.dead:
		return
	var dmg := amount * armor_factor(e.armor - e.cc.armor_reduction(play_time))
	e.take(dmg)
	e.hit_flash = 0.12
	if b is HdGadget:
		hero.damage_done += dmg
	if play_time >= float(e.get_meta("impact_at", -1)):
		e.set_meta("impact_at", play_time + 0.12)
		var element := "physical"
		for tag in ["fire", "cold", "lightning", "poison"]:
			if (b.def.get("tags", []) as Array).has(tag):
				element = tag
				break
		fx.impact(e.position + Vector3.UP * e.height() * 0.6, element, (e.position - b.position).normalized())
	e.provoke(b)
	if e.hp <= 0.0:
		_kill(e)


## Harte CC mit abnehmender Wirkung. Gibt die tatsächliche Dauer zurück (0 = immun).
func stun(e: HdEnemy, duration: float) -> float:
	var eff := e.cc.hard(duration, play_time)
	var at := e.position + Vector3(0, e.height() + 0.9, 0)
	if eff <= 0.0:
		floater(at, tr("Immun"), UiTheme.COIN)
	else:
		floater(at, tr("Betäubt %.1f s") % eff, UiTheme.CYAN)
	return eff


func damage_hero(amount: float, _src, quiet := false) -> void:
	if not hero.alive():
		return
	if hero.dodge_invulnerable():
		return
	if hero is HdHeroRoster:
		hero.set_meta("damage_origin", _src.position if is_instance_valid(_src) and _src is Node3D else Vector3.INF)
	var dmg := hero.incoming(amount * armor_factor(hero.armor - hero.cc.armor_reduction(play_time)))
	if play_time < hero.ward_until:
		dmg *= 1.0 - hero.ward
	hero.hp -= dmg
	hero.damage_taken += dmg
	hero.script_event(_src, "hurt")
	if not quiet:
		floater(hero.position + Vector3(0, 2.4, 0), str(roundi(dmg)), UiTheme.MISSING)
	if hero.hp <= 0.0:
		hero.hp = 0.0
		hero.die()
		hero.script_event(_src, "death")
		changed.emit()


func damage_building(b: HdBuilding, amount: float) -> void:
	if not b.alive():
		return
	b.hp -= b.incoming(amount * armor_factor(b.armor))
	if b.hp <= 0.0:
		b.hp = 0.0
		if b is HdGadget or b is HdAlly:
			buildings.erase(b)
			b.destroy()
		else:
			b.destroy()
			message.emit(tr("%s zerstört!") % b.label())
			if b.gate_kind == "vorwerk" and b.road != null:
				message.emit(tr("Gegner der %s laufen schneller!") % tr(b.road.name))
		changed.emit()


## Ausgelöste Warnfläche: trifft den Helden (wenn er nicht ausweicht) und Gebäude darin.
func tele_hit(src: HdEnemy, t: HdTelegraph, dmg: float, knockdown: float) -> void:
	if src is HdScriptCaster:
		for enemy in enemies:
			if not enemy.dead and not event_arena.frozen(enemy) and t.contains(enemy.position, enemy.radius):
				_friendly_spell_hit(src.script_owner, enemy, dmg, knockdown)
		return
	for actor: HdHero in playing_heroes():
		call_as_hero(actor, func(): area_hit(src, t.contains(hero.position, hero.radius), dmg, knockdown))
	for b in buildings:
		if b.alive() and t.contains(b.position, b.radius):
			damage_building(b, dmg * 0.5)


func ability_hit_area(src: HdEnemy, kind: int, origin: Vector3, dir: Vector3, r: float, r_in: float, deg: float, l: float, w: float, dmg: float, knockdown: float) -> void:
	if src is HdScriptCaster:
		for enemy in enemies_in(kind, origin, dir, r, r_in, deg, l, w):
			_friendly_spell_hit(src.script_owner, enemy, dmg, knockdown)
		return
	for actor: HdHero in playing_heroes():
		call_as_hero(actor, func(): area_hit(src, HdTelegraph.in_shape(kind, origin, dir, r, r_in, deg, l, w, hero.position, hero.radius), dmg, knockdown))


func area_hit(src: HdEnemy, inside: bool, dmg: float, knockdown: float) -> void:
	if not inside or not hero.alive():
		return
	if hero.dodge_invulnerable():
		floater(hero.position + Vector3(0, 2.4, 0), tr("Ausgewichen"), UiTheme.CYAN)
		return
	damage_hero(dmg, src)
	if knockdown > 0.0 and hero.alive():
		hero.cc.hard(knockdown, play_time)


func add_tele(t: HdTelegraph) -> void:
	t.position.y = (0.085 if final.active else 0.03) + rng.randf() * 0.01
	add_child(t)
	conform_ground_effect(t)


func conform_ground_effect(node: Node3D) -> void:
	var on_main := not (final and final.active) and not (event_arena and event_arena.active)
	HdArenaMountains.conform_effect(node,arena_layout if on_main else null)


func add_pool(at: Vector3, r: float, dps: float, time: float, _src) -> void:
	var is_boss_pool: bool = _src is HdEnemy and _src.boss_brain != null
	var t := HdTelegraph.circle(r, HdTelegraph.enemy_color() if is_boss_pool else HdTelegraph.POISON)
	t.progress = 1.0
	t.position = Vector3(at.x, 0.08 if final.active else 0.025, at.z)
	add_child(t)
	conform_ground_effect(t)
	var owner_id: int = _src.get_instance_id() if _src is HdEnemy and _src.boss_brain != null else 0
	if owner_id != 0:
		var owned: Array = pools.filter(func(p): return int(p.get("owner_id", 0)) == owner_id)
		if owned.size() >= int(_src.def.encounter.get("max_pools", 12)):
			if is_instance_valid(owned[0].tele):
				owned[0].tele.queue_free()
			pools.erase(owned[0])
	var pool := {"pos": at, "r": r, "dps": dps, "until": play_time + time, "tele": t, "owner_id": owner_id}
	if _src is HdScriptCaster:
		pool.actor = _src.script_owner
		t.color = UiTheme.CYAN
		if t._mat:
			t._mat.set_shader_parameter("color", UiTheme.CYAN)
	pools.append(pool)


func _step_pools(dt: float, now: float) -> void:
	for i in range(pools.size() - 1, -1, -1):
		var p: Dictionary = pools[i]
		if now >= float(p.until):
			if is_instance_valid(p.tele):
				p.tele.trigger(0.3)
			pools.remove_at(i)
			continue
		if p.has("actor"):
			for enemy in enemies_in(HdTelegraph.CIRCLE, p.pos, Vector3.FORWARD, float(p.r), 0, 0, 0, 0):
				_friendly_spell_hit(p.actor, enemy, float(p.dps) * dt, 0)
			continue
		for actor: HdHero in playing_heroes():
			if actor.alive() and Vector2(actor.position.x - p.pos.x, actor.position.z - p.pos.z).length() <= actor.radius + float(p.r):
				call_as_hero(actor, func(): damage_hero(float(p.dps) * dt, null, true))


func enemy_projectile(src: HdEnemy, from: Vector3, dir: Vector3, spd: float, length: float, width: float, dmg: float) -> void:
	if src is HdScriptCaster:
		call_as_hero(src.script_owner, func(): shoot(from, dir, spd, length, width, dmg, {"color":UiTheme.CYAN, "actor":src.script_owner, "no_proc":true}))
		return
	if src.boss_brain != null:
		var active := projectiles.filter(func(p): return p.get("src") == src).size()
		if active >= int(src.def.encounter.get("max_projectiles", 72)):
			return
	var shot_color := Color(str(src.def.visual.accent)) if src.boss_brain != null else Color("e0b060")
	var look := "boss_"+str(src.def.visual.theme) if src.boss_brain != null else "enemy_bolt"
	var n := HdFxParts.shot(look,shot_color,.28)
	n.position = Vector3(from.x,1.0,from.z)
	n.rotation.y = atan2(dir.x,dir.z)
	add_child(n)
	fx.follow_light(n,shot_color)
	projectiles.append({"pos": Vector3(from.x, 1.0, from.z), "dir": dir.normalized(), "speed": spd, "left": length,
		"width": width, "dmg": dmg, "node": n, "from_hero": false, "src": src, "look":look, "color":shot_color, "size":.28})


func hero_projectile(from: Vector3, dir: Vector3, a: Dictionary, pw: float) -> void:
	shoot(from, dir, float(a.speed), float(a.range), float(a.width), float(a.damage) * pw,
		{"slow": float(a.slow), "slow_time": float(a.slow_time), "color": Color("a07850"), "size": 0.4, "look": "rock"})


## Geschoss des Helden. opt: hit (Callable(e) statt Standardschaden), ally (Callable(ziel) → true =
## verbraucht, trifft eigene Gebäude), slow/slow_time, color, size, pierce (durchschlägt).
func shoot(from: Vector3, dir: Vector3, spd: float, length: float, width: float, dmg: float, opt := {}) -> void:
	var sz := float(opt.get("size", 0.25))
	var n: Node3D = HdFxParts.shot(str(opt.get("look", "orb")), opt.get("color", Color("a07850")), sz)
	if not opt.has("look"):
		opt = opt.merged({"look": "orb"})
	add_child(n)
	n.position = Vector3(from.x, 1.0, from.z)
	fx.follow_light(n,opt.get("color",Color("a07850")))
	if absf(dir.x) + absf(dir.z) > 0.0:
		n.rotation.y = atan2(dir.x, dir.z)
	var p := {"pos": Vector3(from.x, 1.0, from.z), "dir": dir.normalized(), "speed": spd, "left": length,
		"width": width, "dmg": dmg, "node": n, "from_hero": true, "done_hits": []}
	p.merge(opt)
	p.actor = hero
	projectiles.append(p)


## Fliegt ein gegnerisches Geschoss in eine Schildkuppel?
func _blocked(pos: Vector3) -> bool:
	for b in buildings:
		if b is HdRosterConstruct and b.blocks(pos):
			return true
		if b is HdGadget and b.blocks(pos):
			return true
	return false


func _step_projectiles(dt: float) -> void:
	for i in range(projectiles.size() - 1, -1, -1):
		var p: Dictionary = projectiles[i]
		if bool(p.get("cancelled", false)):
			if is_instance_valid(p.node):
				p.node.queue_free()
			projectiles.remove_at(i)
			continue
		var mv := minf(float(p.speed) * dt, float(p.left))
		p.pos += p.dir * mv
		p.left -= mv
		var n: Node3D = p.node
		n.position = p.pos
		if absf(p.dir.x) + absf(p.dir.z) > 0.0:
			n.rotation.y = atan2(p.dir.x, p.dir.z)
		var done := float(p.left) <= 0.0
		if not final.active and not event_arena.active and bool(cfg.arena.get("walls", false)):
			for sample in maxi(ceili(mv / 1.0), 1):
				var at: Vector3 = p.pos - p.dir * mv * float(sample) / maxi(ceili(mv), 1)
				at.y = 0
				if not arena_layout.inside(at):
					done = true
					break
		if done:
			n.queue_free()
			projectiles.remove_at(i)
			continue
		if p.from_hero:
			if p.has("ally"):
				for b in buildings:
					if b.alive() and Vector2(b.position.x - p.pos.x, b.position.z - p.pos.z).length() <= b.radius + float(p.width) * 0.5:
						if p.ally.call(b):
							done = true
							break
			if not done:
				for e in enemies:
					if e.dead or event_arena.frozen(e) or p.done_hits.has(e):
						continue
					if Vector2(e.position.x - p.pos.x, e.position.z - p.pos.z).length() <= e.radius + float(p.width) * 0.5:
						if p.has("hit"):
							call_as_hero(p.get("actor", hero), func(): p.hit.call(e))
						else:
							if bool(p.get("no_proc", false)):
								_friendly_spell_hit(p.get("actor", hero), e, float(p.dmg), 0)
							else:
								call_as_hero(p.get("actor", hero), func(): hero_hit(e, float(p.dmg), "e"))
							if not e.dead and float(p.get("slow", 0.0)) > 0.0:
								e.cc.slow("erdschock", float(p.slow), float(p.slow_time), play_time)
								floater(e.position + Vector3(0, e.height() + 0.9, 0), tr("Verlangsamt"), UiTheme.CYAN)
						if bool(p.get("pierce", false)):
							p.done_hits.append(e)
							if int(p.get("max_hits", 0)) > 0 and p.done_hits.size() >= int(p.max_hits):
								p.left = 0
								done = true
								break
						else:
							done = true
						break
		elif _blocked(p.pos):
			done = true
		else:
			done = _projectile_heroes(p)

		if done:
			n.queue_free()
			projectiles.remove_at(i)
	projectiles = projectiles.filter(func(p): return not bool(p.get("cancelled", false)))


## Königsgewand: Chance, ein Geschoss zum Schützen zurückzuwerfen. Es wird zum Geschoss des Helden.
func _reflect(p: Dictionary) -> bool:
	if _reflect_chance() <= 0.0 or rng.randf() >= _reflect_chance():
		return false
	var src = p.get("src")
	var back: Vector3 = -p.dir
	if src and is_instance_valid(src) and not src.dead:
		back = (src.position - hero.position)
		back.y = 0.0
	p.dir = back.normalized()
	p.from_hero = true
	p.done_hits = []
	p.left = 20.0
	p.erase("slow")
	floater(hero.position + Vector3(0, 2.4, 0), tr("Zurückgeworfen"), UiTheme.GOLD)
	return true


func _reflect_chance() -> float:
	return float(hero.reflect_chance()) if hero.has_method("reflect_chance") else 0.0


func floater(at: Vector3, text: String, c: Color) -> void:
	floated.emit(at, text, c)


# ---------------------------------------------------------------- Ereignisse (Haken für timed_events und challenges)

## Uhr der Ereignisse läuft nur während der Wellen, nicht während ein Kriegsherr lebt, nicht im Endgebiet.
func event_clock_running() -> bool:
	return state == "play" and not final.active and wave >= 1 and not boss_alive() and not _boss_queued()


func event_progress() -> int:
	return wave


func event_busy() -> bool:
	return events.busy()


func event_allowed(d: Dictionary) -> bool:
	return events.allowed(d)


func event_rng() -> RandomNumberGenerator:
	return rng


func start_event(d: Dictionary) -> void:
	events.start(str(d.id))


func challenge_begin(d: Dictionary) -> void:
	final.on_begin(d)


func challenge_finished(d: Dictionary, ok: bool) -> void:
	final.on_finished(d, ok)


func challenge_abort(d: Dictionary) -> void:
	final.on_abort(d)


func final_boss_start(mods: Dictionary, reason: String) -> void:
	final.start_boss(mods, reason)


## Werte auf Zeit (Ereignis-Segen, Endkampf-Belohnungen), zählen in HdShop.bonus().
func add_event_buff(name: String, stats: Dictionary, time: float) -> void:
	event_buffs.append({"name": name, "stats": stats, "until": play_time + time})
	_refresh_party_bonuses()


func _refresh_party_bonuses() -> void:
	for actor: HdHero in playing_heroes():
		call_as_hero(actor, func(): shop._changed())


func _step_event_buffs() -> void:
	var n := event_buffs.size() + event_mods.size()
	event_buffs = event_buffs.filter(func(b): return play_time < float(b.until))
	event_mods = event_mods.filter(func(b): return play_time < float(b.until))
	if event_buffs.size() + event_mods.size() != n:
		_refresh_party_bonuses()


func event_gold_mult() -> float:
	var m := 1.0
	for b in event_mods:
		m *= float(b.get("gold", 1.0))
	return m


func event_xp_mult() -> float:
	var m := 1.0
	for b in event_mods:
		m *= float(b.get("xp", 1.0))
	return m


## Zeitgeist-Ereignisse (Finsternis, Erschöpfte Horde …) auf neue Wellengegner.
func _apply_foe_mods(e: HdEnemy) -> void:
	for b in event_mods:
		var f: Dictionary = b.get("foes", {})
		if f.has("hp"):
			e.max_hp *= float(f.hp)
			e.hp = e.max_hp
		if f.has("damage"):
			e.dmg_mult *= float(f.damage)
		if f.has("speed"):
			e.speed *= float(f.speed)


# ---------------------------------------------------------------- Ende

func _finish(victory: bool) -> void:
	if state == "over":
		return
	state = "over"
	Engine.time_scale = 1.0
	if victory:
		_wave_reward(wave)
	wave_log.append({"wave": wave, "kills": _wave_kills, "leaks": _wave_leaks, "damage": roundi(hero.damage_done - _wave_damage0)})
	result_news = _record(victory)
	ended.emit(victory)
	changed.emit()


func score() -> int:
	return kills * 10 + (wave - 1) * 100 + lives * 50 + (2000 if state == "over" and lives > 0 and wave >= wave_count() else 0)


func _record(victory: bool) -> Dictionary:
	var hid := str(hero.def.id)
	var label := "%s %d" % [tr(str(hero.def.name)), hero.level]
	var types := {hid: {"built": 1, "tiers": {str(hero.level): 1}, "kills": hero.kills, "damage": hero.damage_done,
		"best_wave_damage": 0.0, "best_wave": 0, "alive": 1}}
	var towers: Array = [{"id": hid, "label": label, "kills": hero.kills, "damage": roundi(hero.damage_done),
		"best_wave_damage": 0, "best_wave": 0}]
	var info := {"map": "Morgenwacht", "difficulty": difficulty, "victory": victory, "wave": wave,
		"waves": wave_count(), "lives": lives, "max_lives": max_lives, "score": score(),
		"kills": kills, "play_time": roundi(play_time), "debug": debug, "hero": hid, "hero_level": hero.level}
	return systems.run_record.finish(info, {"types": types, "towers": towers, "wave_log": wave_log})


func leave() -> void:
	if state == "play":
		Profile.record_abort("heroes", {"map": "Morgenwacht", "difficulty": difficulty, "wave": wave,
			"waves": wave_count(), "play_time": roundi(play_time), "debug": debug})
	Engine.time_scale = 1.0
	Session.goto(Session.return_scene)


func restart() -> void:
	if coop:
		leave()
		return
	Engine.time_scale = 1.0
	Session.quick_restart = true
	get_tree().reload_current_scene()


# ---------------------------------------------------------------- Bot (Tests, Bilder)

## Einfacher Spieler: weicht Warnflächen aus (Ausweichen, wenn es knapp wird), greift den nächsten
## Gegner an, nutzt Fähigkeiten, Tränke und den Shop (BOT_PLAN), repariert Torwerke und hält die
## Straße mit dem größten Druck. Steuert über dieselben Felder wie WASD.
const BOT_PLAN := ["brecherklinge", "turmschild", "windlaeufer", "schmiedesonne", "bollwerkplatte", "sturmschwinge",
	"blutdorn", "vampirklinge", "festungsherz", "morgenwacht"]
var _bot_road: HdRoad


func bot_turn() -> void:
	if not imprint_choices.is_empty():
		choose_imprint(0)
	if hero.skills.points > 0:
		for slot in 4:
			if hero.skills.can_upgrade(slot):
				hero.skills.upgrade(slot)
				break
	var h := hero
	if h.dead:
		return
	_bot_shop()
	h.attack_held = false
	h.order = {}
	var danger := _danger(h.position, h.radius + 0.4)
	if danger.dir != Vector3.ZERO:
		h.move_dir = danger.dir
		if danger.urgent:
			h.dodge(danger.dir)
		return
	var e := nearest_enemy(h.position, 14.0)
	if e == null:
		_bot_walk(_bot_goal())
		return
	var to := e.position - h.position
	to.y = 0.0
	var d := to.length()
	h.aim = e.position
	var near := enemies_in(HdTelegraph.CIRCLE, h.position, to, 5.0, 0, 0, 0, 0).size()
	var want: float = h.bot_act(e, to, d, near)
	var gap := d - e.radius - h.radius
	if gap > want - 0.3:
		h.move_dir = to.normalized()
	elif h.ranged() and gap < want * 0.4 and h.hp < h.max_hp * 0.5:
		h.move_dir = -to.normalized()
	else:
		h.move_dir = Vector3.ZERO
	h.attack_held = true


## Ziel ohne Gegner in der Nähe: Ausrüstung aus dem Lager holen, sonst zur Straße mit dem meisten
## Druck (Gegner weiter vorn zählen mehr), dort zum vordersten Gegner oder vor das Vorwerk.
func _bot_goal() -> Vector3:
	if final.active:
		return final.gate_pos() if not systems.challenges.boss_started else final.arena_pos()
	var threat := {}
	var lead := {}
	for r in roads:
		threat[r] = 0.0
	for e in enemies:
		if e.dead or e.road == null:
			continue
		var w: float = e.hp / 200.0 * (1.0 + 2.0 * e.road_s / e.road.length)
		threat[e.road] = float(threat.get(e.road, 0.0)) + w
		if not lead.has(e.road) or e.road_s > lead[e.road].road_s:
			lead[e.road] = e
	var best: HdRoad = _bot_road if _bot_road != null else roads[0]
	for r in roads:
		if threat[r] > float(threat.get(best, 0.0)) * 1.5 + 0.5:
			best = r
	_bot_road = best
	var total := 0.0
	for r in roads:
		total += float(threat[r])
	if total < 3.0 and _stash_gear():
		return hero_spawn()
	if lead.has(best):
		return lead[best].position
	return best.point(best.length * float(best.gate("vorwerk").def.at) + 3.0)


## Laufen mit Umweg um die Feste (sonst bleibt er an ihrer Mauer hängen).
func _bot_walk(goal: Vector3) -> void:
	var h := hero
	var to := goal - h.position
	to.y = 0.0
	if to.length() < 1.5:
		h.move_dir = Vector3.ZERO
		return
	var dir := to.normalized()
	var f := fortress_pos - h.position
	f.y = 0.0
	var along := f.dot(dir)
	var keep := float(cfg.arena.fortress_radius) + 2.5
	if along > 0.0 and along < to.length() and (f - dir * along).length() < keep:
		var lat := Vector3(-dir.z, 0, dir.x)
		if (f - dir * along).dot(lat) > 0.0:
			lat = -lat
		dir = (fortress_pos + lat * (keep + 2.0) - h.position).normalized()
	h.move_dir = dir


func _stash_gear() -> bool:
	for x in shop.stash:
		if x != null:
			return true
	return false


func _bot_owns(id: String) -> bool:
	if shop.owned_count(id) > 0:
		return true
	for up in shop.used_in.get(id, []):
		if _bot_owns(up):
			return true
	return false


func _bot_shop() -> void:
	var h := hero
	if shop.in_fortress():
		for i in shop.stash.size():
			if shop.stash[i] != null:
				var free := shop.inv.find(null)
				if free >= 0:
					shop.move("stash", i, "hero", free)
	if h.hp < h.max_hp * 0.35:
		for i in shop.inv.size():
			if shop.inv[i] != null and shop.inv[i].id == "heiltrank":
				shop.use(i)
				break
	for g in buildings:
		if g.road != null and shop.can_repair(g) == "" and shop.repair_cost(g) < shop.gold * 0.6:
			shop.repair(g)
	for id in BOT_PLAN:
		if _bot_owns(id):
			continue
		if shop.can_craft(id, true) == "":
			shop.craft(id, true)
		break
	if shop.owned_count("heiltrank") == 0 and shop.gold >= 150:
		shop.buy("heiltrank")
	var order := ["schaerfe", "kraft", "haerte"]
	var pick: String = order[(shop.wood_bought.values().reduce(func(a, b): return a + b, 0)) % order.size()]
	if shop.wood >= shop.wood_price(pick):
		shop.buy_wood(pick)


## Fluchtrichtung aus allen gegnerischen Warnflächen und Pfützen, in denen der Punkt liegt.
func _danger(at: Vector3, r: float) -> Dictionary:
	var out := Vector3.ZERO
	var urgent := false
	for e in enemies:
		if e.dead or not e.casting():
			continue
		for t in e.cast.get("tele", []):
			if not is_instance_valid(t) or t.fade >= 0.0 or not t.contains(at, r):
				continue
			var away: Vector3 = at - t.position
			away.y = 0.0
			match t.shape:
				HdTelegraph.LINE, HdTelegraph.CONE:
					var f: Vector3 = t.forward()
					var lat := Vector3(-f.z, 0, f.x)
					away = lat * (1.0 if away.dot(lat) >= 0.0 else -1.0)
				HdTelegraph.RING:
					if t.inner > 1.5 and away.length() < t.inner + 1.0:
						away = -away
			if away.length_squared() < 0.01:
				away = Vector3(1, 0, 0)
			out += away.normalized()
			if t.progress > 0.6 or str(e.cast.get("phase", "")) == "whirl":
				urgent = true
	for p in pools:
		var away: Vector3 = at - p.pos
		away.y = 0.0
		if away.length() <= float(p.r) + r:
			out += away.normalized() if away.length() > 0.01 else Vector3.RIGHT
	return {"dir": out.normalized() if out.length() > 0.01 else Vector3.ZERO, "urgent": urgent}


## Einmal pro Simulationsschritt statt einer vollständigen Gegnersuche für jede Bewegung.
func _rebuild_spatial() -> void:
	for enemy in enemies:
		if not enemy.dead and not event_arena.frozen(enemy) and play_time >= float(enemy.get_meta("history_at", 0)):
			var history: Array = enemy.get_meta("script_position_history", [])
			history.append(enemy.position)
			if history.size() > 6:
				history.pop_front()
			enemy.set_meta("script_position_history", history)
			enemy.set_meta("history_at", play_time + 0.5)
	_enemy_cells.clear()
	# Bei kleinen Wellen ist ein kurzer linearer Durchlauf billiger als Zell-Lookups.
	if enemies.size() < 64:
		_spatial_ready = false
		return
	for enemy in enemies:
		if enemy.dead or event_arena.frozen(enemy):
			continue
		var cell := Vector2i(floori(enemy.position.x / 8.0), floori(enemy.position.z / 8.0))
		if not _enemy_cells.has(cell):
			_enemy_cells[cell] = []
		_enemy_cells[cell].append(enemy)
	_spatial_ready = true


func nearby_enemies(at: Vector3, radius: float) -> Array:
	if not _spatial_ready:
		return enemies
	var result: Array = []
	# Eine zusätzliche Zelle deckt Bewegung innerhalb desselben Ticks und große Gegner ab.
	var span := ceili(radius / 8.0) + 1
	var cell := Vector2i(floori(at.x / 8.0), floori(at.z / 8.0))
	for x in range(-span, span + 1):
		for z in range(-span, span + 1):
			result.append_array(_enemy_cells.get(cell + Vector2i(x, z), []))
	return result


func damage_element(kind: String) -> String:
	if kind in ["wind", "fire", "cold", "lightning", "poison", "arcane", "physical"]:
		return kind
	if kind == "burn":
		return "fire"
	if kind in ["rat", "rats", "plague"]:
		return "poison"
	var slot := ["q", "w", "e", "r"].find(kind)
	var tags: Array = hero.ability(slot).get("tags", []) if slot >= 0 else []
	for element in ["fire", "cold", "lightning", "poison", "physical"]:
		if tags.has(element):
			return element
	return str(hero.def.attack.get("element", "physical"))


func is_night() -> bool:
	return day_cycle != null and day_cycle.is_night()


func time_of_day() -> float:
	return day_cycle.hour if day_cycle else DayCycle.START


func playing_heroes() -> Array:
	return coop.heroes() if coop else [hero]


func hero_slot(actor: HdHero) -> int:
	if coop:
		for index in coop.slots:
			if coop.slots[index].hero == actor:
				return index
	return 0


func call_as_hero(actor: HdHero, action: Callable):
	return coop.with_player(hero_slot(actor), action) if coop else action.call()


func _projectile_heroes(projectile: Dictionary) -> bool:
	for actor: HdHero in playing_heroes():
		if not actor.alive() or Vector2(actor.position.x - projectile.pos.x, actor.position.z - projectile.pos.z).length() > actor.radius + float(projectile.width) * 0.5:
			continue
		if actor.dodge_invulnerable():
			continue
		var reflected: bool = bool(call_as_hero(actor, func(): return _reflect(projectile)))
		if reflected:
			return false
		call_as_hero(actor, func(): damage_hero(float(projectile.dmg), projectile.get("src")))
		return true
	return false


func set_paused(value: bool) -> void:
	if not value and (not imprint_choices.is_empty() or not imprint_pending.is_empty()):
		return
	paused = value
	if coop and not coop.host:
		coop.command({"kind":"pause", "value":value})
	changed.emit()


func _day_changed(night: bool) -> void:
	if coop and not coop.host:
		return
	for actor: HdHero in playing_heroes():
		call_as_hero(actor, func(): actor.script_event(actor, "night" if night else "day"))


## Brücke der gemeinsamen Effektsprache zu den vorhandenen Bollwerk-Fähigkeiten.
func effect_script_target_allowed(target) -> bool:
	return event_arena == null or not event_arena.frozen(target)


func effect_script_action(action: String, args: Array, source, target):
	if not source is HdHero:
		return "Bollwerk-Effektquelle muss ein Held sein"
	if action == "Gold":
		call_as_hero(source, func(): shop.add_gold(int(args[0])))
		return true
	if action == "Root":
		if not is_instance_valid(target):
			return "Root benötigt ein Ziel"
		var duration := float(args[0]) * (0.5 if target is HdEnemy and target.rank == "boss" else 1.0)
		target.set_meta("root_until", maxf(float(target.get_meta("root_until", -1)), play_time + duration))
		return true
	if action == "Knockback":
		if not is_instance_valid(target):
			return "Knockback benötigt ein Ziel"
		var direction: Vector3 = (target.position - source.position).normalized()
		if target is HdEnemy:
			target.knock = direction * float(args[0]) / maxf(float(args[1]), 0.01)
			target.knock_t = float(args[1])
		else:
			move_unit(target, direction, float(args[0]), 1.0, true)
		return true
	if action == "Summon":
		var id := str(args[0])
		if not enemy_defs.has(id):
			return "Unbekannte Beschwörung: " + id
		var definition: Dictionary = enemy_defs[id]
		var count := int(args[1])
		if count < 1 or count > 64 or buildings.filter(func(b): return int(b.get_meta("script_owner", -1)) == source.get_instance_id()).size() + count > 64:
			return "Beschwörungsgrenze erreicht (64 je Held)"
		var dimensions = definition.get("size", [1, 1, 1])
		var summon_radius := float(dimensions[0]) * 0.4 if dimensions is Array else float(dimensions) * 0.4
		for i in count:
			var ally := HdAlly.new()
			var attack: Dictionary = definition.get("attack", {})
			ally.setup_ally(self, {"name":str(definition.name), "hp":float(definition.hp), "armor":float(definition.get("armor", 0)), "radius":summon_radius, "speed":float(definition.speed), "range":float(attack.get("range", 2)), "damage":float(attack.get("damage", 10)), "interval":float(attack.get("interval", 1))}, "fighter", free_point(source.position + Vector3(cos(i * TAU / count), 0, sin(i * TAU / count)) * 3, 0.6))
			ally.set_meta("script_until", play_time + float(args[2]))
			ally.set_meta("script_owner", source.get_instance_id())
			add_child(ally)
			buildings.append(ally)
		return true
	for slot in 4:
		var ability: Dictionary = source.ability(slot)
		if action == str(ability.get("id", "")) or action == str(ability.get("gadget", "")):
			if not args.is_empty() and args[0] is Dictionary and not args[0].is_empty():
				return "Heldenfähigkeiten verwenden ihre Rangwerte; Parameter gehören in den Effektbaum"
			var at: Vector3 = target.position if is_instance_valid(target) else source.aim
			return bool(call_as_hero(source, func(): return source.cast(slot, at)))
	if ability_defs.has(action):
		if _script_actions.size() >= 128:
			return "Zu viele aktive Skriptfähigkeiten"
		var overrides: Dictionary = args[0] if not args.is_empty() and args[0] is Dictionary else {}
		var caster := HdScriptCaster.new()
		add_child(caster)
		var at: Vector3 = target.position if is_instance_valid(target) else source.aim
		var error := caster.begin(self, source, action, at, target, overrides)
		if error != "":
			caster.queue_free()
			return error
		_script_actions.append({"caster":caster})
		return true

	return "Unbekannte Fähigkeit oder Effekt: " + action


func _step_script_actions(dt: float) -> void:
	for building in buildings.duplicate():
		if not event_arena.frozen(building) and building.has_meta("script_until") and play_time >= float(building.get_meta("script_until")):
			buildings.erase(building)
			building.queue_free()
	for index in range(_script_actions.size() - 1, -1, -1):
		var caster: HdScriptCaster = _script_actions[index].caster
		if not is_instance_valid(caster):
			_script_actions.remove_at(index)
			continue
		var running: bool = bool(call_as_hero(caster.script_owner, func(): return caster.advance(dt, play_time)))
		if not running:
			caster.queue_free()
			_script_actions.remove_at(index)





func _friendly_spell_hit(owner_actor: HdHero, enemy: HdEnemy, damage: float, knockdown: float) -> void:
	var was_busy := bool(owner_actor.get_meta("native_script_busy", false))
	owner_actor.set_meta("native_script_busy", true)
	call_as_hero(owner_actor, func():
		hero_hit(enemy, damage, "arcane", true)
		if not enemy.dead and knockdown > 0:
			stun(enemy, knockdown))
	owner_actor.set_meta("native_script_busy", was_busy)
