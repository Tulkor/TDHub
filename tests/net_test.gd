extends Node
## Lauf: paar (Name netz)
## Modi: kern
## Mehrspieler-Test mit zwei Prozessen auf demselben Rechner:
##   godot --headless --path . res://tests/net_test.tscn -- --role=host
##   godot --headless --path . res://tests/net_test.tscn -- --role=client
## Der Host spielt eine Runde, der Client schaut zu und prüft Feld, Gegner und Glätte.

const PORT := 24599

var failures := 0
var role := ""
var _bytes_full := 0    ## Host: Gegnerdaten, wenn jedes Paket alle Gegner enthält
var _bytes_curve := 0   ## Host: Gegnerdaten als Kurven (enemy_stream.gd)
var shot_dir := ""  ## --shot=<ordner>: Bildschirmfotos (nur mit echtem Fenster sinnvoll)


func check(cond: bool, msg: String) -> void:
	if cond:
		print("OK   [%s] %s" % [role, msg])
	else:
		failures += 1
		printerr("FAIL [%s] %s" % [role, msg])


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--role="):
			role = a.substr(7)
		elif a.begins_with("--shot="):
			shot_dir = a.substr(7)
	Session.map_path = Database.first_map().path
	if role == "host":
		await _host()
	else:
		await _client()
	print("FERTIG [%s], Fehler: %d" % [role, failures])
	Net.leave()
	get_tree().quit(1 if failures > 0 else 0)


func _wait(cond: Callable, seconds: float) -> bool:
	var end := Time.get_ticks_msec() + int(seconds * 1000)
	while not cond.call():
		if Time.get_ticks_msec() > end:
			return false
		await get_tree().process_frame
	return true


func _shot(name: String) -> void:
	if shot_dir == "":
		return
	await get_tree().create_timer(0.8).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(shot_dir.path_join(name + ".png"))


func _host() -> void:
	check(Net.host(PORT) == OK and Net.is_active(), "Hosten")
	var game: Node = load(Session.GAME).instantiate()
	add_child(game)
	await get_tree().process_frame
	check(game.net_sync != null and game.net_panel != null, "Mehrspieler-Teile im Spiel")
	check(await _wait(func(): return not Net.watchers.is_empty(), 20.0), "Client schaut zu")
	await get_tree().create_timer(0.5).timeout
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var tries := 0
	while game.phase == game.Phase.BUILD and tries < 5000:
		tries += 1
		var p: Vector2 = game.ground_path[rng.randi_range(0, game.ground_path.size() - 1)]
		var c := Vector2i(p / Board3D.CELL) + Vector2i(rng.randi_range(-3, 1), rng.randi_range(-3, 1))
		if game.can_place(c):
			game.place_gem(c)
	await get_tree().create_timer(0.6).timeout
	game._select(game.round_towers[0])
	game._on_option_chosen(0)
	check(game.phase == game.Phase.WAVE, "Welle gestartet")
	Engine.time_scale = 2.0
	_count_bytes(game)   # läuft nebenher, bis die Welle vorbei ist
	# zwei Aussetzer des Hosts (wie ein überlasteter Rechner): der Zuschauer soll aufholen, nicht springen
	for pause in [2.5, 3.0]:
		await get_tree().create_timer(pause * Engine.time_scale).timeout
		if game.phase == game.Phase.WAVE:
			OS.delay_msec(500)
	check(await _wait(func(): return game.phase != game.Phase.WAVE, 60.0), "Welle beendet (Leben %d)" % game.lives)
	# Gegner als Kurven (enemy_stream.gd): nur Änderungen statt aller Gegner in jedem Paket
	print("  Host hat über ENet %d Bytes gesendet (gepackt: %s)" % [Net.bytes_total[1], Net.compression != ENetConnection.COMPRESS_NONE])
	print("  Gegnerdaten: alle Gegner %d Bytes, als Kurven %d Bytes (%d %%)" % [_bytes_full, _bytes_curve, roundi(100.0 * _bytes_curve / maxf(_bytes_full, 1.0))])
	check(_bytes_full > 0 and _bytes_curve < _bytes_full * 0.6, "Gegner als Kurven sparen Daten (%d %% der vollen Meldungen)" % roundi(100.0 * _bytes_curve / maxf(_bytes_full, 1.0)))
	# Client meldet sich ab, wenn er fertig ist
	await _wait(func(): return Net.players.is_empty(), 15.0)


func _client() -> void:
	await get_tree().create_timer(0.5).timeout
	check(Net.join("127.0.0.1", PORT) == OK, "Beitreten gestartet")
	check(await _wait(func(): return Net.players.has(1) and Net.player_status(1).get("in_game", false), 15.0), "Host sichtbar und im Spiel")
	check(Net.player_name(1) != "?", "Name des Hosts: %s" % Net.player_name(1))
	if shot_dir != "":
		var menu: Node = load(Session.MAIN_MENU).instantiate()
		add_child(menu)
		menu.lobby.show()
		await _shot("lobby")
		menu.queue_free()
	var game: Node = load(Session.GAME).instantiate()
	add_child(game)
	await get_tree().process_frame
	var panel: NetPanel = game.net_panel
	panel.spectate(1)
	check(not game.board.visible and not game.hud.visible, "eigenes Feld und HUD ausgeblendet")
	check(await _wait(func(): return panel.remote.map != null and not panel.remote.field.is_empty(), 10.0), "Map und Feld empfangen")
	check(await _wait(func(): return panel.remote.towers.size() == 5, 20.0), "5 gesetzte Gems des Hosts sichtbar")
	check(await _wait(func(): return panel.remote.towers.size() == 1 and panel.remote.rocks.size() >= 4, 20.0), "nach der Auswahl: 1 Tower, %d Steine" % panel.remote.rocks.size())
	check(await _wait(func(): return not panel.remote.enemies.is_empty(), 20.0), "Gegner des Hosts erscheinen")
	await _shot("zuschauen")
	check(is_equal_approx(panel.remote.time_scale, 2.0), "Tempo des Hosts übernommen (%.1f)" % panel.remote.time_scale)
	# Glätte: Gegner werden zwischen zwei Meldungen gezeigt (enemy.gd → _remote_step). Gemessen wird, wie weit
	# neue Meldungen eine schon gezeigte Stelle nachträglich verschieben (Korrektursprung), erst so, dann mit
	# künstlich verzögerten, schwankenden und verlorenen Meldungen (Net.net_sim).
	var r := await _measure(panel, 3.0)
	print("  Netz normal: Bilder %d, größter Korrektursprung %.3f, Uhr gesetzt %d, gelaufen %.1f" % [r.frames, r.jump, r.snaps, r.moved])
	check(r.moved > 1.0, "Gegner laufen beim Zuschauer")
	check(r.jump < 0.3, "keine Korrektursprünge (größter %.3f Towerbreiten)" % r.jump)
	check(r.snaps == 0, "Abspieluhr läuft durch (%d Mal gesetzt)" % r.snaps)
	# Netzanzeige: Ping zum Host und Werte des letzten Fensters (net.gd → stats, net_panel.gd)
	check(Net.ping_ms(1) >= 0.0 and Net.ping_ms(1) < 1000.0, "Ping zum Host gemessen (%.1f ms)" % Net.ping_ms(1))
	check(Net.stats.in_kbs > 0.0 and not is_nan(float(Net.stats.buffer_ms)), "Netzanzeige: %s" % panel.net_text(Net.stats))
	await _shot("netzanzeige")
	Net.net_sim = {"delay": 0.05, "jitter": 0.08, "loss": 0.2}
	await get_tree().create_timer(0.5).timeout
	r = await _measure(panel, 3.0)
	Net.net_sim = {}
	check(float(Net.stats.loss) > 0.0, "Netzanzeige zeigt den simulierten Verlust (%d %%)" % roundi(Net.stats.loss))
	print("  Netz schlecht (50–130 ms, 20 %% Verlust): Bilder %d, größter Korrektursprung %.3f, Uhr gesetzt %d, gelaufen %.1f" % [r.frames, r.jump, r.snaps, r.moved])
	check(r.moved > 1.0, "Gegner laufen auch bei schlechtem Netz")
	check(r.jump < 0.5, "bei schlechtem Netz kaum Korrekturen (größter %.3f Towerbreiten)" % r.jump)
	check(r.snaps == 0, "Abspieluhr läuft auch bei schlechtem Netz durch (%d Mal gesetzt)" % r.snaps)
	check(await _wait(func(): return panel.remote.enemies.is_empty(), 60.0), "Gegner verschwinden nach der Welle")
	panel.stop()
	check(game.board.visible and game.hud.visible and panel.remote == null, "zurück zum eigenen Feld")
	Net.leave()


## Bilder lang beobachten: größter Sprung (gezeigte Bewegung weicht vom Verlauf laut Meldungen ab, auch
## wenn eine neue Meldung den Verlauf nachträglich verschiebt), und wie oft die Abspieluhr gesetzt wurde.
func _measure(panel: NetPanel, seconds: float) -> Dictionary:
	var last := {}   # id -> [gezeigte Strecke, gezeigte Spielzeit]
	var res := {"frames": 0, "jump": 0.0, "moved": 0.0, "snaps": 0}
	var snaps: int = panel.remote.clock.snaps
	var end := Time.get_ticks_msec() + int(seconds * 1000)
	while Time.get_ticks_msec() < end:
		await get_tree().process_frame
		res.frames += 1
		for id in panel.remote.enemies:
			var e: Enemy = panel.remote.enemies[id]
			if e.net_shown_t < 0.0 or e.net_gone_t >= 0.0:
				last.erase(id)
				continue
			var length: float = panel.remote.path_length(e.flying, e.lane)
			if last.has(id) and res.frames > 5 and e.net_shown_t > last[id][1]:
				# gezeigte Bewegung gegen den Verlauf laut Meldungen: Unterschied = sichtbarer Sprung. Erlaubt ist
				# das Aufholen nach einem Aussetzer des Hosts (enemy.gd → remote_catch_up), es ist kein Sprung.
				var course := clampf(e.remote_target(e.net_shown_t), 0.0, length) - clampf(e.remote_target(last[id][1]), 0.0, length)
				var real_dt: float = (e.net_shown_t - last[id][1]) / maxf(panel.remote.time_scale, 0.01)
				var catch_up: float = Enemy.remote_catch_up(maxf(absf(last[id][2]), absf(e.net_offset))) * real_dt * 1.2
				res.jump = maxf(res.jump, maxf(absf(e.traveled - last[id][0] - course) - catch_up, 0.0))
				res.moved += maxf(e.traveled - last[id][0], 0.0)
			last[id] = [e.traveled, e.net_shown_t, e.net_offset]
	res.snaps = panel.remote.clock.snaps - snaps
	return res


## Host: während der Welle 15 Mal pro Sekunde beide Darstellungen der Gegner messen (ohne Schüsse und Kopf).
func _count_bytes(game: Node) -> void:
	var stream := EnemyStream.new()
	while game.phase == game.Phase.WAVE:
		await get_tree().create_timer(1.0 / 15.0, true, false, true).timeout
		var gt: float = game.net_sync._gt   # Spielzeit des Hosts wie in den echten Paketen
		var full := []
		for e in game.enemies:
			if not e.dead:
				full.append(e.net_state())
		_bytes_full += var_to_bytes(full).size()
		var p := stream.encode(game.enemies, gt)
		_bytes_curve += var_to_bytes([p.e, p.k, p.ids]).size()
