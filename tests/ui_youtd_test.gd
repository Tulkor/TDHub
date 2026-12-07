extends "res://tests/lib/ui_ablauf.gd"
## Lauf: einzeln (Name uiyoutd)
## Modi: youtd
## UI-Testsuite YouTD (Ablauf in tests/lib/ui_ablauf.gd): Element im Fenster „Elemente“ erforschen, würfeln,
## Tower aus dem Lager wählen und per Klick bauen, nächste Welle über den Knopf (Doppelklick = eine Welle).
## Ungültig: Würfeln ohne Element, Klick neben die Karte.


func _init() -> void:
	modus = "youtd"


func ungueltig(g: Node) -> void:
	var lager: int = g.stash.size()
	if g.elements.values().all(func(v): return int(v) == 0):
		await ui.klick(g.youtd_store._roll)
		check(g.stash.size() == lager, "Würfeln ohne Element: Lager unverändert")


func bauen(g: Node) -> void:
	var p: Node = g.youtd_panel
	var fenster: Control = p._buttons.elements
	if not ui.knoepfe(p).any(func(b): return ui.text_von(b) == "+"):
		await ui.klick(fenster)
	var plus := knopf_in(p, func(b): return ui.text_von(b) == "+")
	check(plus != null, "„+“ im Fenster Elemente")
	if plus == null:
		return
	var buecher: int = g.tomes
	await ui.klick(plus)
	check(g.tomes < buecher, "Element erforscht (Bücher %d → %d)" % [buecher, g.tomes])
	if ui.knoepfe(p).any(func(b): return ui.text_von(b) == "+"):
		await ui.klick(fenster)
	await ui.klick(g.youtd_store._roll)
	check(not g.stash.is_empty(), "gewürfelt: %d Tower im Lager" % g.stash.size())
	var kacheln: Array = g.youtd_store._towers.get_children().filter(func(c): return c.has_signal("clicked"))
	check(not kacheln.is_empty(), "Tower-Kacheln im Lager")
	if kacheln.is_empty():
		return
	check(await ui.klick_signal(kacheln[0], "clicked"), "Lager-Kachel geklickt")
	var id: String = g.build_id
	check(id != "", "Tower zum Bauen gewählt")
	var a: Vector2i = await freier_platz(g, func(c): return g.can_place(c) and g.build_reason(id) == "")
	check(a.x >= 0, "freier Bauplatz")
	if a.x < 0:
		return
	var n: int = g.towers.size()
	await feld_klick(g, a)
	check(g.towers.size() == n + 1, "Tower per Klick gebaut")
	await feld_klick(g, Vector2i(-30, -30))
	check(g.towers.size() == n + 1, "Klick neben die Karte baut nichts")


func welle_starten(g: Node) -> void:
	var b: BaseButton = g.youtd_panel._next
	check(b.is_visible_in_tree() and not b.disabled, "„Nächste Welle“ bereit")
	await ui.klick(b, true)
	await ui.frames(3)
	check(g.current_wave() >= 1, "Welle über den Knopf gestartet")
	if g.current_wave() > 1:
		hinweis("Doppelklick auf „Nächste Welle“ schickt %d Wellen los (gewollt wie in YouTD, oder Klickschutz?)" % g.current_wave())
