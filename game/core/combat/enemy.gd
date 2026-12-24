class_name Enemy
extends Combatant
## Enemy in combat, with the move it announces for its next turn.

var def: EnemyDef
var next_move: String = ""
## Fake move that a badly disturbed player thinks they see. Empty if none.
var imagined_move: String = ""
var containment: int
var contained: bool = false
## Energy that must be kept to keep watching it, if it has "observed".
var watch_cost: int = 1
var frozen: bool = false
var provoked: bool = false
## Last card that wounded an "adaptive" enemy.
var adapted_to: String = ""
## Card that most recently took its health.
var wounded_by: String = ""
## A corpse can only be raised once.
var raised: bool = false
## It has left the combat ("intangible" enemies, to their pocket dimension).
var withdrawn: bool = false
var _moves_chosen: int = 0
var _repeats: int = 0


func _init(enemy_id: String, enemy_def: EnemyDef, hit_points: int) -> void:
	super(enemy_id, hit_points)
	def = enemy_def
	containment = enemy_def.containment


## Called at the end of the player's turn, with the Energy they have left.
## Watching costs more every turn in a row, until you have to blink.
func update_watch(energy_left: int) -> void:
	if def.trait_id != "observed":
		return
	frozen = energy_left >= watch_cost
	watch_cost = watch_cost + 1 if frozen else 1


## A "shy" enemy that is hit changes behaviour. Returns whether it just happened.
func provoke() -> bool:
	if def.trait_id != "shy" or provoked:
		return false
	provoked = true
	_moves_chosen = 0
	return true


## A contained enemy no longer takes part as an enemy, even if it keeps health.
func is_alive() -> bool:
	return super() and not contained and not withdrawn


func next_effects() -> Array[Dictionary]:
	return effects_of(next_move)


func effects_of(move: String) -> Array[Dictionary]:
	var effects: Array[Dictionary] = []
	effects.assign(def.moves[move])
	return effects


func choose_move(rng: SeededRng) -> void:
	var previous: String = next_move
	if provoked:
		next_move = def.provoked[_moves_chosen % def.provoked.size()]
	elif not def.sequence.is_empty():
		next_move = def.sequence[_moves_chosen % def.sequence.size()]
	else:
		next_move = _roll_move(rng)
	_moves_chosen += 1
	_repeats = _repeats + 1 if next_move == previous else 1


## Decides whether the next intent will look false to a broken mind.
func imagine(rng: SeededRng) -> void:
	var others: Array[String] = def.moves.keys()
	others.erase(next_move)
	var deceived: bool = rng.range_int(0, 1) == 1
	imagined_move = ""
	if deceived and not others.is_empty():
		imagined_move = others[rng.range_int(0, others.size() - 1)]


func _roll_move(rng: SeededRng) -> String:
	var options: Dictionary[String, int] = def.weights.duplicate()
	if def.max_repeat > 0 and _repeats >= def.max_repeat:
		options.erase(next_move)
	return rng.weighted(options)
