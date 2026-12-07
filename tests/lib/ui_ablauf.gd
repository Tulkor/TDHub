extends Node
## Gemeinsamer Ablauf der UI-Tests je Modus (tests/ui_<modus>_test.gd erben davon und füllen die Haken).
## Alles läuft über die Oberfläche wie bei einem Spieler (tests/lib/ui_treiber.gd): Modus im Menü wählen,
## Spielen, Startfenster bestätigen, bauen/kaufen, Pause, Spielmenü, Speichern und Weiterspielen, Abbruch
## mitten in der Welle, Sieg- und Niederlage-Bildschirm. Edge Cases: Fenstergrößen und 85 % UI-Größe,
## Klick-Spam, ungültige Aktionen, Esc-Spam.
## Nur Sieg und Niederlage werden direkt ausgelöst (eine ganze Partie dauert zu lange), ihr Bildschirm wird
## dann wieder über die Oberfläche bedient.

const UiTreiber := preload("res://tests/lib/ui_treiber.gd")
## Fenstergrößen der Edge Cases: Standard, Widescreen 21:9, Laptop bei 85 % UI-Größe.
const GROESSEN := [[Vector2i(1280, 720), 1.0], [Vector2i(2560, 1080), 1.0], [Vector2i(1708, 924), 0.85]]

var failures := 0
var ui: UiTreiber
var modus := ""        ## Modus-Id aus data/modes.json
var szene_pfad := ""   ## Szene des Modus (Database.mode(modus).scene)
## Bekannte, noch offene Spielfehler: Prüfungen, deren Text eins davon enthält, melden BEKANNT statt FAIL
## (der Test bleibt grün, der Fehler steht im Log und in docs/claude/werkzeuge.md). Wird so eine Prüfung grün, meldet
## der Test BEHOBEN, dann den Eintrag hier entfernen.
var bekannt: Array = []


## Auffälligkeit, die kein klarer Fehler ist (Absicht unklar): steht im Log, der Test bleibt grün.
func hinweis(msg: String) -> void:
	print("HINWEIS [%s] %s" % [modus, msg])


func check(cond: bool, msg: String) -> void:
	var known := bekannt.any(func(k): return k in msg)
	if cond:
		print(("BEHOBEN? [%s] %s (aus bekannt entfernen)" if known else "OK   [%s] %s") % [modus, msg])
	elif known:
		print("BEKANNT [%s] %s" % [modus, msg])
	else:
		failures += 1
		printerr("FAIL [%s] %s" % [modus, msg])


func _ready() -> void:
	# Eigene Dateien je UI-Test: smoke/ux prüfen die gemeinsame Test-Run-History und laufen parallel
	RunHistory.path = "user://test_ui_run_history_" + modus + ".json"
	Profile.dir = "user://test_ui_profile_" + modus
	szene_pfad = str(Database.mode(modus).get("scene", ""))
	ui = UiTreiber.new(self)
	await get_tree().process_frame
	ui.platzhalter()
	await ui.groesse(GROESSEN[0][0], GROESSEN[0][1])
	await ablauf()
	await ui.groesse(GROESSEN[0][0], GROESSEN[0][1])
	print("FERTIG [%s], Fehler: %d" % [modus, failures])
	Engine.time_scale = 1.0
	get_tree().paused = false
	get_tree().quit(1 if failures > 0 else 0)


## Ganzer Ablauf; Modi mit anderem Spielverlauf überschreiben einzelne Schritte.
func ablauf() -> void:
	var g := await starte_ueber_menue()
	if g == null:
		return
	await startfenster(g)
	await groessen_pruefen(g, "Start")
	await ungueltig(g)
	await bauen(g)
	await pause(g)
	await spielmenue(g)
	g = await speichern_und_weiterspielen(g)
	if g == null:
		return
	await welle_laeuft(g)
	await groessen_pruefen(g, "Welle")
	await abbruch_in_welle(g)
	await ende(false)
	await ende(true)


# --- Haken je Modus ---------------------------------------------------------------------------------------

## Startfenster vor Runde 1 bestätigen (Schwierigkeit usw.).
func startfenster(g: Node) -> void:
	await ui.frames(3)
	await ui.klick_text("Los geht's")
	check(await ui.warte(func(): return g.setup_done, 3.0), "Startfenster bestätigt")


## Knoten des Spielmenüs (Esc/„Menü“).
func menue_knoten(g: Node) -> Node:
	return g.hud.leave_confirm


## Zeigt das Spiel gerade sein Startfenster (vor Runde 1)?
func startfenster_offen(g: Node) -> bool:
	return not g.setup_done


## Nach „Nochmal“ in der neuen Partie zurück ins Hauptmenü.
func nach_nochmal(_g: Node) -> void:
	await ui.klick_text("Zurück zum Menü")


## Einmal bauen und (wo möglich) upgraden, über Klicks.
func bauen(_g: Node) -> void:
	pass


## Ungültige Aktionen: dürfen nichts verändern.
func ungueltig(_g: Node) -> void:
	pass


## Startet die Welle über die Oberfläche (Knopf „Level starten“, „Nächste Welle“ …).
func welle_starten(_g: Node) -> void:
	pass


## Ist gerade eine Welle unterwegs?
func in_welle(g: Node) -> bool:
	return g.stage() == g.Phase.WAVE


## Bringt das Spiel in eine laufende Welle, dann Tempo-Spam (der letzte Klick gilt).
func welle_laeuft(g: Node) -> void:
	if not in_welle(g):
		await welle_starten(g)
	check(await ui.warte(func(): return in_welle(g), 5.0), "Welle läuft")
	var x := "x" if ui.finde("4x", g.hud) != null else "×" if ui.finde("4×", g.hud) != null else ""
	if x == "":
		return
	for t in ["2", "4", "1", "4", "2", "4"]:
		await ui.klick_text(t + x, g.hud)
	check(is_equal_approx(Engine.time_scale, 4.0), "Tempo-Spam: letzter Klick gilt (4x, ist %.1f)" % Engine.time_scale)


## Sieg oder Niederlage auslösen (direkt, die Oberfläche danach testet ende()).
func beende(g: Node, sieg: bool) -> void:
	g._finish(g.Phase.VICTORY if sieg else g.Phase.GAME_OVER)


## Der Ende-Bildschirm ist sichtbar.
func ende_sichtbar(g: Node) -> bool:
	return g.hud.game_over.visible


## Knopf auf dem Ende-Bildschirm, der ins Hauptmenü führt, und der für eine neue Runde.
func ende_knoepfe() -> Array:
	return ["Hauptmenü", "Nochmal spielen"]


## Pause über Knopf und Taste P.
func pause(g: Node) -> void:
	var hud: Node = g.hud
	var b: BaseButton = hud.pause_button
	check(await ui.klick(b), "Pausenknopf geklickt")
	check(get_tree().paused and hud.user_paused, "Pause an")
	await ui.taste(KEY_P)
	check(not get_tree().paused and not hud.user_paused, "Taste P: Pause aus")
	# Edge: schneller Mehrfachklick auf Pause, gerade Anzahl = am Ende wieder an derselben Stelle
	for i in 6:
		await ui.klick(b)
	check(not get_tree().paused, "6× Pause geklickt: läuft wieder")
	await ui.taste(KEY_P)
	check(get_tree().paused, "Taste P: Pause an")
	await ui.taste(KEY_P)


## Spielmenü (Esc/Menü): Weiterspielen, Einstellungen, Esc-Spam.
func spielmenue(g: Node) -> void:
	var hud: Node = g.hud
	await ui.klick_text("Menü", hud)
	check(hud.leave_confirm.visible, "Menü offen")
	pruefe_im_fenster(hud.leave_confirm, "Spielmenü")
	await ui.klick_text("Einstellungen", hud.leave_confirm)
	check(hud.settings_panel.visible, "Einstellungen aus dem Spielmenü")
	pruefe_im_fenster(hud.settings_panel, "Einstellungen im Spiel")
	await ui.taste(KEY_ESCAPE)
	check(not hud.settings_panel.visible, "Esc schließt Einstellungen")
	if hud.leave_confirm.visible:
		await ui.klick_text("Weiterspielen", hud.leave_confirm)
	check(not hud.leave_confirm.visible, "Weiterspielen schließt das Menü")
	# Esc öffnet das Menü (die erste hebt ggf. noch eine Auswahl auf)
	for i in 3:
		if not hud.leave_confirm.visible:
			await ui.taste(KEY_ESCAPE)
	check(hud.leave_confirm.visible, "Esc öffnet das Menü")
	# Edge: Esc-Spam, gerade Anzahl: Menü bleibt offen, danach schließt eine Esc es
	for i in 6:
		await ui.taste(KEY_ESCAPE)
	check(hud.leave_confirm.visible, "6× Esc: Menü weiter offen")
	await ui.taste(KEY_ESCAPE)
	check(not hud.leave_confirm.visible, "Esc schließt das Menü")


## Speichern und verlassen, dann im Hauptmenü „Weiterspielen“: gleicher Stand (Welle, Gold, Tower).
## Laufen andere Tests parallel, kann deren Spielstand jünger sein; dann über „Spiel laden“ den eigenen.
func speichern_und_weiterspielen(g: Node) -> Node:
	var vorher := stand(g)
	await ui.klick_text("Menü", g.hud)
	await ui.klick_text("Speichern und verlassen", menue_knoten(g))
	check(await ui.warte_szene(Session.MAIN_MENU), "gespeichert, zurück im Hauptmenü")
	var id := Session.save_id
	check(id != "" and FileAccess.file_exists(SaveGame.path_for(id)), "Spielstand liegt vor (%s)" % id)
	# Parallel laufende Tests speichern auch: lädt der Klick einen fremden Stand, zurück ins Menü und nochmal
	for versuch in 3:
		await ui.frames(3)
		if await _lade_eigenen(ui.szene(), id) and Session.save_id == id:
			break
		print("HINWEIS fremder Spielstand geladen (%s statt %s), nochmal" % [Session.save_id, id])
		Session.goto(Session.MAIN_MENU)
		await ui.warte_szene(Session.MAIN_MENU)
	if ui.szene() == null or ui.szene().scene_file_path != szene_pfad:
		check(false, "Weiterspielen lädt den Modus (geladen: %s, Stand %s statt %s)" % [ui.szene().scene_file_path if ui.szene() else "nichts", Session.save_id, id])
		return null
	await ui.frames(5)
	var neu: Node = ui.szene()
	check(Session.save_id == id, "der eigene Spielstand ist geladen")
	check(stand(neu) == vorher, "Weiterspielen: gleicher Stand %s / vorher %s" % [stand(neu), vorher])
	neu.add_to_group("ui_test_spiel")
	return neu


## Im Hauptmenü m den Spielstand id laden: „Weiterspielen“, wenn er der jüngste ist, sonst über „Spiel laden“.
## Ergebnis: ob danach eine neue Szene läuft (welcher Stand, prüft der Aufrufer über Session.save_id).
func _lade_eigenen(m: Node, id: String) -> bool:
	var alt := m.get_instance_id()  # vor dem Klick merken, danach ist m freigegeben
	if str(m.continue_save().get("id", "")) == id and ui.finde("Weiterspielen") != null:
		await ui.klick_text("Weiterspielen")
	else:
		print("HINWEIS jüngerer Spielstand eines anderen Tests, lade über „Spiel laden“")
		await ui.klick_text("Spiel laden")
		m.loader.refresh()
		var ids: Array = SaveGame.list().map(func(e): return str(e.id))
		var i := ids.find(id)
		var cards: Array = m.loader._list.get_children()
		check(i >= 0 and i < cards.size(), "eigener Spielstand in der Liste")
		if i < 0 or i >= cards.size():
			return false
		await ui.klick_text("Laden", cards[i])
	return await ui.warte(func(): return ui.szene() != null and ui.szene().get_instance_id() != alt 			and ui.szene().is_node_ready(), 60.0)


## Mitten in der Welle ohne Speichern verlassen: zurück im Menü, Tempo und Pause zurückgesetzt.
func abbruch_in_welle(g: Node) -> void:
	await ui.klick_text("Menü", g.hud)
	await ui.klick_text("Ohne Speichern verlassen", g.hud.leave_confirm)
	check(await ui.warte_szene(Session.MAIN_MENU), "Abbruch in der Welle: Hauptmenü")
	await ui.frames(5)
	check(is_equal_approx(Engine.time_scale, 1.0) and not get_tree().paused, "nach Abbruch: Tempo 1, keine Pause")


## Sieg/Niederlage-Bildschirm: Knöpfe im Fenster, Hauptmenü bzw. Nochmal spielen funktionieren.
func ende(sieg: bool) -> void:
	var g := await starte_ueber_menue()
	if g == null:
		return
	await startfenster(g)
	beende(g, sieg)
	var name := "Sieg" if sieg else "Niederlage"
	check(await ui.warte(func(): return ende_sichtbar(g), 5.0), name + "-Bildschirm sichtbar")
	for gr in GROESSEN:
		await ui.groesse(gr[0], gr[1])
		pruefe_im_fenster(null, "%s %s @%d%%" % [name, str(gr[0]), int(gr[1] * 100)])
	await ui.groesse(GROESSEN[0][0], GROESSEN[0][1])
	var kn := ende_knoepfe()
	if sieg:
		# Edge: Doppelklick auf „Nochmal spielen“ startet nur eine neue Partie
		var b := ui.finde(kn[1])
		check(b != null, "„%s“ da" % kn[1])
		if b != null:
			var alt := g.get_instance_id()
			await ui.klick(b, true)
			check(await ui.warte(func(): return ui.szene() != null and ui.szene().get_instance_id() != alt 					and ui.szene().scene_file_path == szene_pfad, 20.0), "Nochmal spielen: neue Partie")
			await ui.frames(5)
			check(get_tree().get_nodes_in_group("ui_test_spiel").size() <= 1, "nur eine Partie offen")
			await nach_nochmal(ui.szene())
			check(await ui.warte_szene(Session.MAIN_MENU), "aus der neuen Partie zurück ins Hauptmenü")
			# Danach startet der Modus aus dem Menü wieder mit Startfenster (kein Überspringen hängen geblieben)
			var g2 := await starte_ueber_menue()
			if g2 != null:
				check(startfenster_offen(g2), "nach „Nochmal“ und Menü: neue Partie zeigt wieder das Startfenster")
	else:
		await ui.klick_text(kn[0])
		check(await ui.warte_szene(Session.MAIN_MENU), name + ": Hauptmenü")


# --- Bausteine -------------------------------------------------------------------------------------------

## Hauptmenü → Einzelspieler → Modus → Spielen. Ergebnis: das Spiel (aktuelle Szene) oder null.
func starte_ueber_menue() -> Node:
	Session.goto(Session.MAIN_MENU)
	check(await ui.warte_szene(Session.MAIN_MENU), "Hauptmenü")
	await ui.frames(3)
	var m := ui.szene()
	await ui.klick_text("Einzelspieler")
	var card: BaseButton = null
	for c in m.mode_cards:
		if c.get_meta("mode_id") == modus:
			card = c
	check(card != null and not card.disabled, "Modus %s wählbar" % modus)
	if card == null:
		return null
	await ui.klick(card)
	check(Session.game_kind == modus, "Modus gewählt")
	await ui.klick_text("Spielen", m.single_page)
	if not await ui.warte_szene(szene_pfad):
		check(false, "Spiel startet (%s)" % szene_pfad)
		return null
	await ui.frames(5)
	var g := ui.szene()
	g.add_to_group("ui_test_spiel")
	return g


## Alle sichtbaren Knöpfe in jeder Größe im Fenster; danach zurück auf die Standardgröße.
func groessen_pruefen(_g: Node, wann: String) -> void:
	for gr in GROESSEN:
		await ui.groesse(gr[0], gr[1])
		pruefe_im_fenster(null, "%s %s @%d%%" % [wann, str(gr[0]), int(gr[1] * 100)])
	await ui.groesse(GROESSEN[0][0], GROESSEN[0][1])


## Welt-Mitte von etwas mit Anker a und size × size Feldern (Tower: 2).
func welt(g: Node, a: Vector2i, size := 2) -> Vector3:
	var c: Vector2 = Board3D.footprint_center(a, size)
	return g.board.to_global(Vector3(c.x, 0.0, c.y))


## Klick auf das Feld mit Anker a.
func feld_klick(g: Node, a: Vector2i) -> void:
	await ui.welt_klick(g.camera_rig.camera, welt(g, a))


## Platz (Anker, Raster 2), für den ok(a) gilt und dessen Bildschirmstelle frei von Oberfläche ist
## (sonst landet der Klick im Panel). Sucht zeilenweise ab Zeile ab.y; (-1, -1) = keiner.
func freier_platz(g: Node, ok: Callable, ab := Vector2i(4, 4)) -> Vector2i:
	for y in range(ab.y, g.map.height - 4, 2):
		for x in range(4, g.map.width - 4, 2):
			var a := Vector2i(x, y)
			if ok.call(a) and await ui.welt_frei(g.camera_rig.camera, welt(g, a)):
				return a
	return Vector2i(-1, -1)


## Erster sichtbare, freie Knopf unter from, für den pred(b) gilt (oder null).
func knopf_in(from: Node, pred := func(_b): return true) -> BaseButton:
	for b in ui.knoepfe(from):
		if not b.disabled and pred.call(b):
			return b
	return null


func pruefe_im_fenster(from: Node, wo: String) -> void:
	var aus := ui.knoepfe_ausserhalb(from)
	check(aus.is_empty(), "%s: alle Knöpfe im Fenster %s" % [wo, aus])


## Vergleichbarer Spielstand (Welle, Gold) für Speichern/Weiterspielen und ungültige Aktionen.
func stand(g: Node) -> Dictionary:
	return {"welle": int(g.get("wave_index")) if g.get("wave_index") != null else 0,
		"gold": int(g.get("gold")) if g.get("gold") != null else 0,
		"tower": g.all_towers().size() if g.has_method("all_towers") else 0}
