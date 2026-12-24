class_name StoryScreen
extends Screen
## Narrative text typed out page by page.

const CHARS_PER_SECOND: float = 55.0

var next_button: Button
var _pages: Array[String] = []
var _page: int = 0
var _label: Label
var _tween: Tween


## Pages are the keys story.<id>.1, story.<id>.2...
func setup(id: String, scene: String, color: Color = UiKit.TEXT) -> void:
	build(scene, 0.62)
	_pages = pages_of(id)
	var column: VBoxContainer = centered()
	var heading: String = "story.%s.title" % id
	title(Localization.text(heading), column, 30, UiKit.BLOOD)
	_label = UiKit.paragraph("", 780, 21, color)
	_label.custom_minimum_size.y = 260
	_label.add_theme_constant_override("line_spacing", 8)
	column.add_child(_label)
	next_button = UiKit.button(Localization.text("ui.continue"), _advance)
	next_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(next_button)
	next_button.grab_focus.call_deferred()
	_show_page()


static func pages_of(id: String) -> Array[String]:
	var result: Array[String] = []
	while true:
		var key: String = "story.%s.%d" % [id, result.size() + 1]
		if Localization.text(key) == key:
			break
		result.append(Localization.text(key))
	return result


func _show_page() -> void:
	_label.text = _pages[_page]
	if not Fx.animations:
		return
	_label.visible_ratio = 0.0
	_tween = create_tween()
	_tween.tween_property(_label, "visible_ratio", 1.0, _label.text.length() / CHARS_PER_SECOND)


## If the text is still being typed, completes it; otherwise, turns the page.
## Enter or space also turn the page even if the button does not have focus.
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		_advance()


func _advance() -> void:
	if _tween != null and _tween.is_running():
		_tween.kill()
		_label.visible_ratio = 1.0
		return
	_page += 1
	if _page < _pages.size():
		_show_page()
	else:
		done.emit()
