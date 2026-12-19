extends RefCounted
## Unabhängige Stichprobe der wirklich ausgegebenen Mesh-Dreiecke, ohne Erzeuger-/Polygonlogik.
const CELL := 4.0
const EDGE_EPS := .0005
var bins := {}
var faces: Array = []


func add_mesh(mesh: Mesh, transform: Transform3D, material: Material) -> void:
	for surface in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(surface)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var ids := PackedInt32Array()
		if arrays[Mesh.ARRAY_INDEX] is PackedInt32Array:
			ids = arrays[Mesh.ARRAY_INDEX]
		if ids.is_empty():
			for i in points.size(): ids.append(i)
		for i in range(0, ids.size(), 3):
			var a := transform * points[ids[i]]
			var b := transform * points[ids[i + 1]]
			var c := transform * points[ids[i + 2]]
			var aa := Vector2(a.x, a.z)
			var bb := Vector2(b.x, b.z)
			var cc := Vector2(c.x, c.z)
			var determinant := (bb - aa).cross(cc - aa)
			if absf(determinant) < .0000001: continue # senkrechter Außenrand
			var normal := (normals[ids[i]] + normals[ids[i + 1]] + normals[ids[i + 2]]).normalized()
			var index := faces.size()
			faces.append({"a":aa, "b":bb-aa, "c":cc-aa, "den":determinant,
				"heights":Vector3(a.y,b.y-a.y,c.y-a.y), "normal":(transform.basis*normal).normalized(), "material":material})
			var lo := aa.min(bb).min(cc)
			var hi := aa.max(bb).max(cc)
			for x in range(floori(lo.x / CELL), floori(hi.x / CELL) + 1):
				for z in range(floori(lo.y / CELL), floori(hi.y / CELL) + 1):
					var key := Vector2i(x,z)
					if not bins.has(key): bins[key] = []
					bins[key].append(index)


func sample(at: Vector2) -> Dictionary:
	var result := {"count":0, "strict":0, "height":-INF, "lowest":INF, "normal":Vector3.ZERO, "material":null}
	for index in bins.get(Vector2i(floori(at.x / CELL),floori(at.y / CELL)), []):
		var f: Dictionary = faces[index]
		var delta: Vector2 = at - f.a
		var u: float = delta.cross(f.c) / float(f.den)
		var v: float = (f.b as Vector2).cross(delta) / float(f.den)
		if minf(u,minf(v,1.0-u-v)) < -.00001:
			if minf(u,minf(v,1.0-u-v)) < -.01: continue
			var a: Vector2 = f.a
			var b: Vector2 = a + f.b
			var c: Vector2 = a + f.c
			var distance := minf(at.distance_to(Geometry2D.get_closest_point_to_segment(at,a,b)),
				minf(at.distance_to(Geometry2D.get_closest_point_to_segment(at,b,c)),at.distance_to(Geometry2D.get_closest_point_to_segment(at,c,a))))
			if distance > EDGE_EPS: continue
		result.count += 1
		if minf(u,minf(v,1.0-u-v)) > .00001: result.strict += 1
		var h: Vector3 = f.heights
		var y := h.x + u * h.y + v * h.z
		result.lowest = minf(result.lowest,y)
		if y > float(result.height):
			result.height = y
			result.normal = f.normal
			result.material = f.material
	return result
