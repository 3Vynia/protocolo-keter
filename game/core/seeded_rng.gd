class_name SeededRng
extends RefCounted
## Reproducible generator from a text seed.
## All the game's randomness must go through this class.

var seed_text: String
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _init(text: String) -> void:
	seed_text = text
	# SHA-256 so that similar seeds give unrelated sequences.
	_rng.seed = text.sha256_buffer().decode_s64(0)


## Creates an independent generator for a specific system.
## It does not consume rolls from this one, so creation order does not matter.
func stream(stream_name: String) -> SeededRng:
	return SeededRng.new("%s/%s" % [seed_text, stream_name])


## Integer between from and to, both included.
func range_int(from: int, to: int) -> int:
	return _rng.randi_range(from, to)


## Picks a key by its weight.
func weighted(weights: Dictionary[String, int]) -> String:
	var total: int = 0
	for weight: int in weights.values():
		total += weight
	var roll: int = range_int(1, total)
	for key: String in weights:
		roll -= weights[key]
		if roll <= 0:
			return key
	return ""


## Returns a shuffled copy (Fisher-Yates). Does not change the original.
func shuffled(items: Array) -> Array:
	var result: Array = items.duplicate()
	for i: int in range(result.size() - 1, 0, -1):
		var j: int = _rng.randi_range(0, i)
		var tmp: Variant = result[i]
		result[i] = result[j]
		result[j] = tmp
	return result


func get_state() -> int:
	return _rng.state


func set_state(state: int) -> void:
	_rng.state = state
