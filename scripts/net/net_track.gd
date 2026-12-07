class_name NetTrack
extends RefCounted
## Gemeldete Stellen eines Objekts mit Spielzeit des Mitspielers (Maul-Gegner und -Einheiten, maul_sync.gd).
## at(t) liefert die Stelle zur Abspielzeit (net_clock.gd) zwischen zwei Meldungen. Ein Sprung zwischen zwei
## Meldungen, der schneller wäre als MAX_SPEED, ist ein Teleport (Maul: nächster Abschnitt der Route) und
## wird nicht durchlaufen. Ohne neuere Meldung geht es höchstens MAX_AHEAD echte Sekunden geradeaus weiter.

const MAX_SAMPLES := 24
const MAX_SPEED := 15.0   ## Towerbreiten pro Spielsekunde; schneller = Teleport
const MAX_AHEAD := 0.3

var samples: Array = []   ## [Spielzeit, Vector2(, true = weitergerechnet)], aufsteigend
var gone_t := -1.0        ## nicht mehr gemeldet ab dieser Spielzeit


## synthetic: vom Mitspieler selbst auf der zuletzt gemeldeten Geraden weitergerechnet (maul_stream.gd). Eine echte
## Meldung ersetzt alle weitergerechneten Stellen, die neuer sind als sie.
func add(gt: float, p: Vector2, synthetic := false) -> void:
	gone_t = -1.0
	if not synthetic:
		while not samples.is_empty() and float(samples[-1][0]) > gt and samples[-1].size() > 2:
			samples.pop_back()
	var i := samples.size()
	while i > 0 and float(samples[i - 1][0]) > gt:
		i -= 1
	var sample := [gt, p, true] if synthetic else [gt, p]
	if i > 0 and is_equal_approx(float(samples[i - 1][0]), gt):
		if synthetic and samples[i - 1].size() == 2:
			return   # echte Meldung zur selben Zeit gilt
		samples[i - 1] = sample
		return
	samples.insert(i, sample)
	while samples.size() > MAX_SAMPLES:
		samples.pop_front()


func is_empty() -> bool:
	return samples.is_empty()


func at(t: float, time_scale := 1.0) -> Vector2:
	var n := samples.size()
	if n == 0:
		return Vector2.ZERO
	if t <= float(samples[0][0]):
		return samples[0][1]
	while samples.size() > 2 and float(samples[1][0]) < t - 1.0:
		samples.pop_front()
	n = samples.size()
	for i in range(n - 1, 0, -1):
		var a: Array = samples[i - 1]
		var b: Array = samples[i]
		if t >= float(a[0]) and t < float(b[0]):
			if _teleport(a, b):
				return a[1]
			return (a[1] as Vector2).lerp(b[1], (t - float(a[0])) / (float(b[0]) - float(a[0])))
	var last: Array = samples[n - 1]
	if n < 2 or _teleport(samples[n - 2], last):
		return last[1]
	var prev: Array = samples[n - 2]
	var vel: Vector2 = ((last[1] as Vector2) - (prev[1] as Vector2)) / (float(last[0]) - float(prev[0]))
	return (last[1] as Vector2) + vel * minf(t - float(last[0]), MAX_AHEAD * maxf(time_scale, 1.0))


static func _teleport(a: Array, b: Array) -> bool:
	var span := float(b[0]) - float(a[0])
	return span <= 0.0 or (a[1] as Vector2).distance_to(b[1]) > MAX_SPEED * span + 0.5
