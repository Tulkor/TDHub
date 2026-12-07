extends Node
## Hält Werte, die beim Szenenwechsel weitergegeben werden.

const MAIN_MENU := "res://scenes/main_menu.tscn"
const GAME := "res://scenes/game.tscn"
const MAP_EDITOR := "res://scenes/map_editor.tscn"
const TOWER_EDITOR := "res://scenes/tower_editor.tscn"
const MAUL := "res://scenes/maul_game.tscn"
const EEVE_GAME := "res://scenes/eeve_game.tscn"

## Pfad der Map, die das Spiel laden soll.
var map_path := ""
## Map direkt aus dem Editor testen (hat Vorrang vor map_path).
var map_override: MapData = null
## Map, die der Map-Editor beim Öffnen wieder anzeigt (nach einem Test).
var editor_map: MapData = null
## "tower_id:stufe" – im Debug-Menü des Spiels vorausgewählt.
var test_tower := ""
## Debug: Leben dürfen ins Minus gehen, das Spiel endet nicht.
var debug_immortal := false
var debug_gems_per_round := 0   ## Debug: Gems pro Runde, 0 = Wert aus balance.json
## Schwierigkeitsstufen: Faktor auf Leben und Rüstung der Gegner.
const DIFFICULTIES := [
	{"name": "Einfach", "factor": 0.8, "score": 0.8},
	{"name": "Mittel", "factor": 0.9, "score": 1.0},
	{"name": "Schwer", "factor": 1.15, "score": 1.25},
]
## Gewählter TD-Modus (ID aus data/modes.json, siehe Database.modes).
var game_kind := "gemtd"
## Gewählte Stufe (Index in DIFFICULTIES), Standard „Mittel“.
var difficulty := 1
## eeveTD: zuletzt gewählte Schwierigkeit und Feldtyp ({difficulty, field}), beim Neustart vorausgewählt.
var eeve_choice: Dictionary = {}
## Shopping Maul: zuletzt gewählte Einstellungen ({shop, kind, difficulty, mode, sandbox}), beim Neustart vorausgewählt.
var maul_choice: Dictionary = {}
## Randgruppen TD: zuletzt gewählte Rasse und Schwierigkeit ({race, difficulty}), beim Neustart vorausgewählt.
var rg_choice: Dictionary = {}
## Zuletzt gewählte Aufstiegsstufe je Modus ({modus: stufe}), beim nächsten Startfenster vorausgewählt.
var ascension_choice: Dictionary = {}
## Wertung: false = Leben (Spiel endet bei 0), true = Punkte (Kills geben Punkte, Durchbrüche kosten welche).
var score_mode := false
## GemTD-Variante Roguelike: alle zehn Wellen einen von drei Boni wählen (rogue.gd).
var rogue := false
## Mehrspieler mit Gebieten (Maul-Maps, Randgruppen, YouTD-Koop): auch in fremden Gebieten bauen (Wahl des Hosts).
var foreign_build := false
## IDs der im Rezeptbuch angepinnten Spezial-Tower.
var pinned_recipes: Array = []
## Hauptmenü nach dem Sprachwechsel mit offenen Einstellungen neu aufbauen.
var reopen_settings := false
## Spielstand, mit dem das nächste Spiel startet (leer = neues Spiel), siehe save_game.gd.
var load_state: Dictionary = {}
## Datei des laufenden Einzelspiels (leer = noch nie gespeichert); erneutes Speichern überschreibt sie.
var save_id := ""
## Tests: Einstellungen vor Runde 1 überspringen (Schwierigkeit und Wertung wie gerade in Session).
var skip_setup := false
## „Nochmal“ in Bollwerk/Survivors: die neue Partie startet einmal ohne Startfenster (gleiche Wahl).
## Anders als skip_setup gilt das nur für diese eine Partie, danach zeigen alle Modi wieder ihr Startfenster.
var quick_restart := false
## Koop (gemeinsames Feld), nur fürs nächste Spiel: {role: "host"/"client", player: Spielernummer, names: [..]}.
var coop: Dictionary = {}
## Wohin "Zurück" im Spiel führt.
var return_scene := MAIN_MENU
## Zuletzt gewähltes Tempo (1, 2 oder 4); neue Einzelspiele starten damit (Lukas 2026-11-03).
var speed := 1.0
## Je Modus: nächste Welle automatisch starten (Schalter „Auto“ neben dem Tempo), {mode_id: bool}.
var auto_wave: Dictionary = {}
## Rechte Spalte im Spiel: "alle", "dps", "gegner" oder "tower" (Reiter über dem DPS-Meter).
var side_tab := "alle"

## Letzte Wahl über Neustarts hinweg (user://last_choice.cfg): Modus, Map, Schwierigkeit, Varianten, Tempo.
const LAST_FILE := "user://last_choice.cfg"
const LAST_KEYS := ["game_kind", "map_path", "difficulty", "score_mode", "rogue", "foreign_build", "eeve_choice",
		"maul_choice", "rg_choice", "speed", "auto_wave", "side_tab", "pinned_recipes"]
var _last_loaded := false


func goto(scene: String) -> void:
	save_last()
	Engine.time_scale = 1.0
	get_tree().paused = false
	get_tree().change_scene_to_file(scene)


## Einstieg des gewählten Modus (data/modes.json → scene), sonst das normale Spiel.
func game_scene() -> String:
	var s := str(Database.mode(game_kind).get("scene", ""))
	return s if s != "" else GAME


func difficulty_factor() -> float:
	return float(DIFFICULTIES[clampi(difficulty, 0, DIFFICULTIES.size() - 1)].factor)


## Punkte-Faktor der gewählten Schwierigkeit.
func score_factor() -> float:
	return float(DIFFICULTIES[clampi(difficulty, 0, DIFFICULTIES.size() - 1)].get("score", 1.0))


func difficulty_name() -> String:
	return str(DIFFICULTIES[clampi(difficulty, 0, DIFFICULTIES.size() - 1)].name)


## Letzte Wahl laden (einmal, beim ersten Öffnen des Hauptmenüs). Tests und Screenshots, die direkt ins
## Spiel starten, bleiben davon unberührt.
func load_last() -> void:
	if _last_loaded:
		return
	_last_loaded = true
	var cfg := ConfigFile.new()
	if cfg.load(LAST_FILE) != OK:
		return
	for k in LAST_KEYS:
		if not cfg.has_section_key("last", k):
			continue
		var v = cfg.get_value("last", k)
		if typeof(v) == typeof(get(k)):
			set(k, v)
	if cfg.has_section_key("last", "youtd_choice"):
		set_meta("youtd_choice", cfg.get_value("last", "youtd_choice"))
	if map_path != "" and not FileAccess.file_exists(map_path):
		map_path = ""
	if not Database.modes.any(func(m): return str(m.id) == game_kind):
		game_kind = "gemtd"
	difficulty = clampi(difficulty, 0, DIFFICULTIES.size() - 1)
	if not speed in [1.0, 2.0, 4.0]:
		speed = 1.0


func save_last() -> void:
	var cfg := ConfigFile.new()
	for k in LAST_KEYS:
		cfg.set_value("last", k, get(k))
	if has_meta("youtd_choice"):
		cfg.set_value("last", "youtd_choice", get_meta("youtd_choice"))
	cfg.save(LAST_FILE)


## Schalter „Auto“ (nächste Welle sofort) für den laufenden Modus.
func auto_wave_on() -> bool:
	return bool(auto_wave.get(game_kind, false))
