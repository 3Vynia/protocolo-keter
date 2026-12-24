class_name Ally
extends Combatant
## Contained anomaly that helps the player for a few turns.

var def: EnemyDef
var turns_left: int


func _init(ally_id: String, enemy_def: EnemyDef) -> void:
	super(ally_id, 1)
	def = enemy_def
	turns_left = enemy_def.ally_turns
