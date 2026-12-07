extends "res://tests/lib/ui_ablauf.gd"
## Lauf: einzeln (Name uimaul)
## Modi: shoppingmaul
## Profil: eigen
## UI-Testsuite Shopping Maul (Ablauf in tests/lib/ui_ablauf.gd): Filiale eröffnen, Tower im Shop wählen und
## per Klick ins eigene Gebiet setzen, Level über „Jetzt starten“ (Doppelklick = ein Level), Pause (Knopf, P),
## Menü, Speichern/Weiterspielen, Abbruch, Sieg/Niederlage. Ungültig: Klick außerhalb des Gebiets.


func _init() -> void:
	modus = "shoppingmaul"


func startfenster(g: Node) -> void:
	await ui.frames(3)
	pruefe_im_fenster(null, "Filialwahl")
	var setup: Node = g.hud._setup
	if setup._open.disabled:
		var karte := knopf_in(setup._grid)
		check(karte != null, "Filiale zum Wählen da")
		if karte != null:
			await ui.klick(karte)
	await ui.klick_text("Filiale eröffnen")
	check(await ui.warte(func(): return g.phase != g.Phase.SETUP, 3.0), "Filiale eröffnet")


func startfenster_offen(g: Node) -> bool:
	return g.phase == g.Phase.SETUP


func in_welle(g: Node) -> bool:
	return g.phase == g.Phase.WAVE


func stand(g: Node) -> Dictionary:
	return {"welle": int(g.level), "gold": int(g.players[0].gold), "tower": g.towers.size()}


func _shop_knopf(g: Node) -> BaseButton:
	for e in g.hud._shop_buttons:
		var b: BaseButton = e[0]
		if b.is_visible_in_tree() and not b.disabled and int(e[1]) <= int(g.players[0].gold):
			return b
	return null


func ungueltig(g: Node) -> void:
	var b := _shop_knopf(g)
	if b == null:
		return
	await ui.klick(b)
	check(g.build_id != "", "Tower im Shop gewählt")
	var n: int = g.towers.size()
	await feld_klick(g, Vector2i(1, 1))
	check(g.towers.size() == n, "Klick außerhalb des eigenen Gebiets baut nichts")
	if g.build_id != "":
		await ui.taste(KEY_ESCAPE)
	check(g.build_id == "" and not g.hud._menu.visible, "Esc bricht das Setzen ab, Menü bleibt zu")


func bauen(g: Node) -> void:
	var b := _shop_knopf(g)
	check(b != null, "bezahlbarer Tower im Shop")
	if b == null:
		return
	await ui.klick(b)
	var id: String = g.build_id
	check(id != "", "Tower im Shop gewählt")
	var a: Vector2i = await freier_platz(g, func(c): return g.build_problem(id, c, 0) == "")
	check(a.x >= 0, "freier Bauplatz im eigenen Gebiet")
	if a.x < 0:
		return
	var n: int = g.towers.size()
	var gold: int = g.players[0].gold
	await feld_klick(g, a)
	check(g.towers.size() == n + 1 and g.players[0].gold < gold, "Tower per Klick gesetzt (Gold %d → %d)" % [gold, g.players[0].gold])
	await feld_klick(g, a)
	check(g.selected != null, "Tower per Klick ausgewählt")
	if g.selected != null:
		await ui.taste(KEY_ESCAPE)


func pause(g: Node) -> void:
	await ui.klick_text("❚❚", g.hud)
	check(g.user_paused and get_tree().paused, "Pause an")
	await ui.taste(KEY_P)
	check(not g.user_paused and not get_tree().paused, "Taste P: Pause aus")
	await ui.taste(KEY_P)
	check(g.user_paused, "Taste P: Pause an")
	await ui.taste(KEY_P)


func spielmenue(g: Node) -> void:
	var hud: Node = g.hud
	await ui.klick_text("Menü", hud)
	check(hud._menu.visible, "Menü offen")
	pruefe_im_fenster(hud._menu, "Spielmenü")
	await ui.klick_text("Einstellungen", hud._menu)
	check(hud.settings_panel.visible, "Einstellungen aus dem Spielmenü")
	pruefe_im_fenster(hud.settings_panel, "Einstellungen im Spiel")
	await ui.taste(KEY_ESCAPE)
	check(not hud.settings_panel.visible, "Esc schließt Einstellungen")
	if hud._menu.visible:
		await ui.klick_text("Weiterspielen", hud._menu)
	check(not hud._menu.visible, "Weiterspielen schließt das Menü")
	for i in 3:
		if not hud._menu.visible:
			await ui.taste(KEY_ESCAPE)
	check(hud._menu.visible, "Esc öffnet das Menü")
	for i in 6:
		await ui.taste(KEY_ESCAPE)
	check(hud._menu.visible, "6× Esc: Menü weiter offen")
	await ui.taste(KEY_ESCAPE)
	check(not hud._menu.visible, "Esc schließt das Menü")


func menue_knoten(g: Node) -> Node:
	return g.hud._menu


func welle_starten(g: Node) -> void:
	var b := ui.finde("Jetzt starten", g.hud)
	check(b != null and b.is_visible_in_tree(), "„Jetzt starten“ sichtbar")
	if b == null:
		return
	await ui.klick(b, true)
	await ui.frames(3)
	check(g.level == 1, "Doppelklick: genau Level 1 (ist %d)" % g.level)


func abbruch_in_welle(g: Node) -> void:
	await ui.klick_text("Menü", g.hud)
	await ui.klick_text("Hauptmenü", g.hud._menu)
	check(await ui.warte_szene(Session.MAIN_MENU), "Abbruch in der Welle: Hauptmenü")
	await ui.frames(5)
	check(is_equal_approx(Engine.time_scale, 1.0) and not get_tree().paused, "nach Abbruch: Tempo 1, keine Pause")


func ende_sichtbar(g: Node) -> bool:
	return g.hud._game_over != null and is_instance_valid(g.hud._game_over) and g.hud._game_over.visible


func ende_knoepfe() -> Array:
	return ["Hauptmenü", "Nochmal"]
