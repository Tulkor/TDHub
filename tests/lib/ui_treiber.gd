extends RefCounted
## UI-Treiber für die Oberflächentests (tests/ui_*_test.gd): findet Knöpfe über ihren Text und klickt sie
## wie ein Spieler, mit echten Mausereignissen an der Knopfmitte. Ein Knopf, der unsichtbar, gesperrt,
## außerhalb des Fensters oder von etwas anderem verdeckt ist, löst dabei nichts aus und meldet FAIL.
##   var ui := preload("res://tests/lib/ui_treiber.gd").new(self)   # self: Test mit check(cond, msg)
##   await ui.klick_text("Einzelspieler")
## Fenstergröße und UI-Größe: groesse(Vector2i(2560, 1080), 0.85); headless geht das ohne Fenster.

var test: Node
var tree: SceneTree


func _init(t: Node) -> void:
	test = t
	tree = t.get_tree()


func root() -> Window:
	return tree.root


func szene() -> Node:
	return tree.current_scene


func frames(n := 1) -> void:
	for i in n:
		await tree.process_frame


## Wartet, bis cond wahr ist (höchstens seconds, echte Zeit). Ergebnis: ob cond eintrat.
func warte(cond: Callable, seconds := 5.0) -> bool:
	var end := Time.get_ticks_msec() + int(seconds * 1000)
	while not cond.call():
		if Time.get_ticks_msec() > end:
			return false
		await tree.process_frame
	return true


## Szenenwechsel über Session.goto: Platzhalter als aktuelle Szene, damit der Test selbst stehen bleibt.
func platzhalter() -> void:
	var holder := Node.new()
	holder.name = "Platzhalter"
	root().add_child(holder)
	tree.current_scene = holder


## Wartet auf eine neue aktuelle Szene mit diesem Pfad (z. B. nach „Spielen“).
func warte_szene(path: String, seconds := 20.0) -> bool:
	return await warte(func(): return szene() != null and szene().scene_file_path == path \
			and szene().is_node_ready(), seconds)


## Fenster- und UI-Größe setzen (headless: nur der Viewport). scale = Display.ui_scale (0.5–1.0).
func groesse(size: Vector2i, scale := 1.0) -> void:
	root().size = size
	Display.ui_scale = clampf(scale, Display.UI_SCALE_MIN, Display.UI_SCALE_MAX)
	root().content_scale_factor = Display.ui_scale
	await frames(3)


## Sichtbare Fläche in UI-Koordinaten (nach Streckung und UI-Größe).
func flaeche() -> Rect2:
	return root().get_visible_rect()


## Alle Knöpfe (BaseButton) unter from (Standard: ganzer Baum), nur sichtbare, wenn nur_sichtbar.
func knoepfe(from: Node = null, nur_sichtbar := true) -> Array:
	var out: Array = []
	_sammle(from if from != null else root(), out, nur_sichtbar)
	return out


func _sammle(n: Node, out: Array, nur_sichtbar: bool) -> void:
	if n is CanvasItem and nur_sichtbar and not (n as CanvasItem).visible:
		return
	if n is CanvasLayer and nur_sichtbar and not (n as CanvasLayer).visible:
		return
	if n is BaseButton:
		out.append(n)
	for c in n.get_children():
		_sammle(c, out, nur_sichtbar)


func tr_de(t: String) -> String:
	return TranslationServer.translate(t)


func text_von(b: Node) -> String:
	var t := ""
	if "text" in b:
		t = str(b.text)
	if t == "" and "label_text" in b:  # Wc3Button malt seinen Text selbst
		t = tr_de(str(b.label_text))
	return t.strip_edges()


## Knopf mit diesem Text (deutsch oder übersetzt, Groß-/Kleinschreibung egal): erst genau, dann Anfang.
func finde(text: String, from: Node = null) -> BaseButton:
	var wanted := [norm(text), norm(TranslationServer.translate(text))]
	var list := knoepfe(from)
	for b in list:
		if norm(text_von(b)) in wanted:
			return b
	for b in list:
		var t := norm(text_von(b))
		for w in wanted:
			if w != "" and t.begins_with(w):
				return b
	for b in list:
		var tip := norm(str(b.tooltip_text))
		for w in wanted:
			if w != "" and tip.begins_with(w):
				return b
	return null


## Vergleichsform: klein, ohne Zeichen wie ◂ ▸ ◆ ✕ am Anfang und Ende.
func norm(t: String) -> String:
	var s := t.strip_edges().to_lower()
	while s.length() > 0 and not _wortzeichen(s.unicode_at(0)):
		s = s.substr(1)
	while s.length() > 0 and not _wortzeichen(s.unicode_at(s.length() - 1)):
		s = s.left(-1)
	return s


func _wortzeichen(c: int) -> bool:
	return (c >= 48 and c <= 57) or (c >= 97 and c <= 122) or c in [228, 246, 252, 223] or c > 0x24F and c < 0x2000


## Mitte eines Controls in Viewport-Koordinaten (push_input mit in_local_coords).
func mitte(c: Control) -> Vector2:
	return c.get_global_transform_with_canvas() * (c.size / 2.0)


## Liegt das Control ganz im Fenster?
func im_fenster(c: Control) -> bool:
	var xf := c.get_global_transform_with_canvas()
	var r := Rect2(xf.origin, c.size * xf.get_scale())
	return flaeche().grow(1.0).encloses(r)


## Klickt b mit echter Maus (Bewegung, Drücken, Loslassen). Ergebnis: ob b „pressed“ gemeldet hat.
## doppelt: Doppelklick (zweites Drücken mit double_click).
## Liegt b in einem ScrollContainer, wird erst dorthin gescrollt (wie mit dem Mausrad).
## Andere Controls (z. B. Lager-Kacheln) über klick_signal.
func klick(b: BaseButton, doppelt := false) -> bool:
	return await klick_signal(b, "pressed", doppelt)


## Klick auf ein beliebiges Control; Ergebnis: ob es das Signal sig gesendet hat.
func klick_signal(b: Control, sig: String, doppelt := false) -> bool:
	if b == null or not is_instance_valid(b):
		return false
	await sichtbar_scrollen(b)
	var hit := [0]
	var cb := func(_a = null): hit[0] += 1
	b.connect(sig, cb)
	var pos := mitte(b)
	if not flaeche().has_point(pos):
		return false  # die echte Maus kommt nicht außerhalb des Fensters
	var mv := InputEventMouseMotion.new()
	mv.position = pos
	mv.global_position = pos
	root().push_input(mv, true)
	await frames(1)
	for i in (2 if doppelt else 1):
		for down in [true, false]:
			if not is_instance_valid(b) and not down:
				break
			var e := InputEventMouseButton.new()
			e.button_index = MOUSE_BUTTON_LEFT
			e.position = pos
			e.global_position = pos
			e.pressed = down
			e.double_click = doppelt and i == 1 and down
			e.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
			root().push_input(e, true)
	if is_instance_valid(b) and b.is_connected(sig, cb):
		b.disconnect(sig, cb)
	await frames(2)
	return hit[0] > 0


## Scrollt alle ScrollContainer über c so, dass c sichtbar ist.
func sichtbar_scrollen(c: Control) -> void:
	var p := c.get_parent()
	var moved := false
	while p != null:
		if p is ScrollContainer:
			(p as ScrollContainer).ensure_control_visible(c)
			moved = true
		p = p.get_parent()
	if moved:
		await frames(2)


## Knopf suchen und klicken, mit check: gefunden, sichtbar, im Fenster, frei, Klick kam an.
## Kommt der Klick nicht an (Knopf verdeckt oder außerhalb), ist das ein FAIL; danach löst notlauf den Knopf
## direkt aus, damit der restliche Ablauf trotzdem geprüft wird.
func klick_text(text: String, from: Node = null, msg := "", notlauf := true) -> bool:
	var b := finde(text, from)
	var name := msg if msg != "" else "Knopf „%s“" % text
	if b == null:
		test.check(false, name + ": nicht gefunden (sichtbar: %s)" % ", ".join(knopf_texte(from).slice(0, 25)))
		return false
	if b.disabled:
		test.check(false, name + ": gesperrt")
		return false
	await sichtbar_scrollen(b)
	if not im_fenster(b):
		test.check(false, name + ": ragt aus dem Fenster %s" % str(flaeche().size))
	var ok := await klick(b)
	test.check(ok, name + " geklickt" + ("" if ok else " (verdeckt oder ohne Wirkung)"))
	if not ok and notlauf and is_instance_valid(b) and b.is_visible_in_tree() and not b.disabled:
		print("NOTLAUF %s direkt ausgelöst" % name)
		b.pressed.emit()
		await frames(2)
	return ok


## Taste drücken und loslassen (wie die Tastatur, geht durch _input/_unhandled_input).
func taste(key: Key, mods := {}) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.keycode = key
		e.physical_keycode = key
		e.pressed = down
		e.ctrl_pressed = mods.get("ctrl", false)
		e.shift_pressed = mods.get("shift", false)
		root().push_input(e, true)
	await frames(2)


## Texte aller sichtbaren Knöpfe (für Fehlermeldungen und zum Erkunden).
func knopf_texte(from: Node = null) -> PackedStringArray:
	var out := PackedStringArray()
	for b in knoepfe(from):
		var t := text_von(b)
		out.append(t if t != "" else "[%s]" % str(b.tooltip_text).left(20))
	return out


## Sichtbare, bedienbare Knöpfe, die aus dem Fenster ragen (ohne solche in Scroll-Bereichen).
func knoepfe_ausserhalb(from: Node = null) -> PackedStringArray:
	var out := PackedStringArray()
	for b in knoepfe(from):
		if b.disabled or not b.is_visible_in_tree() or b.size.x < 1 or _in_scroll(b):
			continue
		if not im_fenster(b):
			out.append("%s@%s" % [text_von(b) if text_von(b) != "" else b.name, str(b.get_global_rect())])
	return out


func _in_scroll(n: Node) -> bool:
	var p := n.get_parent()
	while p != null:
		if p is ScrollContainer:
			return true
		p = p.get_parent()
	return false


## Liegt b an seiner Mitte obenauf (bekäme dort die Maus)? Nutzt Viewport.gui_get_hovered_control().
func frei(b: Control) -> bool:
	await maus_auf(mitte(b))
	var h := root().gui_get_hovered_control()
	return h != null and (h == b or b.is_ancestor_of(h))


## Maus an eine Stelle (Viewport-Koordinaten) bewegen, über Input wie eine echte Maus.
func maus_auf(pos: Vector2) -> void:
	var win: Vector2 = root().get_final_transform() * pos
	var mv := InputEventMouseMotion.new()
	mv.position = win
	mv.global_position = win
	Input.parse_input_event(mv)
	Input.flush_buffered_events()
	await frames(1)


## Ist die Bildschirmstelle von world frei von Oberfläche (ein Klick ginge ins Spielfeld)?
func welt_frei(camera: Camera3D, world: Vector3) -> bool:
	var pos := camera.unproject_position(world)
	if camera.is_position_behind(world) or not flaeche().has_point(pos):
		return false
	await maus_auf(pos)
	return root().gui_get_hovered_control() == null


## Klick in die 3D-Welt (Bauen, Auswählen): Maus über Input an die Bildschirmstelle von world, dann Drücken
## und Loslassen. Headless kennt die Maus nur über Input, deshalb parse_input_event für die Bewegung.
func welt_klick(camera: Camera3D, world: Vector3, button := MOUSE_BUTTON_LEFT) -> void:
	var pos := camera.unproject_position(world)
	await maus_auf(pos)
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = button
		e.position = pos
		e.global_position = pos
		e.pressed = down
		e.button_mask = (MOUSE_BUTTON_MASK_LEFT if button == MOUSE_BUTTON_LEFT else MOUSE_BUTTON_MASK_RIGHT) if down else 0
		root().push_input(e, true)
	await frames(2)


## Liste der sichtbaren Knöpfe ausgeben (beim Schreiben neuer Tests).
func zeige(titel: String, from: Node = null) -> void:
	print("KNÖPFE %s: %s" % [titel, ", ".join(knopf_texte(from))])
