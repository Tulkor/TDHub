class_name NetClock
extends RefCounted
## Abspieluhr für Meldungen eines Mitspielers (Snapshot-Interpolation wie bei Valve/Gaffer on Games): zeigt
## DELAY echte Sekunden hinter dessen geschätzter Jetztzeit, damit fast immer eine neuere Meldung da ist, zu
## der hin gerechnet werden kann. Läuft mit seinem Spieltempo und gleicht Schwankungen sanft aus (höchstens
## MAX_DILATION schneller oder langsamer, Zeitdehnung wie bei Overwatch). Genutzt von remote_field.gd
## (Zuschauen, Koop) und maul_sync.gd; Gegner rechnen damit zwischen ihren Meldungen (enemy.gd, net_track.gd).

## Anzeigeverzögerung in echten Sekunden: etwa zwei Pakete (15 pro Sekunde), zwei verlorene überbrückt.
const DELAY := 0.15
## Weicht die Uhr mehr als so viele echte Sekunden vom Ziel ab, wird sie gesetzt statt nachgezogen.
const SNAP := 0.75
const MAX_DILATION := 0.1

var time_scale := 1.0   ## Spieltempo des Mitspielers
var snaps := 0          ## wie oft die Uhr gesetzt werden musste (Netz-Test)
var _latest_gt := -1.0  ## neueste Spielzeit aus einer Meldung
var _latest_at := 0     ## Ortszeit (µs), als sie ankam
var _clock := -1.0
var _frame := -1
var _last_tick := 0


## Spielzeit aus einer Meldung merken ("gt"; -1 = Meldung ohne Spielzeit).
func note(packet: Dictionary) -> float:
	if not packet.has("gt"):
		return -1.0
	var gt := float(packet.gt)
	Net.use_clock(self)
	if gt > _latest_gt:
		_latest_gt = gt
		_latest_at = Time.get_ticks_usec()
	return gt


## Gezeigte Spielzeit des Mitspielers, einmal pro Bild weitergestellt (-1 = noch keine Meldung).
func time() -> float:
	var frame := Engine.get_process_frames()
	if frame == _frame or _latest_gt < 0.0:
		return _clock
	_frame = frame
	var now := Time.get_ticks_usec()
	var real_dt := float(now - _last_tick) / 1000000.0 if _last_tick > 0 else 0.0
	_last_tick = now
	var ts := maxf(time_scale, 0.01)
	var target := _latest_gt + (float(now - _latest_at) / 1000000.0 - DELAY) * ts
	if _clock < 0.0 or absf(target - _clock) > SNAP * ts:
		if _clock >= 0.0:
			snaps += 1
		_clock = target
		return _clock
	var rate := clampf(1.0 + (target - _clock) / ts * 2.0, 1.0 - MAX_DILATION, 1.0 + MAX_DILATION)
	_clock += real_dt * ts * rate
	return _clock


## Wie weit die Anzeige hinter der neuesten Meldung liegt, in echten ms (negativ = sie rechnet schon voraus).
func buffer_ms() -> float:
	if _latest_gt < 0.0 or _clock < 0.0:
		return NAN
	return (_latest_gt - _clock) / maxf(time_scale, 0.01) * 1000.0


## Kam in der letzten Sekunde eine Meldung (sonst ruht der Mitspieler, z. B. zwischen den Wellen)?
func fresh() -> bool:
	return _latest_gt >= 0.0 and Time.get_ticks_usec() - _latest_at < 1000000
