extends RefCounted
## Dauerhafte eeve-Effekte: Shaderanimation statt Prozess je Tower, keine Zusatzlichter.
## Maximale Höhe 1,9 CELL; acht Partikel auf Hoch, vier auf Niedrig.

const SHADER := preload("res://assets/shaders/tower_element.gdshader")
const KINDS := {"storm_cloud": 0, "radiating_cloud": 1, "tornado": 2, "natural_maelstrom": 3, "ball_lightning": 4, "geyser": 5, "small_geyser": 5, "lightning_field": 6}


class LiveParticles extends GPUParticles3D:
	func _ready() -> void:
		Display.quality_changed.connect(_quality)
		_quality()

	func _quality() -> void:
		amount = 4 if Display.quality == Display.LOW else 8


static func make(id: String) -> Node3D:
	var root := Node3D.new()
	root.name = "ElementEffekt"
	if not KINDS.has(id):
		return root
	var kind: int = KINDS[id]
	var cell := Board3D.CELL
	var colors := [Color("5d7696"), Color("fff2aa"), Color("b4c9c2"), Color("5fcf9a"), Color("79cfff"), Color("4aa6ee"), Color("70bbff")]
	var mat := _material(kind, 0, colors[kind], 1.0)
	if kind <= 1:
		# Wolke aus fünf Billboards um 1,4 CELL Höhe, oben hell, Unterseite dunkel (Shader)
		var mesh := QuadMesh.new()
		mesh.size = Vector2(1.6, 0.9) * cell
		for i in 5:
			var cloud := _mesh(root, mesh, mat)
			var a := i * 2.4
			var r := 0.0 if i == 0 else 0.32
			cloud.position = Vector3(cos(a) * r, 1.38 + (0.0 if i == 0 else -0.1 + 0.06 * (i % 2)), sin(a) * r * 0.8) * cell
			cloud.scale = Vector3.ONE * (1.0 if i == 0 else 0.78)
	elif kind == 3:
		# Mahlstrom: Spiralscheibe und darüber ein offener Trichter mit hellem Gischtrand
		var plane := PlaneMesh.new()
		plane.size = Vector2.ONE * cell * 1.8
		_mesh(root, plane, mat).position.y = cell * 0.04
		var funnel := _cylinder(cell * 0.5, cell * 0.85, cell * 0.22)
		var wall := _mesh(root, funnel, _material(kind, 1, colors[kind], funnel.height))
		wall.position.y = funnel.height * 0.5 + cell * 0.02
	elif kind == 6:
		# Blitzfeld: Bodenscheibe und drei stehende, gekreuzte Bogenflächen
		var plane := PlaneMesh.new()
		plane.size = Vector2.ONE * cell * 1.8
		_mesh(root, plane, mat).position.y = cell * 0.04
		var quad := QuadMesh.new()
		quad.size = Vector2(1.7, 1.0) * cell
		for i in 3:
			var arc := _mesh(root, quad, _material(kind, i + 1, colors[kind], 1.0))
			arc.position.y = quad.size.y * 0.5
			arc.rotation.y = i * PI / 3.0
	elif kind == 4:
		var sphere := SphereMesh.new()
		sphere.radius = cell * 0.42
		sphere.height = cell * 0.84
		sphere.radial_segments = 12
		sphere.rings = 6
		_mesh(root, sphere, mat).position.y = cell * 1.1
	elif kind == 2:
		# Tornado: hoher Trichter, gegenläufiger dunkler Kern, Staubwirbel am Fuß; nach oben heller (Shader)
		var outer := _cylinder(cell * 1.85, cell * 0.7, cell * 0.1)
		_mesh(root, outer, _material(kind, 0, colors[kind], outer.height)).position.y = outer.height * 0.5
		var core := _cylinder(cell * 1.5, cell * 0.32, cell * 0.06)
		_mesh(root, core, _material(kind, 1, colors[kind], core.height)).position.y = core.height * 0.5
		var dust := PlaneMesh.new()
		dust.size = Vector2.ONE * cell * 1.3
		_mesh(root, dust, _material(kind, 2, Color("9a8a70"), 1.0)).position.y = cell * 0.04
	else:
		# Geysir: hohe Säule, oben Schaum, dazu ein Becken mit Wellenringen
		var column := _cylinder(cell * 1.85, cell * 0.2, cell * 0.3)
		_mesh(root, column, _material(kind, 0, colors[kind], column.height)).position.y = column.height * 0.5
		var pool := PlaneMesh.new()
		pool.size = Vector2.ONE * cell * 1.3
		_mesh(root, pool, _material(kind, 1, colors[kind], 1.0)).position.y = cell * 0.04
	if kind in [2, 5]:
		_particles(root, kind, Color("6b5a44") if kind == 2 else Color("e8f6ff"))
	if id == "small_geyser":
		root.scale *= 0.65
	return root


static func _material(kind: int, part: int, tint: Color, height: float) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	mat.set_shader_parameter("kind", kind)
	mat.set_shader_parameter("part", part)
	mat.set_shader_parameter("tint", tint)
	mat.set_shader_parameter("height", height)
	mat.set_shader_parameter("phase", 0.5)
	return mat


static func _cylinder(height: float, top: float, bottom: float) -> CylinderMesh:
	var cylinder := CylinderMesh.new()
	cylinder.height = height
	cylinder.top_radius = top
	cylinder.bottom_radius = bottom
	cylinder.radial_segments = 18
	cylinder.rings = 8
	cylinder.cap_top = false
	cylinder.cap_bottom = false
	return cylinder


static func _mesh(parent: Node3D, mesh: Mesh, mat: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node


static func _particles(parent: Node3D, kind: int, color: Color) -> void:
	var node := LiveParticles.new()
	node.amount = 4 if Display.quality == Display.LOW else 8
	node.lifetime = 1.0
	node.visibility_aabb = AABB(Vector3(-1, 0, -1) * Board3D.CELL, Vector3(2, 1.9, 2) * Board3D.CELL)
	var mesh := SphereMesh.new()
	mesh.radius = Board3D.CELL * (0.045 if kind == 2 else 0.035)
	mesh.height = mesh.radius * 2.0
	mesh.radial_segments = 4
	mesh.rings = 2
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	mesh.material = mat
	node.draw_pass_1 = mesh
	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	process.emission_ring_axis = Vector3.UP
	process.emission_ring_radius = Board3D.CELL * 0.3
	process.emission_ring_inner_radius = Board3D.CELL * 0.1
	process.direction = Vector3.UP
	process.spread = 12.0
	process.initial_velocity_min = Board3D.CELL * 0.5
	process.initial_velocity_max = Board3D.CELL * (1.2 if kind == 2 else 1.6)
	process.gravity = Vector3.ZERO
	process.orbit_velocity_min = 0.4 if kind == 2 else 0.0
	process.orbit_velocity_max = process.orbit_velocity_min
	node.process_material = process
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
