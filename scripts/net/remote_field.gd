class_name RemoteField
extends Node3D
## Zuschauer-Ansicht: zeigt das Feld eines Mitspielers aus den Daten von net_sync.gd.
## Tower und Steine werden bei jeder Meldung abgeglichen. Gegner werden etwas verzögert zwischen
## zwei Meldungen gezeigt (playback_time, enemy.gd → _remote_step); Koop nutzt dieselbe Uhr (coop_sync.gd).

var peer := 0
var time_scale := 1.0   ## Spieltempo des Mitspielers
## Anzeigeverzögerung in echten Sekunden: etwa zwei Gegnerpakete (15 pro Sekunde), damit fast immer eine
## neuere Meldung da ist, zu der hin gerechnet werden kann (Gaffer on Games: zwei verlorene Pakete überbrücken).
const DELAY := 0.15
## Weicht die Abspieluhr mehr als so viele echte Sekunden vom Ziel ab, wird sie gesetzt statt nachgezogen.
const SNAP := 0.75
## So stark darf die Abspieluhr schneller oder langsamer laufen, um aufzuholen (Zeitdehnung wie bei Overwatch).
const MAX_DILATION := 0.1
var _latest_gt := -1.0      ## neueste Spielzeit des Mitspielers aus einer Meldung
var _latest_at := 0         ## Ortszeit (µs), als sie ankam
var _clock := -1.0          ## Abspielzeit in Spielzeit des Mitspielers
var _clock_frame := -1
var clock_snaps := 0        ## wie oft die Abspieluhr gesetzt werden musste (Netz-Test)
var map: MapData
var map_id := 0
var field: Dictionary = {}
var board: Board3D
var effects: Effects

var rocks: Dictionary = {}
var towers: Dictionary = {}    ## Schlüssel aus Position, Typ, Stufe -> Tower
var enemies: Dictionary = {}   ## net_id -> Enemy
## Wege je Bahn (Maul-Maps haben mehrere): {paths: {flying: Punkte}, cum: {flying: Strecke bis Punkt i}}
var _lanes: Array = [_new_lane()]


func has_map() -> bool:
	return map != null


func apply_map(packet: Dictionary) -> void:
	if int(packet.get("id", 0)) == map_id and map != null:
		return
	map_id = int(packet.get("id", 0))
	map = MapData.from_dict(packet.get("map", {}))
	if board != null:
		board.queue_free()
	_clear_units()
	rocks = {}
	board = Board3D.new()
	board.map = map
	board.rocks = rocks
	add_child(board)
	effects = Effects.new()
	board.add_child(effects)
	effects.sounds = false
	if not field.is_empty():
		apply_field(field)


func apply_field(f: Dictionary) -> void:
	field = f
	if map == null or int(f.get("map_id", 0)) != map_id:
		return
	rocks.clear()
	var rs: PackedInt32Array = f.get("rocks", PackedInt32Array())
	for i in range(0, rs.size() - 1, 2):
		rocks[Vector2i(rs[i], rs[i + 1])] = true
	board.refresh_rocks()
	set_paths(f.get("ground", PackedVector2Array()), f.get("air", PackedVector2Array()))
	var extra: Array = f.get("lanes", [])
	_lanes.resize(1 + extra.size())
	var dots := path_for(false)
	for i in extra.size():
		set_paths(extra[i][0], extra[i][1], i + 1)
		dots.append_array(extra[i][0])
	board.path_points = dots
	board.refresh_path()

	var wanted := {}
	for t in f.get("towers", []):
		wanted["%d,%d,%s,%d,%s" % [t[0], t[1], t[2], t[3], t[4]]] = t
	for k in towers.keys():
		if not wanted.has(k):
			towers[k].queue_free()
			towers.erase(k)
	for k in wanted:
		if towers.has(k) or not Database.towers.has(str(wanted[k][2])):
			continue
		var d: Array = wanted[k]
		var t := Tower.new()
		t.is_new = bool(d[4])
		add_child(t)
		t.setup(null, Vector2i(int(d[0]), int(d[1])), str(d[2]), int(d[3]))
		towers[k] = t


## Spielzeit des Mitspielers aus einer Gegnermeldung merken (-1 = Meldung ohne Spielzeit).
func note_packet(packet: Dictionary) -> float:
	if not packet.has("gt"):
		return -1.0
	var gt := float(packet.gt)
	if gt > _latest_gt:
		_latest_gt = gt
		_latest_at = Time.get_ticks_usec()
	return gt


## Spielzeit des Mitspielers, die gerade gezeigt wird: DELAY hinter seiner geschätzten Jetztzeit. Die Uhr
## läuft mit dem Spieltempo des Mitspielers und gleicht Schwankungen sanft aus (höchstens MAX_DILATION
## schneller oder langsamer). Einmal pro Bild weitergestellt. -1 = noch keine Meldung.
func playback_time() -> float:
	var frame := Engine.get_process_frames()
	if frame == _clock_frame or _latest_gt < 0.0:
		return _clock
	_clock_frame = frame
	var ts := maxf(time_scale, 0.01)
	var real_dt := get_process_delta_time() / maxf(Engine.time_scale, 0.01) if is_inside_tree() else 0.0
	var since := float(Time.get_ticks_usec() - _latest_at) / 1000000.0
	var target := _latest_gt + (since - DELAY) * ts
	if _clock < 0.0 or absf(target - _clock) > SNAP * ts:
		if _clock >= 0.0:
			clock_snaps += 1
		_clock = target
		return _clock
	var rate := clampf(1.0 + (target - _clock) / ts * 2.0, 1.0 - MAX_DILATION, 1.0 + MAX_DILATION)
	_clock += real_dt * ts * rate
	return _clock


## Gegner, die der Mitspieler nicht mehr meldet, erst entfernen, wenn die Anzeige dort angekommen ist.
## gone: Ids ohne Meldung, gt: Spielzeit der Meldung. Gibt die Ids zurück, die jetzt weg dürfen.
func gone_now(list: Dictionary, gone: Array, gt: float) -> Array:
	var out := []
	var t := playback_time()
	for id in gone:
		var e: Enemy = list[id]
		if e.net_gone_t < 0.0:
			e.net_gone_t = gt if gt >= 0.0 else 0.0
		if gt < 0.0 or t < 0.0 or t >= e.net_gone_t:
			out.append(id)
	return out


## Abgemeldete Gegner, deren Zeit erreicht ist (auch wenn keine Meldungen mehr kommen).
func expired(list: Dictionary) -> Array:
	var t := playback_time()
	var out := []
	for id in list:
		var e: Enemy = list[id]
		if e.net_gone_t >= 0.0 and t >= e.net_gone_t:
			out.append(id)
	return out


func _process(_delta: float) -> void:
	for id in expired(enemies):
		enemies[id].queue_free()
		enemies.erase(id)


func apply_enemies(packet: Dictionary) -> void:
	time_scale = float(packet.get("ts", 1.0))
	var gt := note_packet(packet)
	if map == null:
		return
	var seen := {}
	for s in packet.get("e", []):
		var id := int(s[0])
		seen[id] = true
		var e: Enemy = enemies.get(id)
		if e == null:
			var def: Dictionary = Database.enemies.get(str(s[1]), {})
			if def.is_empty():
				continue
			e = Enemy.new()
			e.remote = true
			e.remote_field = self
			e.net_id = id
			add_child(e)
			var o := {"shape": str(s[7]), "size": float(s[8])} if s.size() > 8 else {}
			e.lane = int(s[9]) if s.size() > 9 else 0
			e.setup(null, def, o, path_for(bool(def.get("flying", false)), e.lane))
			e.traveled = float(s[2])
			enemies[id] = e
		e.apply_net_state(s, gt)
	for id in gone_now(enemies, enemies.keys().filter(func(i): return not seen.has(i)), gt):
		enemies[id].queue_free()
		enemies.erase(id)
	if effects != null:
		for b in packet.get("b", []):
			effects.add_beam(b[0], b[1], b[2], str(b[3]) if b.size() > 3 else "")


func _clear_units() -> void:
	for t in towers.values():
		t.queue_free()
	towers.clear()
	for e in enemies.values():
		e.queue_free()
	enemies.clear()


static func _new_lane() -> Dictionary:
	return {"paths": {false: PackedVector2Array(), true: PackedVector2Array()},
		"cum": {false: PackedFloat32Array(), true: PackedFloat32Array()}}


## Wege einer Bahn setzen (Koop: coop_sync.gd übernimmt sie vom eigenen Feld, ohne Map).
func set_paths(ground: PackedVector2Array, air: PackedVector2Array, lane := 0) -> void:
	while _lanes.size() <= lane:
		_lanes.append(_new_lane())
	if _lanes[lane] == null:
		_lanes[lane] = _new_lane()
	_set_path(false, ground, lane)
	_set_path(true, air, lane)


func path_for(flying: bool, lane := 0) -> PackedVector2Array:
	return _lane(lane).paths[flying]


func _lane(i: int) -> Dictionary:
	return _lanes[i] if i >= 0 and i < _lanes.size() and _lanes[i] != null else _lanes[0]


func _set_path(flying: bool, p: PackedVector2Array, lane: int) -> void:
	_lanes[lane].paths[flying] = p
	var cum := PackedFloat32Array()
	var total := 0.0
	for i in p.size():
		if i > 0:
			total += p[i - 1].distance_to(p[i])
		cum.append(total)
	_lanes[lane].cum[flying] = cum


func path_length(flying: bool, lane := 0) -> float:
	var cum: PackedFloat32Array = _lane(lane).cum[flying]
	return cum[cum.size() - 1] if not cum.is_empty() else 0.0


## Punkt auf dem Weg (Bahn lane) nach dist Towerbreiten.
func point_at(flying: bool, dist: float, lane := 0) -> Vector2:
	var p: PackedVector2Array = _lane(lane).paths[flying]
	var cum: PackedFloat32Array = _lane(lane).cum[flying]
	if p.is_empty():
		return Vector2.ZERO
	var i := cum.bsearch(dist)
	if i <= 0:
		return p[0]
	if i >= p.size():
		return p[p.size() - 1]
	var seg := cum[i] - cum[i - 1]
	var t := (dist - cum[i - 1]) / seg if seg > 0.0 else 1.0
	return p[i - 1].lerp(p[i], t)
