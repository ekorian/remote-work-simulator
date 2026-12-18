class_name StoryCards
extends Dim
## The opening: who you are and what the job is, one card at a time, before
## Monday starts. What the cards say comes from Game.tutor.story().

signal done()

var _cards: Array = []
var _i := 0
var _title: Label
var _lines: VBoxContainer
var _next: Button
var _count: Label


func _ready() -> void:
	setup(0.9)
	visible = false
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UI.shadowed(UI.sb(Color(UI.PANEL, 0.98), 16, 2, Color(UI.ACCENT, 0.6), 38, 30), 34, 0.55))
	p.custom_minimum_size = Vector2(820, 0)
	center(p)
	var v := UI.vbox(14)
	p.add_child(v)
	_count = UI.label("", 12, UI.DIM, true)
	v.add_child(_count)
	_title = UI.title("", 46, UI.ACCENT)
	v.add_child(_title)
	_lines = UI.vbox(12)
	_lines.custom_minimum_size = Vector2(0, 190)
	v.add_child(_lines)
	var foot := UI.hbox(10)
	foot.add_child(UI.button("Skip", _finish, "ghost", 15))
	foot.add_child(UI.spacer())
	_next = UI.button("Next", _advance, "primary", 20)
	_next.custom_minimum_size = Vector2(190, 50)
	foot.add_child(_next)
	v.add_child(foot)


func open(cards: Array) -> void:
	_cards = cards
	_i = 0
	if _cards.is_empty():
		done.emit()
		return
	visible = true
	_show()


func _show() -> void:
	var card: Dictionary = _cards[_i]
	_count.text = "%d / %d" % [_i + 1, _cards.size()]
	_title.text = str(card.title)
	UI.clear(_lines)
	var n := 0
	for line in card.lines:
		var l := UI.wrap(str(line), 21, UI.TEXT)
		l.modulate.a = 0.0
		_lines.add_child(l)
		var tw := l.create_tween()
		tw.tween_interval(0.15 + 0.35 * n)
		tw.tween_property(l, "modulate:a", 1.0, 0.35)
		n += 1
	_next.text = "Start Monday" if _i == _cards.size() - 1 else "Next"


func _advance() -> void:
	if _i >= _cards.size() - 1:
		_finish()
		return
	_i += 1
	_show()


func _finish() -> void:
	if visible:
		visible = false
		done.emit()


func _unhandled_key_input(e: InputEvent) -> void:
	if not visible:
		return
	var k := e as InputEventKey
	if k != null and k.pressed and not k.echo and k.physical_keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER, KEY_E]:
		get_viewport().set_input_as_handled()
		_advance()
