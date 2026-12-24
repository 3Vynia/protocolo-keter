class_name CardInstance
extends RefCounted
## A concrete copy of a card inside a deck.

var def: CardDef


func _init(card_def: CardDef) -> void:
	def = card_def


func can_upgrade() -> bool:
	return def.upgraded != null


func upgrade() -> bool:
	if not can_upgrade():
		return false
	def = def.upgraded
	return true


func cost() -> int:
	return def.cost


func has_keyword(keyword: String) -> bool:
	return def.keywords.has(keyword)
