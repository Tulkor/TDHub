extends "res://tests/lib/ui_ablauf.gd"
## Gemeinsamer UI-Ablauf für Bollwerk (heroes) und Tower Survivors: beide haben state "setup"/"play"/"over",
## game.paused, ein Overlay-Menü (Weiterspielen, Neu starten, Zurück zum Menü) und keinen Spielstand.
## Die Modus-Tests setzen pause_taste und füllen bauen()/welle_starten().

var pause_taste := KEY_P


func startfenster(g: Node) -> void:
	await ui.frames(3)
	pruefe_im_fenster(null, "Startfenster")
	await ui.klick_text("Start")
	check(await ui.warte(func(): return g.state == "play", 3.0), "Startfenster bestätigt, Spiel läuft")


func startfenster_offen(g: Node) -> bool:
	return g.state == "setup"


func in_welle(g: Node) -> bool:
	return g.state == "play" and int(g.wave) >= 1


func pause(g: Node) -> void:
	var k := OS.get_keycode_string(pause_taste)
	await ui.taste(pause_taste)
	check(g.paused, "Taste %s: Pause an" % k)
	await ui.taste(pause_taste)
	check(not g.paused, "Taste %s: Pause aus" % k)
	var b: BaseButton = g.hud._pause_button
	check(await ui.klick(b), "Pausenknopf geklickt")
	check(g.paused, "Pausenknopf: Pause an")
	await ui.taste(pause_taste)
	check(not g.paused, "nach Klick auf den Pausenknopf: Taste %s hebt die Pause auf" % k)
	if g.paused:
		await ui.klick(b)
	for i in 6:
		await ui.klick(b)
	check(not g.paused, "6× Pause geklickt: läuft wieder")


func _menue_offen(g: Node) -> bool:
	return g.hud._overlay != null and is_instance_valid(g.hud._overlay) and g.hud._overlay.is_visible_in_tree()


func spielmenue(g: Node) -> void:
	await ui.klick_text("Menü", g.hud)
	check(_menue_offen(g) and g.paused, "Menü offen, Spiel pausiert")
	pruefe_im_fenster(g.hud._overlay, "Spielmenü")
	await ui.klick_text("Weiterspielen", g.hud._overlay)
	check(not _menue_offen(g) and not g.paused, "Weiterspielen schließt das Menü")
	await ui.taste(KEY_ESCAPE)
	if not _menue_offen(g):
		await ui.taste(KEY_ESCAPE)  # erste Esc hob eine Auswahl auf
	check(_menue_offen(g), "Esc öffnet das Menü")
	for i in 6:
		await ui.taste(KEY_ESCAPE)
	check(_menue_offen(g), "6× Esc: Menü weiter offen")
	await ui.taste(KEY_ESCAPE)
	check(not _menue_offen(g) and not g.paused, "Esc schließt das Menü")


## Kein Spielstand in diesem Modus: der Schritt prüft nur, dass das Menü kein Speichern anbietet.
func speichern_und_weiterspielen(g: Node) -> Node:
	await ui.klick_text("Menü", g.hud)
	check(ui.finde("Speichern und verlassen", g.hud) == null, "kein Speichern angeboten (Modus ohne Spielstand)")
	await ui.klick_text("Weiterspielen", g.hud._overlay)
	return g


func abbruch_in_welle(g: Node) -> void:
	await ui.klick_text("Menü", g.hud)
	await ui.klick_text("Zurück zum Menü", g.hud._overlay)
	check(await ui.warte_szene(Session.MAIN_MENU), "Abbruch in der Welle: Hauptmenü")
	await ui.frames(5)
	check(is_equal_approx(Engine.time_scale, 1.0) and not get_tree().paused, "nach Abbruch: Tempo 1, keine Pause")


func beende(g: Node, sieg: bool) -> void:
	g._finish(sieg)


func ende_sichtbar(g: Node) -> bool:
	return g.state == "over" and _menue_offen(g)


func ende_knoepfe() -> Array:
	return ["Zurück zum Menü", "Nochmal"]


func nach_nochmal(g: Node) -> void:
	await ui.warte(func(): return g.state == "play", 5.0)
	await ui.klick_text("Menü", g.hud)
	await ui.klick_text("Zurück zum Menü", g.hud._overlay)


func stand(g: Node) -> Dictionary:
	return {"welle": int(g.wave)}
