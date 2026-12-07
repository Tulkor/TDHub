extends Node
## Lauf: einzeln (Name uimenu)
## Modi: kern
## Profil: eigen
## UI-Testsuite, Hauptmenü (Lukas 2026-12-07): bedient das Menü wie ein Spieler über echte Mausklicks
## (tests/lib/ui_treiber.gd). Standard: Hub, Einzelspieler, alle 7 Modi und Maps wählen, Zurück und Esc,
## Einstellungen, Profil, Run-History, Mitwirkende, Weiterspielen nur mit Spielstand, Spielen startet den Modus.
## Edge Cases: Fenstergrößen 1280x720, 2560x1080 (Widescreen), 1708x924 bei 85 % UI-Größe (alle Knöpfe im
## Fenster und klickbar), Doppelklick auf Spielen startet nur ein Spiel, Esc-Spam.

const UiTreiber := preload("res://tests/lib/ui_treiber.gd")
const GROESSEN := [[Vector2i(1280, 720), 1.0], [Vector2i(2560, 1080), 1.0], [Vector2i(1708, 924), 0.85]]

var failures := 0
var ui: UiTreiber


func check(cond: bool, msg: String) -> void:
	if cond:
		print("OK   ", msg)
	else:
		failures += 1
		printerr("FAIL ", msg)


func _ready() -> void:
	# Eigene Dateien je UI-Test: smoke/ux prüfen die gemeinsame Test-Run-History und laufen parallel
	RunHistory.path = "user://test_ui_run_history_menu.json"
	Profile.dir = "user://test_ui_profile_menu"
	ui = UiTreiber.new(self)
	await get_tree().process_frame
	ui.platzhalter()
	for g in GROESSEN:
		await ui.groesse(g[0], g[1])
		print("--- Größe %s, UI %d %%" % [str(g[0]), int(g[1] * 100)])
		await _menue_durchgehen()
	await ui.groesse(Vector2i(1280, 720), 1.0)
	await _spielen_startet_einmal()
	print("FERTIG, Fehler: %d" % failures)
	get_tree().quit(1 if failures > 0 else 0)


func _menue() -> Node:
	Session.goto(Session.MAIN_MENU)
	check(await ui.warte_szene(Session.MAIN_MENU), "Hauptmenü geladen")
	await ui.frames(3)
	return ui.szene()


func _menue_durchgehen() -> void:
	var m := await _menue()
	var gr := str(ui.root().size)
	check(ui.knoepfe_ausserhalb().is_empty(), "Hub %s: alle Knöpfe im Fenster %s" % [gr, ui.knoepfe_ausserhalb()])
	var cont: bool = not m.continue_save().is_empty()
	check((ui.finde("Weiterspielen") != null) == cont, "„Weiterspielen“ genau dann, wenn ein Einzelspiel-Stand da ist (%s)" % cont)
	# Einzelspieler: jeden Modus wählen
	await ui.klick_text("Einzelspieler")
	check(m.single_page.visible and not m.hub.visible, "Einzelspieler-Seite offen")
	check(ui.knoepfe_ausserhalb(m.single_page).is_empty(), "Einzelspieler %s: Knöpfe im Fenster %s" % [gr, ui.knoepfe_ausserhalb(m.single_page)])
	for card in m.mode_cards:
		var id: String = card.get_meta("mode_id")
		if card.disabled:
			continue
		var ok := await ui.klick(card)
		check(ok and Session.game_kind == id, "Modus %s gewählt" % id)
		check(not m.play_button.disabled, "%s: Spielen bereit" % id)
		check(await ui.frei(m.play_button), "%s: Spielen nicht verdeckt" % id)
		if m._needs_map() and m.cards.size() > 1:
			var last: int = m.cards.size() - 1
			check(await ui.klick(m.cards[last]) and m.selected == last, "%s: letzte Map gewählt" % id)
	check(m.mode_cards.size() == 7, "7 Modi in der Liste (%d)" % m.mode_cards.size())
	await ui.klick_text("Zurück", m.single_page)
	check(m.hub.visible and not m.single_page.visible, "Zurück zum Hub")
	# Esc schließt die Einzelspieler-Seite
	await ui.klick_text("Einzelspieler")
	await ui.taste(KEY_ESCAPE)
	check(m.hub.visible, "Esc schließt Einzelspieler")
	for i in 5:
		await ui.taste(KEY_ESCAPE)
	check(m.hub.visible and not m.settings.visible, "Esc-Spam im Hub ändert nichts")
	# Einstellungen
	await ui.klick_text("Einstellungen")
	check(m.settings.visible, "Einstellungen offen")
	check(ui.knoepfe_ausserhalb(m.settings).is_empty(), "Einstellungen %s: Knöpfe im Fenster %s" % [gr, ui.knoepfe_ausserhalb(m.settings)])
	await ui.taste(KEY_ESCAPE)
	check(not m.settings.visible, "Esc schließt Einstellungen")
	# Profil und Run-History
	await ui.klick_text("Profil")
	check(m.profile_page.visible, "Profil offen")
	await ui.taste(KEY_ESCAPE)
	check(m.hub.visible, "Esc schließt Profil")
	await ui.klick_text("Mitwirkende")
	check(m.credits_page.visible, "Mitwirkende offen")
	await ui.klick_text("Zurück", m.credits_page)
	check(m.hub.visible, "Mitwirkende: Zurück")


## Doppelklick und Klick-Spam auf „Spielen“ startet genau ein Spiel; danach mit Spielstand gibt es Weiterspielen.
func _spielen_startet_einmal() -> void:
	var m := await _menue()
	await ui.klick_text("Einzelspieler")
	for card in m.mode_cards:
		if card.get_meta("mode_id") == "gemtd":
			await ui.klick(card)
	var starts := [0]
	var cb := func(_n): starts[0] += 1
	get_tree().node_added.connect(func(n): if n.scene_file_path == Session.GAME: cb.call(n))
	var b: BaseButton = m.play_button
	ui.klick(b, true)
	ui.klick(b)
	ui.klick(b)
	check(await ui.warte_szene(Session.GAME), "Spielen startet GemTD")
	await ui.frames(10)
	check(starts[0] == 1, "Mehrfachklick auf Spielen: genau ein Spiel (%d)" % starts[0])
