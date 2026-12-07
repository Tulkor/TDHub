extends "res://tests/lib/ui_ablauf.gd"
## Lauf: einzeln (Name uigemtd)
## Modi: gemtd
## Profil: eigen
## UI-Testsuite GemTD (Ablauf in tests/lib/ui_ablauf.gd): Gems per Klick aufs Feld setzen, einen über den
## Aktionsknopf behalten (Doppelklick = eine Wahl), Pause, Spielmenü, Speichern/Weiterspielen, Abbruch in der
## Welle, Sieg/Niederlage. Ungültig: Klick neben die Karte, Klick auf einen Stein, zweiter Klick auf einen Gem.


func _init() -> void:
	modus = "gemtd"


func ungueltig(g: Node) -> void:
	var vorher: int = g.round_towers.size()
	var gems: int = g.gems_left()
	await feld_klick(g, Vector2i(-30, -30))
	check(g.round_towers.size() == vorher and g.gems_left() == gems, "Klick neben die Karte setzt nichts")
	if not g.rocks.is_empty():
		var r: Vector2i = g.rocks.keys()[0]
		await feld_klick(g, r)
		check(g.round_towers.size() == vorher, "Klick auf einen Stein setzt keinen Gem")
		await ui.taste(KEY_ESCAPE)
		check(not g.hud.leave_confirm.visible, "Esc hebt erst die Auswahl auf, öffnet nicht das Menü")


func bauen(g: Node) -> void:
	var gesetzt: Array = []
	var ab := Vector2i(6, 6)
	var n: int = g.gems_left()
	check(n > 0, "Gems zum Setzen: %d" % n)
	for i in n:
		var a: Vector2i = await freier_platz(g, func(c): return g.can_place(c), ab)
		if a.x < 0:
			check(false, "kein freier Platz für Gem %d" % (i + 1))
			break
		var vorher: int = g.round_towers.size()
		await feld_klick(g, a)
		check(g.round_towers.size() == vorher + 1, "Gem %d per Klick gesetzt auf %s" % [i + 1, a])
		gesetzt.append(a)
		ab = Vector2i(4, a.y + 4)
		if i == 0:
			await feld_klick(g, a)
			check(g.round_towers.size() == vorher + 1, "zweiter Klick auf denselben Gem setzt nichts")
	check(await ui.warte(func(): return g.stage() == g.Phase.CHOOSE, 3.0), "Wahlphase nach allen Gems")
	if gesetzt.is_empty():
		return
	await feld_klick(g, gesetzt[0])
	check(g.selected != null, "Gem per Klick ausgewählt")
	var main: BaseButton = g.hud._main_button
	check(main != null and main.is_visible_in_tree(), "Aktionsknopf sichtbar")
	pruefe_im_fenster(g.hud.actions_col, "Aktionen")
	var steine: int = g.rocks.size()
	await ui.klick(main, true)
	check(await ui.warte(func(): return g.stage() == g.Phase.WAVE, 3.0), "Doppelklick auf Behalten: Welle startet")
	check(g.rocks.size() == steine + gesetzt.size() - 1, "genau ein Gem behalten, die anderen sind Steine")
	if g.selected != null:
		await ui.taste(KEY_ESCAPE)
		check(g.selected == null and not g.hud.leave_confirm.visible, "Esc hebt die Auswahl auf")


func welle_starten(g: Node) -> void:
	await bauen(g)
