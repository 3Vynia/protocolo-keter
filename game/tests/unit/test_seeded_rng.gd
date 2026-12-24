extends TestCase


func _rolls(rng: SeededRng, count: int = 20) -> Array[int]:
	var result: Array[int] = []
	for i: int in count:
		result.append(rng.range_int(0, 1000000))
	return result


func test_same_seed_same_sequence() -> void:
	check_eq(_rolls(SeededRng.new("SITIO-19")), _rolls(SeededRng.new("SITIO-19")), "same seed")


func test_different_seed_different_sequence() -> void:
	check(_rolls(SeededRng.new("A")) != _rolls(SeededRng.new("B")), "different seeds")


func test_streams_are_independent() -> void:
	var fresh: SeededRng = SeededRng.new("X")
	var used: SeededRng = SeededRng.new("X")
	_rolls(used)
	_rolls(used.stream("map"))
	check_eq(_rolls(used.stream("deck")), _rolls(fresh.stream("deck")), "deck stream")
	check(_rolls(fresh.stream("map")) != _rolls(fresh.stream("deck")), "different streams")


func test_shuffle_is_reproducible_and_keeps_items() -> void:
	var items: Array = range(30)
	var first: Array = SeededRng.new("S").shuffled(items)
	check_eq(first, SeededRng.new("S").shuffled(items), "same shuffle")
	check(first != items, "changes the order")
	check_eq(items, range(30), "does not change the original")
	first.sort()
	check_eq(first, items, "keeps the items")


func test_state_can_be_restored() -> void:
	var rng: SeededRng = SeededRng.new("S")
	_rolls(rng)
	var state: int = rng.get_state()
	var expected: Array[int] = _rolls(rng)
	rng.set_state(state)
	check_eq(_rolls(rng), expected, "continues the same")


## Fixed values: if they change, shared seeds stop working.
func test_golden_sequence() -> void:
	check_eq(_rolls(SeededRng.new("KETER"), 4), [784761, 338932, 301449, 512181] as Array[int], "KETER sequence")
