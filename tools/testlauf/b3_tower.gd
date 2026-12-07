extends Tower
## Nur Beobachtung: keine zusätzlichen Zufallsaufrufe und keine Änderung von Treffern.

var attacks := 0  # Produktions-_attack-Aufrufe, bei Multishot mehrere pro Zyklus.
var attack_cycles := 0
var damaged_targets_per_cycle: Array = []
var positive_hit_contacts := 0
var off_cycle_hit_contacts := 0
var range_entries: Array = []
var _cycle_targets := {}
var _previous_range := {}
var _seen_range := {}


func _process(delta: float) -> void:
	var before := attacks
	var contacts_before := positive_hit_contacts
	_cycle_targets.clear()
	super(delta)
	if attacks > before:
		attack_cycles += 1
		damaged_targets_per_cycle.append(_cycle_targets.size())
	else:
		off_cycle_hit_contacts += positive_hit_contacts - contacts_before


func _attack(e) -> void:
	attacks += 1
	super(e)


func _hit(e, dmg: float) -> void:
	var was_alive: bool = not e.dead
	var hp_before: float = e.hp
	super(e, dmg)
	if was_alive and is_instance_valid(e) and e.hp < hp_before:
		positive_hit_contacts += 1
		# Instanz-IDs nur als interne Mengen-Schlüssel, niemals ins Protokoll.
		_cycle_targets[e.get_instance_id()] = true


func hit_metric_supported() -> bool:
	if _has_projectile_mods():
		return false
	for ab in abilities():
		if not str(ab.type) in ["splash", "multishot", "slow", "crit", "armor_reduce", "speed_aura", "damage_aura"]:
			return false
	return true


func sample_entries(enemies: Array, elapsed: float) -> void:
	var inside := {}
	for e in enemies:
		if e.dead or not can_target(e) or not in_range(e):
			continue
		var identity: int = e.get_instance_id()
		inside[identity] = true
		if _previous_range.has(identity):
			continue
		var nearest_world = null
		var nearest_path_gap = null
		var range_neighbors := 0
		for other in enemies:
			if other == e or other.dead or not can_target(other):
				continue
			var distance: float = e.pos.distance_to(other.pos)
			var gap: float = absf(e.traveled - other.traveled)
			nearest_world = distance if nearest_world == null else minf(float(nearest_world), distance)
			nearest_path_gap = gap if nearest_path_gap == null else minf(float(nearest_path_gap), gap)
			if in_range(other):
				range_neighbors += 1
		range_entries.append({"spawn": int(e.get_meta("b3_spawn", 0)), "time": elapsed,
			"first": not _seen_range.has(identity), "nearest_world": nearest_world,
			"nearest_path_gap": nearest_path_gap, "range_neighbors": range_neighbors})
		_seen_range[identity] = true
	_previous_range = inside


func measurement() -> Dictionary:
	var total_targets := 0
	for n in damaged_targets_per_cycle:
		total_targets += int(n)
	return {"attack_cycles": attack_cycles, "damaged_targets_per_cycle": damaged_targets_per_cycle,
		"mean_damaged_targets_per_cycle": float(total_targets) / attack_cycles if attack_cycles > 0 else 0.0,
		"positive_hit_contacts": positive_hit_contacts, "off_cycle_hit_contacts": off_cycle_hit_contacts,
		"hit_metric_supported": hit_metric_supported(), "range_entries": range_entries}
