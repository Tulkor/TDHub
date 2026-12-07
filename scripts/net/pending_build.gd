class_name PendingBuild
extends Node3D
## Koop-Mitspieler: sofortige Vorschau für eigene Bauaufträge, bis der Host sie bestätigt („Latency Hiding“
## wie bei Factorio). Der Gem wird erst beim Host gewürfelt, deshalb zeigt die Vorschau einen neutralen
## leuchtenden Block auf dem Bauplatz. Verschwindet, sobald der Tower im Stand vom Host steht
## (coop_sync.gd → apply_state → confirm), oder nach TIMEOUT Sekunden, falls der Host abgelehnt hat.

const TIMEOUT := 2.0
const COLOR := Color(0.13, 0.77, 0.93)   ## Cyan des Arcade-Stils (UiTheme.CYAN)

var board: Board3D
var _items: Dictionary = {}   ## Anker -> [Knoten, Ortszeit in ms]
var _mat: StandardMaterial3D
var _t := 0.0


func _ready() -> void:
	_mat = StandardMaterial3D.new()
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat.albedo_color = Color(COLOR, 0.35)
	_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat.no_depth_test = false


## Vorschau für einen Gem mit Anker a.
func add(a: Vector2i) -> void:
	remove(a)
	var root := Node3D.new()
	var center := Board3D.footprint_center(a)
	var width := Board3D.CELL * Board3D.TOWER_CELLS
	var box := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(width * 0.7, 0.45, width * 0.7)
	box.mesh = mesh
	box.material_override = _mat
	box.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	box.position.y = 0.25
	root.add_child(box)
	var frame := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * width
	frame.mesh = plane
	var fm := ShaderMaterial.new()
	fm.shader = VisualFx.BUILD
	fm.set_shader_parameter("valid", true)
	fm.set_shader_parameter("valid_color", Color(COLOR, 0.45))
	frame.material_override = fm
	frame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	frame.position.y = 0.06
	root.add_child(frame)
	root.position = Board3D.to_3d(center, board.ground_y(center) if board != null else 0.0)
	add_child(root)
	_items[a] = [root, Time.get_ticks_msec()]


func remove(a: Vector2i) -> void:
	if _items.has(a):
		_items[a][0].queue_free()
		_items.erase(a)


func clear() -> void:
	for a in _items.keys():
		remove(a)


func count() -> int:
	return _items.size()


## Liegt ein Bauplatz mit Anker a auf einer Vorschau (dann nicht noch einmal schicken)?
func covers(a: Vector2i) -> bool:
	for b: Vector2i in _items:
		if absi(a.x - b.x) < Board3D.TOWER_CELLS and absi(a.y - b.y) < Board3D.TOWER_CELLS:
			return true
	return false


## Vorschauen entfernen, deren Gem jetzt steht (done(Anker) = true).
func confirm(done: Callable) -> void:
	for a in _items.keys():
		if done.call(a):
			remove(a)


func _process(delta: float) -> void:
	if _items.is_empty():
		return
	_t += delta / maxf(Engine.time_scale, 0.01)
	_mat.albedo_color.a = 0.25 + 0.15 * sin(_t * TAU * 1.5)
	var now := Time.get_ticks_msec()
	for a in _items.keys():
		if now - int(_items[a][1]) > int(TIMEOUT * 1000.0):
			remove(a)
