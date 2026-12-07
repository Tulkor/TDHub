class_name EnemyStream
extends RefCounted
## Gegner als Kurven (Idee aus Planetary Annihilation, „ChronoCam“): ein Gegner läuft auf festem Weg, seine
## Strecke ist bis zur nächsten Änderung eine Kurve aus Tempo und Schnelllauf-Stück (enemy.gd → curve_advance).
## Der Host meldet einen Gegner deshalb nur, wenn er neu ist, von der zuletzt gemeldeten Kurve abweicht
## (Tempo, Schnelllauf, mehr als EPS Strecke), sich Leben oder Zustände ändern, und alle zwei Sekunden zur Sicherheit.
## Jede Änderung geht REPEAT Mal zusätzlich mit (verlorene Pakete). Alle übrigen Gegner stehen nur mit ihrer
## Id in "ids"; der Empfänger rechnet sie auf ihrer Kurve weiter (enemy.gd → extend_net).
## Paket: "e" Zustände (net_state), "k" je Zustand die Spielzeit, zu der er gilt, "ids" alle lebenden Gegner.

const EPS := 0.05            ## Towerbreiten Abweichung von der Kurve, ab der neu gemeldet wird
const HP_STEP := 0.01        ## Anteil der Lebenspunkte, ab dem neu gemeldet wird
const REPEAT := 2            ## so oft geht eine Änderung zusätzlich mit
const REFRESH := 30          ## nach so vielen Paketen wird jeder Gegner sowieso neu gemeldet (30 ≈ 2 s)

var _sent: Dictionary = {}   ## net_id -> {s: Zustand, gt: Spielzeit, rep: offene Wiederholungen, age: Pakete}


## Alles neu melden (neuer Zuschauer oder Mitspieler).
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
		var s: Array = e.net_state()
		var k: Dictionary = _sent.get(id, {})
		if k.is_empty() or differs(k, s, gt):
			k = {"s": s, "gt": gt, "rep": REPEAT, "age": 0}
			_sent[id] = k
		elif int(k.age) >= REFRESH:
			# Auffrischung: nur einmal, ohne Wiederholung (fängt verlorene Änderungen spätestens hier auf)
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
	return {"e": states, "k": times, "ids": ids}


## Weicht der Zustand s zur Zeit gt von der zuletzt gemeldeten Kurve k ab?
static func differs(k: Dictionary, s: Array, gt: float) -> bool:
	var o: Array = k.s
	for i in [3, 5, 6, 9, 10, 11, 12]:   # Tempo, max_hp, Zustände, Bahn, Schnelllauf von/bis/Faktor
		if i < s.size() and i < o.size() and not is_equal_approx(float(s[i]), float(o[i])):
			return true
	if absf(float(s[4]) - float(o[4])) > maxf(float(s[5]), 1.0) * HP_STEP:
		return true
	if o.size() <= 12:
		return true
	var pred := Enemy.curve_advance(float(o[2]), gt - float(k.gt), float(o[3]), float(o[10]), float(o[11]), float(o[12]))
	return absf(pred - float(s[2])) > EPS
