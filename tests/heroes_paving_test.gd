extends Node
## Lauf: einzeln (Name heroespaving)
## Modi: heroes
## Ganze Karte: echte Pflasterdreiecke, alle acht Lanes, Vorplatz und alle Gassenanschlüsse.
const Probe = preload("res://tests/lib/paving_probe.gd")
const City = preload("res://scripts/heroes/hd_city_streets.gd")
const HEIGHT := .005
const EPS := .0005
var failures := 0
var game: HdGame
var expected: Material
var counts := {"lane_samples":0, "plaza_samples":0, "city_samples":0, "join_samples":0, "edge_samples":0, "end_samples":0}
var issues := {}
var examples: Array = []
var city_polygons: Array = []


func _ready() -> void:
	Sfx.audible = false
	Session.coop = {}
	Session.skip_setup = true
	if "--niedrig" in OS.get_cmdline_user_args():
		Display.quality = Display.LOW
		Display.apply_quality()
	game = load("res://scenes/heroes_game.tscn").instantiate()
	game.bot = true
	game.persist_settings = false
	add_child(game)
	game.set_process(false)
	game.set_physics_process(false)
	expected = HdCathedral.path_material()
	city_polygons = game.get_meta("city_paving").pieces.map(func(piece): return PackedVector2Array(City._outline(piece).map(func(p): return Vector2(p.x,p.z))))
	_controls()
	var lanes := Probe.new()
	var plaza: MeshInstance3D = game.get_node("SchwarzeKathedrale/FortressLightPaving")
	lanes.add_mesh(plaza.mesh, plaza.global_transform, plaza.material_override)
	for node in game._road_root.get_children():
		if node is MeshInstance3D and node.material_override == expected:
			lanes.add_mesh(node.mesh, node.global_transform, node.material_override)
	var all := Probe.new()
	all.add_mesh(plaza.mesh, plaza.global_transform, plaza.material_override)
	for node in game._road_root.get_children():
		if node is MeshInstance3D and node.material_override == expected:
			all.add_mesh(node.mesh, node.global_transform, node.material_override)
	var city: MeshInstance3D = game.get_node("Atmosphere/CityStreets/StreetPaving")
	all.add_mesh(city.mesh, city.global_transform, city.material_override)
	var half_width := float(game.cfg.arena.road_width) * .5
	for definition in game.cfg.arena.roads:
		var road := HdRoad.new(definition, {})
		for i in ceili(road.length / .45):
			var distance := minf(road.length - .02, (float(i) + .5) * .45)
			var at := road.point(distance)
			var side := road.side(distance)
			for offset in [-half_width + .10, -half_width * .5, 0.0, half_width * .5, half_width - .10]:
				_record(lanes, at + side * float(offset), "lane_samples", HEIGHT)
		for i in ceili(road.length / 1.8):
			var distance := minf(road.length - .1, (float(i) + .5) * 1.8)
			for sign_value in [-1.0, 1.0]:
				_join(all, road.point(distance), road.side(distance) * sign_value, half_width)
	var center: Vector3 = game.fortress_pos
	var radius := HdTerrain.plaza_radius(game)
	for ring in 28:
		for angle in 128:
			var a := TAU * (float(angle) + .37) / 128.0
			var p := center + Vector3(cos(a),0,sin(a)) * ((float(ring) + .5) * radius / 28.0)
			_record(lanes, p, "plaza_samples", HEIGHT)
	_check_city(all)
	_check_edges(all)
	_check_connections()
	_check_ends(all,half_width)
	for key in issues:
		failures += 1
		printerr("FAIL Pflasterübergänge ", key, ": ", issues[key])
	var report := {"status":"pass" if failures == 0 else "fail", "quality":Display.quality, "failures":failures,
		"samples":counts, "issues":issues, "examples":examples, "lanes":game.cfg.arena.roads.size(),
		"height_tolerance_m":EPS, "controls":6, "scope":"Lane/Vorplatz/Gassen; Gelände und Z-Fighting in heroesseams/heroeszfight"}
	var report_path := "res://.godot/paving-seams-%s-q%d.json" % ["headless" if DisplayServer.get_name() == "headless" else "gpu",Display.quality]
	var file := FileAccess.open(report_path, FileAccess.WRITE)
	file.store_string(JSON.stringify(report, "  "))
	file.close()
	print("MESSUNG Pflasterübergänge ", JSON.stringify(report))
	game.queue_free()
	await get_tree().process_frame
	print("FERTIG Pflasterübergänge, Fehler: ", failures)
	get_tree().quit(1 if failures else 0)


func _types(sample: Dictionary, height := NAN) -> Array:
	if int(sample.count) == 0: return ["Lücke"]
	var result: Array = []
	if not is_nan(height) and absf(float(sample.height) - height) > EPS: result.append("Höhensprung")
	if int(sample.strict) > 1 and absf(float(sample.height) - float(sample.lowest)) < EPS: result.append("Doppelfläche")
	if sample.material != expected: result.append("Materialwechsel")
	if (sample.normal as Vector3).dot(Vector3.UP) < .999: result.append("Normalsprung")
	return result


func _record(probe, at: Vector3, category: String, height := NAN) -> Dictionary:
	counts[category] += 1
	var sample: Dictionary = probe.sample(Vector2(at.x,at.z))
	for kind in _types(sample,height): _issue(kind,at,category)
	return sample


func _issue(kind: String, at: Vector3, category: String) -> void:
	issues[kind] = int(issues.get(kind,0)) + 1
	if examples.filter(func(row): return row.type == kind).size() < 8:
		examples.append({"type":kind, "at":[at.x,at.z], "category":category, "city_outline": _city_contains(at), "lane_outline":game.get_meta("lane_paving_outlines").any(func(poly): return Geometry2D.is_point_in_polygon(Vector2(at.x,at.z),poly))})


func _join(probe, at: Vector3, side: Vector3, half_width: float) -> void:
	if not _city_contains(at + side * (half_width + 1.1)): return
	var previous := NAN
	for step in 19:
		var p := at + side * (half_width - .35 + float(step) * .1)
		if not _city_contains(p) and float(step) * .1 > .35:
			previous = NAN
			continue
		var sample := _record(probe,p,"join_samples")
		if int(sample.count) == 0:
			previous = NAN
			continue
		if not is_nan(previous) and absf(float(sample.height) - previous) > .015:
			_issue("Stufe am Gassenanschluss",p,"join_samples")
		previous = float(sample.height)


func _check_city(probe) -> void:
	for piece in game.get_meta("city_paving").pieces:
		if piece.kind == "plaza":
			var polygon := PackedVector2Array(piece.corners.map(func(p): return Vector2(p.x,p.z)))
			var lo := Vector2(INF,INF)
			var hi := -lo
			for p in polygon:
				lo = lo.min(p)
				hi = hi.max(p)
			for x in range(floori(lo.x),ceili(hi.x)):
				for z in range(floori(lo.y),ceili(hi.y)):
					var p := Vector3(float(x)+.37,0,float(z)+.23)
					if Geometry2D.is_point_in_polygon(Vector2(p.x,p.z),polygon) and City.covered(game,p,-.2):
						_record(probe,p,"city_samples")
		else:
			for i in piece.points.size() - 1:
				var a: Dictionary = piece.points[i]
				var b: Dictionary = piece.points[i+1]
				var steps := maxi(1,ceili((a.c as Vector3).distance_to(b.c)/.5))
				for k in steps:
					var t := (float(k)+.41)/float(steps)
					var center: Vector3 = (a.c as Vector3).lerp(b.c,t)
					var side: Vector3 = (a.n as Vector3).lerp(b.n,t)
					for sign_value in [-.6,0.0,.6]:
						_record(probe,center+side*float(piece.half)*sign_value,"city_samples")


func _controls() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(2,2)
	var transform := Transform3D(Basis.IDENTITY, Vector3(0,HEIGHT,0))
	var at := Vector2(.31,.17)
	var good := Probe.new()
	good.add_mesh(plane,transform,expected)
	var missing := Probe.new()
	var raised := Probe.new()
	raised.add_mesh(plane,Transform3D(Basis.IDENTITY, Vector3(0,HEIGHT+.03,0)),expected)
	var doubled := Probe.new()
	doubled.add_mesh(plane,transform,expected)
	doubled.add_mesh(plane,transform,expected)
	var wrong := Probe.new()
	wrong.add_mesh(plane,transform,StandardMaterial3D.new())
	var tilted := Probe.new()
	tilted.add_mesh(plane,Transform3D(Basis(Vector3.RIGHT,deg_to_rad(10)), Vector3(0,HEIGHT,0)),expected)
	for ok in [_types(good.sample(at),HEIGHT).is_empty(), _types(missing.sample(at),HEIGHT).has("Lücke"),
		_types(raised.sample(at),HEIGHT).has("Höhensprung"), _types(doubled.sample(at),HEIGHT).has("Doppelfläche"),
		_types(wrong.sample(at),HEIGHT).has("Materialwechsel"), _types(tilted.sample(at)).has("Normalsprung")]:
		if not ok:
			failures += 1
			printerr("FAIL Kontrollfehler oder intakte Kontrollfläche wurde falsch beurteilt")


func _city_contains(at: Vector3) -> bool:
	return city_polygons.any(func(poly): return Geometry2D.is_point_in_polygon(Vector2(at.x,at.z),poly))


func _check_edges(probe) -> void:
	for polygon: PackedVector2Array in city_polygons:
		for i in polygon.size():
			var a := polygon[i]
			var b := polygon[(i+1)%polygon.size()]
			var out := Vector2(b.y-a.y,a.x-b.x).normalized()
			if Geometry2D.is_polygon_clockwise(polygon): out = -out
			var steps := maxi(1,ceili(a.distance_to(b)/.4))
			for k in steps:
				var p := a.lerp(b,(float(k)+.41)/float(steps)) - out*.04
				if Geometry2D.is_point_in_polygon(p,polygon): _record(probe,Vector3(p.x,0,p.y),"edge_samples")


func _check_connections() -> void:
	var connected := {}
	var lanes: Array = game.get_meta("lane_paving_outlines")
	for i in city_polygons.size():
		if lanes.any(func(lane): return not Geometry2D.intersect_polygons(city_polygons[i],lane).is_empty()): connected[i] = true
	var changed := true
	while changed:
		changed = false
		for i in city_polygons.size():
			if connected.has(i): continue
			for j in connected.keys():
				if Geometry2D.intersect_polygons(city_polygons[i],city_polygons[j]).is_empty(): continue
				connected[i] = true
				changed = true
				break
	if connected.size() != city_polygons.size():
		failures += 1
		printerr("FAIL Abgetrennte Stadtpflasterflächen: ",city_polygons.size()-connected.size())
	counts["connected_city_pieces"] = connected.size()
	counts["city_pieces"] = city_polygons.size()


func _check_ends(probe, half_width: float) -> void:
	var cathedral := game.get_node("SchwarzeKathedrale")
	var houses: Array = cathedral.get_meta("street_sites",[]).filter(func(site): return site.get("half_size",Vector2.ZERO) != Vector2.ZERO)
	for piece in game.get_meta("city_paving").pieces:
		if piece.kind == "plaza": continue
		for endpoint in [0,piece.points.size()-1]:
			var end: Dictionary = piece.points[endpoint]
			var at: Vector3 = end.c
			var lane: Vector3 = game.arena_layout.nearest(at)
			var distance := at.distance_to(lane)
			var direction: Vector3 = end.t * (-1.0 if endpoint == 0 else 1.0)
			# Ein nach außen führendes Ende in Straßen-Nähe soll dort tatsächlich einmünden.
			if distance <= half_width or distance > half_width+4.0 or direction.dot((lane-at).normalized()) < .75: continue
			var border := at.move_toward(lane,maxf(0,distance-half_width+.2))
			var samples: Array = []
			for step in ceili(at.distance_to(border)/.1)+1: samples.append(at.move_toward(border,float(step)*.1))
			if samples.any(func(p): return City._in_houses(houses,p,.3) or game.arena_layout.divider_distance(p)<HdArena.DIVIDER_HALF_WIDTH+.3): continue
			for p in samples: _record(probe,p,"end_samples")
