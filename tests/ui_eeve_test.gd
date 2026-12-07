extends "res://tests/lib/ui_ablauf.gd"
## Lauf: einzeln (Name uieeve)
## Modi: eevetd
## Profil: eigen
## UI-Testsuite eeveTD (Ablauf in tests/lib/ui_ablauf.gd): Barrikade per Klick bauen, Elementpunkt über „+“,
## Barrikade anklicken und über den Aktionsknopf zum Grundturm aufwerten, Level über den Knopf starten
## (Doppelklick = ein Level). Ungültig: Klick neben die Karte, zweiter Klick auf die Barrikade, „+“ ohne Punkte.


func _init() -> void:
	modus = "eevetd"


func ungueltig(g: Node) -> void:
	var n: int = g.towers.size()
	var gold: int = g.gold
	await feld_klick(g, Vector2i(-30, -30))
	check(g.towers.size() == n and g.gold == gold, "Klick neben die Karte baut nichts")


func bauen(g: Node) -> void:
	var a: Vector2i = await freier_platz(g, func(c): return g.can_build(c), Vector2i(4, 20))
	check(a.x >= 0, "freier Bauplatz auf dem Bildschirm")
	if a.x < 0:
		return
	var n: int = g.towers.size()
	var gold: int = g.gold
	await feld_klick(g, a)
	check(g.towers.size() == n + 1 and g.gold < gold, "Barrikade per Klick gebaut (Gold %d → %d)" % [gold, g.gold])
	await feld_klick(g, a)
	check(g.towers.size() == n + 1, "zweiter Klick auf die Barrikade baut nichts")
	var t: Node = g.towers.get(a)
	check(g.selected == t, "Barrikade per Klick ausgewählt")
	# Elementpunkt verteilen, danach ist „+“ ohne Punkte wirkungslos
	var p: int = g.points
	var plus := knopf_in(g.eeve_panel, func(b): return ui.text_von(b) == "+")
	check(plus != null, "„+“ für Elemente da")
	if plus != null:
		await ui.klick(plus)
		check(g.points == p - 1, "Elementpunkt verteilt (%d → %d)" % [p, g.points])
		var el: Dictionary = g.elements.duplicate()
		await ui.klick(plus)
		check(g.points == 0 and g.elements == el, "„+“ ohne Punkte ändert nichts")
	# Aufwerten über einen Aktionsknopf
	if g.selected != t:
		await feld_klick(g, a)
	var ups: Array = g.tower_options(t).filter(func(o): return o.action == "eeve_upgrade" and str(o.get("reason", "")) == "")
	check(not ups.is_empty(), "Aufwertung verfügbar")
	if not ups.is_empty():
		var b := knopf_in(g.hud.actions_col, func(x): return x.has_meta("option_id") and x.get_meta("option_id") == ups[0].id)
		if b == null:
			b = ui.finde(str(ups[0].label), g.hud.actions_col)
		check(b != null, "Knopf für %s (da: %s)" % [ups[0].label, ui.knopf_texte(g.hud.actions_col)])
		if b != null:
			await ui.klick(b)
			check(t.tower_id == ups[0].id, "aufgewertet zu %s (ist %s)" % [ups[0].id, t.tower_id])
	if g.selected != null:
		await ui.taste(KEY_ESCAPE)


func welle_starten(g: Node) -> void:
	var b: BaseButton = g.eeve_panel._next
	check(b.is_visible_in_tree(), "„Level starten“ sichtbar")
	await ui.klick(b, true)
	await ui.frames(3)
	check(g.wave_index == 0, "Doppelklick: genau Level 1 (wave_index %d)" % g.wave_index)
