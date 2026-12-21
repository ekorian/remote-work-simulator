class_name PauseMenu
extends Dim

signal resume()
signal restart()
signal to_menu()

var _body: VBoxContainer
var _mode := "main"


func _ready() -> void:
	setup(0.72)
	visible = false
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UI.shadowed(UI.sb(UI.PANEL, 20, 0, Color.TRANSPARENT, 26, 22), 30, 0.5))
	p.custom_minimum_size = Vector2(560, 0)
	center(p)
	_body = UI.vbox(9)
	p.add_child(_body)


func open() -> void:
	visible = true
	_mode = "main"
	_build()


func back() -> bool:
	## Esc: returns true if it handled the key (went up a level).
	if _mode != "main":
		_mode = "main"
		_build()
		return true
	return false


func _nav(mode: String) -> void:
	_mode = mode
	_build()


func _build() -> void:
	UI.clear(_body)
	match _mode:
		"main":
			_body.add_child(UI.title("Paused", 34))
			_body.add_child(UI.label("%s, %s  -  %s" % [Game.time.day_name(), Cfg.fmt_time(Game.time.minute), str(Game.diff().name)], 14, UI.DIM))
			_body.add_child(UI.gap(1, 6))
			_body.add_child(_big("Resume", func(): resume.emit(), true))
			_body.add_child(_big("How to Play", _nav.bind("how")))
			_body.add_child(_big("Settings", _nav.bind("settings")))
			_body.add_child(_big("Start again from Monday", _nav.bind("restart")))
			_body.add_child(_big("Save and quit to the menu", func(): to_menu.emit()))
		"restart":
			_body.add_child(UI.title("Start again?", 28))
			_body.add_child(UI.wrap("This week is thrown away and Monday starts over, as the same person.", 15, UI.DIM))
			_body.add_child(_big("Yes, start again from Monday", func(): restart.emit(), true))
			_body.add_child(_big("No, carry on", _nav.bind("main")))
		"settings":
			_body.add_child(UI.title("Settings", 28))
			_body.add_child(Panels.settings_panel())
			_body.add_child(_big("Back", _nav.bind("main")))
		"how":
			_body.add_child(UI.title("How to Play", 28))
			_body.add_child(Panels.how_to_panel())
			_body.add_child(Panels.controls_panel())
			_body.add_child(_big("Back", _nav.bind("main")))


func _big(text: String, cb: Callable, primary: bool = false) -> Button:
	var b := UI.button(text, cb, "primary" if primary else "ghost", 19)
	b.custom_minimum_size = Vector2(0, 46)
	return b
