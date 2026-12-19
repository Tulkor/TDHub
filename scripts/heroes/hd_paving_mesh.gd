extends RefCounted
## Pflasterkonturen in kleinen Zellen exakt schneiden statt Delaunay-Dreiecke über Lücken zu raten.
## Eine Oberfläche, geteilte Welthöhen, Außenkanten nur am wirklichen Rand.
const STEP := 1.5
const SKIRT := .14


static func build(polygons: Array, exclusions: Array, height: Callable) -> ArrayMesh:
	var cells := {}
	for i in polygons.size():
		var lo := Vector2(INF, INF)
		var hi := -lo
		for p: Vector2 in polygons[i]:
			lo = lo.min(p)
			hi = hi.max(p)
		for x in range(floori(lo.x / STEP), floori(hi.x / STEP) + 1):
			for z in range(floori(lo.y / STEP), floori(hi.y / STEP) + 1):
				var key := Vector2i(x, z)
				if not cells.has(key): cells[key] = []
				cells[key].append(i)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for cell: Vector2i in cells:
		var origin := Vector2(cell) * STEP
		var square := PackedVector2Array([origin, origin + Vector2(STEP, 0), origin + Vector2(STEP, STEP), origin + Vector2(0, STEP)])
		var fragments: Array = []
		for i in cells[cell]:
			for clipped in Geometry2D.intersect_polygons(square, polygons[i]):
				_merge(fragments, clipped)
		for exclusion: PackedVector2Array in exclusions:
			var kept: Array = []
			for fragment in fragments:
				kept.append_array(Geometry2D.clip_polygons(fragment, exclusion))
			fragments = kept
		for fragment: PackedVector2Array in fragments:
			assert(not Geometry2D.is_polygon_clockwise(fragment), "Pflasterloch innerhalb einer Rasterzelle")
			var ids := Geometry2D.triangulate_polygon(fragment)
			for id in ids:
				var p: Vector2 = fragment[id]
				st.set_normal(Vector3.UP)
				st.add_vertex(Vector3(p.x, height.call(p), p.y))
			for i in fragment.size():
				var a := fragment[i]
				var b := fragment[(i + 1) % fragment.size()]
				var mid := (a + b) * .5
				var out := Vector2(b.y - a.y, a.x - b.x).normalized()
				# Zellgrenzen und abgeschnittene Lane-Anschlüsse bekommen keine senkrechte Innenwand.
				if _inside(mid + out * .04, polygons, cells) or _inside(mid + out * .04, exclusions, {}): continue
				var a3 := Vector3(a.x, height.call(a), a.y)
				var b3 := Vector3(b.x, height.call(b), b.y)
				st.set_normal(Vector3(out.x, 0, out.y))
				for p in [a3, b3, a3 - Vector3.UP * SKIRT, b3, b3 - Vector3.UP * SKIRT, a3 - Vector3.UP * SKIRT]:
					st.add_vertex(p)
	st.index()
	return st.commit()


static func _inside(at: Vector2, polygons: Array, cells: Dictionary) -> bool:
	var ids: Array = cells.get(Vector2i(floori(at.x / STEP), floori(at.y / STEP)), []) if not cells.is_empty() else range(polygons.size())
	for i in ids:
		if Geometry2D.is_point_in_polygon(at, polygons[i]): return true
	return false


static func _merge(fragments: Array, polygon: PackedVector2Array) -> void:
	var i := 0
	while i < fragments.size():
		var joined := Geometry2D.merge_polygons(fragments[i], polygon)
		if joined.size() == 1:
			polygon = joined[0]
			fragments.remove_at(i)
			i = 0
		else:
			i += 1
	fragments.append(polygon)
