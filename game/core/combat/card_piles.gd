class_name CardPiles
extends RefCounted
## Draw pile, hand, discard pile and exhausted cards of a combat.

const MAX_HAND: int = 10

var draw_pile: Array[CardInstance] = []
var hand: Array[CardInstance] = []
var discard_pile: Array[CardInstance] = []
var exhausted: Array[CardInstance] = []
var _rng: SeededRng


func _init(deck: Array[CardInstance], rng: SeededRng) -> void:
	_rng = rng
	draw_pile.assign(_rng.shuffled(deck))


## Draws a card, shuffling the discard pile in if the draw pile is empty.
## Returns null if the hand is full or no cards are left.
func draw() -> CardInstance:
	if hand.size() >= MAX_HAND:
		return null
	if draw_pile.is_empty():
		draw_pile.assign(_rng.shuffled(discard_pile))
		discard_pile.clear()
	if draw_pile.is_empty():
		return null
	var card: CardInstance = draw_pile.pop_back()
	hand.append(card)
	return card


## Puts a new card at a random place in the draw pile.
func insert(card: CardInstance) -> void:
	draw_pile.insert(_rng.range_int(0, draw_pile.size()), card)


## Empties the hand at the end of the turn. Returns the ethereal cards exhausted.
func discard_hand() -> Array[CardInstance]:
	var lost: Array[CardInstance] = []
	for card: CardInstance in hand:
		if card.has_keyword("ethereal"):
			lost.append(card)
		else:
			discard_pile.append(card)
	exhausted.append_array(lost)
	hand.clear()
	return lost


func total() -> int:
	return draw_pile.size() + hand.size() + discard_pile.size() + exhausted.size()
