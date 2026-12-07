extends "res://tests/lib/ui_arena.gd"
## Lauf: einzeln (Name uisurvivors)
## Modi: survivors
## UI-Testsuite Tower Survivors (Ablauf in tests/lib/ui_arena.gd): Start, Waffe im Laden kaufen, Aufrüsten,
## Kaufen ohne Gold ändert nichts, Pause (Knopf, Leertaste), Menü, Abbruch, Sieg/Niederlage.


func _init() -> void:
	modus = "survivors"
	pause_taste = KEY_SPACE
	bekannt = [
		# Pausenknopf behält nach dem Klick den Fokus, die Leertaste geht dann an den Knopf statt ans Spiel
		"Taste Space hebt die Pause auf",
		# „Nochmal“ setzt Session.skip_setup = true und niemand setzt es zurück
		"neue Partie zeigt wieder das Startfenster",
	]


func _waffen(g: Node) -> int:
	return g.weapons.filter(func(w): return w != null).size()


func bauen(g: Node) -> void:
	var cards: Array = g.hud._offer_cards
	check(not cards.is_empty(), "Angebote im Laden")
	var gekauft := false
	for c in cards:
		var b: BaseButton = c.button
		if b.is_visible_in_tree() and not b.disabled:
			var n := _waffen(g)
			var gold: float = g.gold
			await ui.klick(b)
			check(_waffen(g) == n + 1 or g.gold < gold, "Waffe per Klick gekauft (Gold %d → %d)" % [gold, g.gold])
			gekauft = true
			break
	check(gekauft, "ein Angebot war bezahlbar")
	# Aufrüsten
	for r in g.hud._upgrade_rows:
		var b: BaseButton = r.button
		if b.is_visible_in_tree() and not b.disabled:
			var lv: int = g.upgrade_level(r.id)
			await ui.klick(b)
			check(g.upgrade_level(r.id) == lv + 1, "Aufrüsten %s per Klick (%d → %d)" % [r.id, lv, g.upgrade_level(r.id)])
			break


func ungueltig(g: Node) -> void:
	# Ohne Gold kaufen: nichts passiert
	var gold: float = g.gold
	g.gold = 0.0
	g.changed.emit()
	await ui.frames(2)
	var n := _waffen(g)
	for c in g.hud._offer_cards:
		await ui.klick(c.button)
	check(_waffen(g) == n and g.gold < 1.0, "ohne Gold: kein Kauf (Waffen %d → %d)" % [n, _waffen(g)])
	g.gold = gold
	g.changed.emit()
	await ui.frames(2)


func welle_starten(g: Node) -> void:
	Engine.time_scale = 4.0
	await ui.warte(func(): return int(g.wave) >= 1, 20.0)
	Engine.time_scale = 1.0
