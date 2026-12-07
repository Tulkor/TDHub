extends "res://tests/lib/ui_arena.gd"
## Lauf: einzeln (Name uiheroes)
## Modi: heroes
## UI-Testsuite Bollwerk (Ablauf in tests/lib/ui_arena.gd): Start, Fähigkeit per Taste, Shop über den Knopf
## öffnen und schließen, Welle früher rufen (Doppelklick = eine Welle), Pause, Menü, Abbruch, Sieg/Niederlage.


func _init() -> void:
	modus = "heroes"
	pause_taste = KEY_P
	bekannt = [
		# Startfenster höher als 900 px (UI 100 %), ohne Scrollbereich: Start und Zurück liegen unter dem Rand
		"Startfenster: alle Knöpfe im Fenster", "Knopf „Start“: ragt aus dem Fenster", "Knopf „Start“ geklickt",
		# „Nochmal“ setzt Session.skip_setup = true und niemand setzt es zurück
		"neue Partie zeigt wieder das Startfenster",
	]


func bauen(g: Node) -> void:
	# Fähigkeit 1 per Taste
	var cd0: float = g.hero.cd[0]
	await ui.taste(KEY_1)
	if g.preview_slot >= 0:
		await ui.welt_klick(g.camera, g.hero.position + Vector3(2, 0, 0))
	check(g.hero.cd[0] > cd0, "Fähigkeit 1 per Taste gewirkt (Abklingzeit %.1f)" % g.hero.cd[0])
	# Shop über den Knopf
	var shop: Node = g.hud.econ
	await ui.klick_text("Shop [B]", g.hud)
	check(shop._window.visible, "Shop offen")
	pruefe_im_fenster(shop._window, "Shop")
	await ui.klick_text("✕", shop._window)
	check(not shop._window.visible, "Shop mit ✕ geschlossen")
	await ui.taste(KEY_B)
	check(shop._window.visible, "Taste B öffnet den Shop")
	await ui.taste(KEY_B)


func welle_starten(g: Node) -> void:
	var w: int = g.wave
	var b: BaseButton = g.hud._early
	if not b.is_visible_in_tree() or b.disabled:
		await ui.warte(func(): return b.is_visible_in_tree() and not b.disabled, 5.0)
	await ui.klick(b, true)
	await ui.frames(3)
	check(g.wave == w + 1, "Doppelklick auf „Früher rufen“: genau eine Welle (%d → %d)" % [w, g.wave])
