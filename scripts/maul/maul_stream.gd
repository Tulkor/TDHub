class_name MaulStream
extends RefCounted
## Shopping Maul: Gegner als Geraden (wie EnemyStream für GemTD, Idee „ChronoCam“ aus Planetary Annihilation).
## Maul-Gegner laufen durch Mazes um viele Ecken, ihre Strecke ist deshalb keine feste Kurve; zwischen zwei Ecken
## laufen sie aber gerade mit festem Tempo. Der Host meldet einen Gegner nur, wenn er neu ist, mehr als EPS von
## seiner zuletzt gemeldeten Geraden abweicht (Ecke, Teleport, Verlangsamung), sich Leben oder Aussehen ändern,
## und alle zwei Sekunden zur Sicherheit. Jede Änderung geht REPEAT Mal zusätzlich mit (verlorene Pakete).
## Alle übrigen stehen nur mit ihrer Id in "ids"; der Mitspieler rechnet sie auf der Geraden weiter (predict).
## Zustand: [id, x, y, hp, max_hp, flags, farbe, größe, rüstung, zustände, vx, vy]; "k" je Zustand die Spielzeit.

const EPS := 0.05            ## Abweichung von der Geraden (Felder), ab der neu gemeldet wird
const HP_STEP := 0.01        ## Anteil der Lebenspunkte, ab dem neu gemeldet wird
const REPEAT := 2            ## so oft geht eine Änderung zusätzlich mit
const REFRESH := 30          ## nach so vielen Paketen wird jeder Gegner sowieso neu gemeldet (30 ≈ 2 s)
const MAX_SPEED := 15.0      ## schneller = Teleport, dann ohne Tempo melden (NetTrack.MAX_SPEED)

var _sent: Dictionary = {}   ## net_id -> {s: Zustand, gt: Spielzeit, rep: offene Wiederholungen, age: Pakete}
var _prev: Dictionary = {}   ## net_id -> [Spielzeit, Stelle] beim letzten Paket (für das Tempo)


func reset() -> void:
	_sent.clear()


## Gegnerteil eines Pakets zur Spielzeit gt.
func encode(enemies: Array, gt: float) -> Dictionary:
	var states := []
	var times := PackedFloat32Array()
	var ids := PackedInt32Array()
	var alive := {}
	for e in enemies:
		if e.dead:
			continue
		var id: int = e.net_id
		ids.append(id)
		alive[id] = true
		var s := state(e, _velocity(id, e.pos, gt))
		var k: Dictionary = _sent.get(id, {})
		if k.is_empty() or differs(k, s, gt):
			k = {"s": s, "gt": gt, "rep": REPEAT, "age": 0}
			_sent[id] = k
		elif int(k.age) >= REFRESH:
			k = {"s": s, "gt": gt, "rep": 0, "age": 0}
			_sent[id] = k
		elif int(k.rep) > 0:
			k.rep = int(k.rep) - 1
		else:
			k.age = int(k.age) + 1
			continue
		k.age = int(k.age) + 1
		states.append(k.s)
		times.append(float(k.gt))
	for id in _sent.keys():
		if not alive.has(id):
			_sent.erase(id)
			_prev.erase(id)
	return {"e": states, "k": times, "ids": ids}


static func state(e, vel := Vector2.ZERO) -> Array:
	var flags := (1 if e.flying else 0) | (2 if e.boss else 0) | (4 if e.invisible else 0) | (8 if e.ghost else 0) \
			| (16 if e.bar_shown else 0)
	return [e.net_id, snappedf(e.pos.x, 0.01), snappedf(e.pos.y, 0.01), roundf(e.hp), roundf(e.max_hp), flags,
		e.color.to_html(false), e.size, e.armor_type, e.visual_status_flags(), snappedf(vel.x, 0.001), snappedf(vel.y, 0.001)]


func _velocity(id: int, p: Vector2, gt: float) -> Vector2:
	var prev: Array = _prev.get(id, [])
	_prev[id] = [gt, p]
	if prev.is_empty() or gt <= float(prev[0]):
		return Vector2.ZERO
	var v: Vector2 = (p - (prev[1] as Vector2)) / (gt - float(prev[0]))
	return v if v.length() <= MAX_SPEED else Vector2.ZERO


## Stelle des Zustands s (gemeldet zur Spielzeit k) zur Spielzeit gt auf seiner Geraden.
static func predict(s: Array, k: float, gt: float) -> Vector2:
	var p := Vector2(float(s[1]), float(s[2]))
	if s.size() < 12:
		return p
	return p + Vector2(float(s[10]), float(s[11])) * maxf(gt - k, 0.0)


## Weicht der Zustand s zur Zeit gt von der zuletzt gemeldeten Geraden k ab?
static func differs(k: Dictionary, s: Array, gt: float) -> bool:
	var o: Array = k.s
	for i in [4, 5, 6, 7, 8, 9]:
		if str(s[i]) != str(o[i]):
			return true
	if absf(float(s[3]) - float(o[3])) > maxf(float(s[4]), 1.0) * HP_STEP:
		return true
	return predict(o, float(k.gt), gt).distance_to(Vector2(float(s[1]), float(s[2]))) > EPS
