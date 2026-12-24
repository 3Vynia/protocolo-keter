class_name Player
extends Combatant
## The character in combat: a participant that can also lose their Sanity.

const MAX_SANITY: int = 100
## Sanity thresholds. The madness level is how many have been reached.
const SANITY_THRESHOLDS: Array[int] = [75, 50, 25, 0]

var sanity: int


func _init(maximum_hp: int, current_hp: int = maximum_hp, current_sanity: int = MAX_SANITY) -> void:
	super("player", maximum_hp, current_hp)
	sanity = clampi(current_sanity, 0, MAX_SANITY)


## From 0 (sane) to 4 (Sanity exhausted).
func madness_level() -> int:
	var level: int = 0
	for threshold: int in SANITY_THRESHOLDS:
		if sanity <= threshold:
			level += 1
	return level


## Adds or removes Sanity. Returns the actual change.
func change_sanity(amount: int) -> int:
	var before: int = sanity
	sanity = clampi(sanity + amount, 0, MAX_SANITY)
	return sanity - before
