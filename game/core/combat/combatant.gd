class_name Combatant
extends RefCounted
## State of anyone taking part in a combat.

## Statuses that lose a stack at the end of each round.
const DECAYING: Array[String] = ["vulnerable", "weak"]

## Stable identifier within the combat: "player", "enemy_0"...
var id: String
var max_hp: int
var hp: int
var block: int = 0
var _statuses: Dictionary[String, int] = {}
var _fresh: Array[String] = []


func _init(combatant_id: String, maximum_hp: int, current_hp: int = maximum_hp) -> void:
	id = combatant_id
	max_hp = maximum_hp
	hp = clampi(current_hp, 0, maximum_hp)


func is_alive() -> bool:
	return hp > 0


func status(status_name: String) -> int:
	return _statuses.get(status_name, 0)


func statuses() -> Dictionary[String, int]:
	return _statuses.duplicate()


## With fresh, the status does not lose a stack at the end of the current round.
## Otherwise a status an enemy applies to the player would expire before it acts.
func add_status(status_name: String, amount: int, fresh: bool = false) -> void:
	if fresh and status(status_name) == 0:
		_fresh.append(status_name)
	_statuses[status_name] = status(status_name) + amount
	if _statuses[status_name] <= 0:
		_statuses.erase(status_name)


func end_round() -> void:
	for status_name: String in DECAYING:
		if status(status_name) > 0 and not _fresh.has(status_name):
			add_status(status_name, -1)
	_fresh.clear()


## Loses health that Block does not protect. Returns the health lost.
func lose_hp(amount: int) -> int:
	var lost: int = mini(amount, hp)
	hp -= lost
	return lost


## Takes a hit: Block absorbs it first. Returns the health lost.
func take_hit(amount: int) -> int:
	var absorbed: int = mini(amount, block)
	block -= absorbed
	return lose_hp(amount - absorbed)


func heal(amount: int) -> int:
	var healed: int = mini(amount, max_hp - hp)
	hp += healed
	return healed
