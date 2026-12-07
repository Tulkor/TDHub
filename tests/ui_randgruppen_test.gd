extends "res://tests/lib/ui_ablauf.gd"
## Lauf: einzeln (Name uirg)
## Modi: randgruppen
## Profil: eigen
## UI-Testsuite Randgruppen TD (Ablauf in tests/lib/ui_ablauf.gd): Tower in der Seitenleiste wählen, per Klick
## in die eigene Zone setzen, anklicken, Level über den Knopf starten (Doppelklick = ein Level).
## Ungültig: Klick neben die Karte, Esc bricht das Setzen ab, ohne das Menü zu öffnen.


func _init() -> void:
	modus = "randgruppen"


func _waehle_tower(g: Node) -> bool:
	var b := knopf_in(g.rg_panel._towers)
	check(b != null, "Tower-Knopf in der Seitenleiste (da: %s)" % [ui.knopf_texte(g.rg_panel)])
	if b == null:
		return false
	await ui.klick(b)
	check(g.placing != "", "Tower zum Setzen gewählt")
	return g.placing != ""


func ungueltig(g: Node) -> void:
	if not await _waehle_tower(g):
		return
	var n: int = g.towers.size()
	await feld_klick(g, Vector2i(-30, -30))
	check(g.towers.size() == n, "Klick neben die Karte baut nichts")
	await ui.taste(KEY_ESCAPE)
	check(g.placing == "" and not g.hud.leave_confirm.visible, "Esc bricht das Setzen ab, Menü bleibt zu")


func bauen(g: Node) -> void:
	if not await _waehle_tower(g):
		return
	var id: String = g.placing
	# Meldungen der Seitenleiste können kurz über dem Feld auftauchen: dann einen anderen Platz nehmen
	var a := Vector2i(-1, -1)
	var n: int = g.towers.size()
	var gold: int = g.gold
	var ab := Vector2i(4, 4)
	for versuch in 4:
		a = await freier_platz(g, func(c): return g.can_build_tower(id, c), ab)
		if a.x < 0:
			break
		await feld_klick(g, a)
		if g.towers.size() == n + 1:
			break
		print("HINWEIS [randgruppen] Klick auf %s landete auf %s" % [a, ui.root().gui_get_hovered_control().get_path() if ui.root().gui_get_hovered_control() else "nichts"])
		ab = Vector2i(4, a.y + 6)
	check(a.x >= 0, "freier Bauplatz in der eigenen Zone")
	check(g.towers.size() == n + 1 and g.gold < gold, "Tower per Klick gesetzt (Gold %d → %d)" % [gold, g.gold])
	if g.placing != "":
		await ui.taste(KEY_ESCAPE)
	await feld_klick(g, a)
	check(g.selected != null, "Tower per Klick ausgewählt")
	check(knopf_in(g.hud.actions_col) != null, "Aktionen für den Tower da")
	pruefe_im_fenster(g.hud.actions_col, "Aktionen")
	if g.selected != null:
		await ui.taste(KEY_ESCAPE)


func welle_starten(g: Node) -> void:
	var b: BaseButton = g.rg_panel._next
	check(b.is_visible_in_tree(), "„Level starten“ sichtbar")
	await ui.klick(b, true)
	await ui.frames(3)
	check(g.wave_index == 0, "Doppelklick: genau Level 1 (wave_index %d)" % g.wave_index)
