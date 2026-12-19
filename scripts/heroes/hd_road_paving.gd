extends RefCounted
## Vereinigung der Lane-Fußabdrücke und des Feste-Vorplatzes, ohne innere Doppelflächen.
## Rein optisch; HdRoad/HdArena bleiben die Quelle für Bewegung und Kollision.

const HEIGHT := .005
const CORNER_SEGMENTS := 24


static func build(game, parent: Node3D, material: Material) -> MeshInstance3D:
	var polygons: Array = []
	var center := Vector2(game.fortress_pos.x, game.fortress_pos.z)
	var radius := float(game.cfg.arena.get("fortress_plaza_radius", 14.0))
	polygons.append(_circle(center, radius, 128))
	var half_width := float(game.cfg.arena.road_width) * .5
	for definition in game.cfg.arena.roads:
		var road := HdRoad.new(definition, {})
		for i in road.points.size():
			var a := Vector2(road.points[i].x, road.points[i].z)
			_join(polygons, _circle(a, half_width, CORNER_SEGMENTS))
			if i == 0:
				continue
			var b := Vector2(road.points[i - 1].x, road.points[i - 1].z)
			var side := (b - a).orthogonal().normalized() * half_width
			_join(polygons, PackedVector2Array([a + side, b + side, b - side, a - side]))
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for polygon: PackedVector2Array in polygons:
		# Das feste Lane-Netz ist ein zusammenhängender Baum mit zentralem Vorplatz.
		assert(not Geometry2D.is_polygon_clockwise(polygon), "Lane-Netz enthält ein unerwartetes Pflasterloch")
		var indices := Geometry2D.triangulate_polygon(polygon)
		assert(not indices.is_empty(), "Lane-Pflaster konnte nicht trianguliert werden")
		for i in range(0, indices.size(), 3):
			var a: Vector2 = polygon[indices[i]]
			var b: Vector2 = polygon[indices[i + 1]]
			var c: Vector2 = polygon[indices[i + 2]]
			if (b - a).cross(c - a) < 0.0:
				var swap := b
				b = c
				c = swap
			for at: Vector2 in [a, b, c]:
				surface.set_normal(Vector3.UP)
				surface.add_vertex(Vector3(at.x, HEIGHT, at.y))
	surface.index()
	var node := MeshInstance3D.new()
	node.name = "FortressLightPaving"
	node.mesh = surface.commit()
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.set_meta("paving_outlines", polygons)
	node.set_meta("plaza_radius", radius)
	parent.add_child(node)
	game.set_meta("lane_paving_outlines", polygons)
	return node


static func _circle(center: Vector2, radius: float, count: int) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in count:
		var angle := TAU * float(i) / float(count)
		points.append(center + Vector2(cos(angle), sin(angle)) * radius)
	return points


static func _join(polygons: Array, polygon: PackedVector2Array) -> void:
	var i := 0
	while i < polygons.size():
		var joined := Geometry2D.merge_polygons(polygons[i], polygon)
		if joined.size() == 1:
			polygon = joined[0]
			polygons.remove_at(i)
			i = 0
		else:
			i += 1
	polygons.append(polygon)
