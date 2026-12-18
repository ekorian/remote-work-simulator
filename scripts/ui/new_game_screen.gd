class_name NewGameScreen
extends Control
## New game: how hard, and who. "Who" is one of the authored characters
## (a look, a few traits, perhaps a habit) or one you put together yourself.

signal start(difficulty: String, look: Dictionary, tutorial: bool)
signal back()
signal look_changed(look: Dictionary)

const CUSTOM := "custom"
const HABIT_KIT := {"smoke": ["cig_pack"], "drink": ["beer_can", "beer_can"], "weed": ["joint"], "coke": ["coke_bag"]}

var diff := "survivor"
var who := GameManager.DEFAULT_CHARACTER        ## character id, or CUSTOM
var look: Dictionary = {}                        ## what goes to the game: the chosen look
var custom: Dictionary = Character.DEFAULT_LOOK.duplicate()
var tutorial := true
var _cards: Dictionary = {}
var _who_cards: Dictionary = {}
var _detail: VBoxContainer
var _swatches: Dictionary = {}
var _tut_btn: Button


func _ready() -> void:
	UI.full(self)
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom["character"] = ""
	custom["habits"] = []
	var shade := ColorRect.new()
	shade.color = Color(0.055, 0.065, 0.07, 0.5)
	UI.full(shade)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(shade)
	var root := UI.hbox(18)
	UI.full(root)
	root.offset_left = 40
	root.offset_right = -40
	root.offset_top = 34
	root.offset_bottom = -34
	add_child(root)
	# Difficulty
	var dp := PanelContainer.new()
	dp.add_theme_stylebox_override("panel", UI.shadowed(UI.sb(Color(UI.PANEL, 0.96), 18, 0, Color.TRANSPARENT, 20, 18), 24, 0.4))
	dp.custom_minimum_size = Vector2(390, 0)
	root.add_child(dp)
	var dv := UI.vbox(9)
	dp.add_child(dv)
	dv.add_child(UI.title("Choose your work ethic", 28))
	# Just the names. What each one means is on the "?" (hover it, or the card).
	for id in Cfg.DIFF_ORDER:
		var d: Dictionary = Db.difficulties[id]
		var c := UI.Clicky.new()
		c.setup(UI.PANEL2, UI.LINE, 2, false, 12)
		var h := UI.hbox(8)
		var nm := UI.title(str(d.name), 20, d.color)
		nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(nm)
		h.add_child(UI.pill("?", UI.DIM, 13))
		c.add_child(h)
		c.tooltip_text = diff_tip(d)
		c.pressed.connect(_pick_diff.bind(str(id)))
		dv.add_child(c)
		_cards[id] = c
	dv.add_child(UI.spacer())
	var foot := UI.hbox(10)
	foot.add_child(UI.button("Back", func(): back.emit(), "ghost", 18))
	foot.add_child(UI.spacer())
	dv.add_child(foot)
	# Spacer where the 3D character shows through
	var mid := UI.spacer()
	root.add_child(mid)
	# Character
	var cp := PanelContainer.new()
	cp.add_theme_stylebox_override("panel", UI.shadowed(UI.sb(Color(UI.PANEL, 0.96), 18, 0, Color.TRANSPARENT, 20, 18), 24, 0.4))
	cp.custom_minimum_size = Vector2(500, 0)
	root.add_child(cp)
	var cv := UI.vbox(9)
	cp.add_child(cv)
	cv.add_child(UI.title("Who are you?", 28))
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	cv.add_child(grid)
	for id in Db.character_order() + [CUSTOM]:
		var c := UI.Clicky.new()
		c.setup(UI.PANEL2, UI.LINE, 1, false, 10)
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var v := UI.vbox(1)
		var custom_card: bool = str(id) == CUSTOM
		var nm := UI.title("Custom" if custom_card else str(Db.characters[id].name), 15)
		nm.clip_text = true
		v.add_child(nm)
		v.add_child(UI.label("Build your own" if custom_card else habit_text(Db.characters[id].habits), 11, UI.DIM, true))
		c.add_child(v)
		c.pressed.connect(_pick_who.bind(str(id)))
		grid.add_child(c)
		_who_cards[id] = c
	_detail = UI.vbox(7)
	var sc := UI.scroll(_detail)
	cv.add_child(sc)
	var th := UI.hbox(10)
	th.add_child(UI.label("Guided first day", 14))
	_tut_btn = UI.button("ON", Callable(), "ghost", 14)
	_tut_btn.pressed.connect(func():
		tutorial = not tutorial
		_tut_btn.text = "ON" if tutorial else "OFF"
		Bus.sfx.emit("click")
	)
	th.add_child(_tut_btn)
	th.add_child(UI.label("The story so far, and somebody to tell you what to do.", 12, UI.DIM))
	cv.add_child(th)
	var go := UI.button("Clock in", func():
		start.emit(diff, look.duplicate(true), tutorial)
	, "primary", 26)
	go.custom_minimum_size = Vector2(0, 62)
	cv.add_child(go)


static func diff_tip(d: Dictionary) -> String:
	## What a difficulty means, for its tooltip: tag and score, then the
	## description broken into lines (tooltips do not wrap by themselves).
	var lines: Array = ["%s  -  score x%.1f" % [str(d.tag), float(d.score)]]
	var line := ""
	for word in str(d.desc).split(" "):
		if line != "" and line.length() + word.length() + 1 > 52:
			lines.append(line)
			line = ""
		line += ("" if line == "" else " ") + word
	if line != "":
		lines.append(line)
	return "\n".join(lines)


static func habit_text(habits: Array) -> String:
	## "Smokes", "Drinks", "Smokes, weed", "3 habits" or "No habits".
	var words := {"smoke": "smokes", "drink": "drinks", "weed": "weed", "coke": "coke"}
	if habits.size() > 2:
		return "%d habits" % habits.size()
	var parts: Array = []
	for h in habits:
		parts.append(str(words.get(str(h), h)))
	return ", ".join(parts).capitalize() if not parts.is_empty() else "No habits"


func open() -> void:
	visible = true
	_pick_diff(diff)
	_pick_who(who)


func _pick_diff(id: String) -> void:
	diff = id
	for k in _cards:
		_mark(_cards[k], k == id, Db.difficulties[k].color, 12)


func _mark(c: UI.Clicky, on: bool, col: Color, radius: int) -> void:
	c._normal = UI.sb(UI.PANEL2.lightened(0.06) if on else UI.PANEL2, radius, 3 if on else 1, col if on else UI.LINE, 12, 9)
	c._hover = c._normal
	c.add_theme_stylebox_override("panel", c._normal)


func _pick_who(id: String) -> void:
	who = id if (id == CUSTOM or Db.characters.has(id)) else GameManager.DEFAULT_CHARACTER
	for k in _who_cards:
		_mark(_who_cards[k], k == who, UI.ACCENT, 10)
	UI.clear(_detail)
	_swatches.clear()
	if who == CUSTOM:
		_build_custom()
	else:
		_build_sheet(Db.characters[who])
	_emit()


func _emit() -> void:
	if who == CUSTOM:
		look = custom.duplicate(true)
		look["kit"] = []
		for h in custom.get("habits", []):
			look["kit"] += HABIT_KIT.get(str(h), [])
	else:
		look = (Db.characters[who].look as Dictionary).duplicate(true)
		look["character"] = who
	look_changed.emit(look)


# --- An authored character: who they are and what that does ------------------------

func _build_sheet(def: Dictionary) -> void:
	_detail.add_child(UI.title(str(def.name), 24, UI.ACCENT))
	_detail.add_child(UI.wrap(str(def.tagline), 14, UI.TEXT))
	_detail.add_child(UI.wrap(str(def.blurb), 13, UI.DIM))
	_detail.add_child(UI.gap(1, 2))
	for line in def.perks:
		_detail.add_child(_point("+", str(line), UI.GREEN))
	for line in def.flaws:
		_detail.add_child(_point("-", str(line), UI.RED))
	if not def.habits.is_empty():
		_detail.add_child(UI.gap(1, 2))
		_detail.add_child(UI.wrap("Habits fall all day. Let one run low and lies land worse and you cannot relax; let it run out and it costs Health. The Tabac next door sells most of it.", 12, UI.DIM))


func _point(mark: String, text: String, col: Color) -> Control:
	var h := UI.hbox(8)
	var m := UI.title(mark, 16, col)
	m.custom_minimum_size = Vector2(14, 0)
	m.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	h.add_child(m)
	h.add_child(UI.wrap(text, 13, UI.TEXT))
	return h


# --- Your own ---------------------------------------------------------------------

func _build_custom() -> void:
	var name_row := UI.hbox(8)
	name_row.add_child(_row_label("Name"))
	var name_edit := LineEdit.new()
	name_edit.max_length = 14
	name_edit.text = str(custom.name)
	name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_edit.text_changed.connect(func(t: String):
		custom.name = t.strip_edges() if t.strip_edges() != "" else "Alex"
		look["name"] = custom.name
	)
	name_row.add_child(name_edit)
	_detail.add_child(name_row)
	_swatch_row("Skin", "skin", Character.SKINS)
	_swatch_row("Hair colour", "hair_color", Character.HAIR_COLORS)
	_swatch_row("Hoodie", "shirt", Character.SHIRTS)
	_swatch_row("Trousers", "pants", Character.PANTS)
	_cycle_row("Hair", "hair", Character.HAIR_STYLES)
	_cycle_row("Beard", "beard", Character.BEARDS)
	_cycle_row("Build", "build", Character.BUILDS.keys(), Character.BUILDS.values())
	_cycle_row("Height", "height", Character.HEIGHTS.keys(), Character.HEIGHTS.values())
	_cycle_row("Accessory", "accessory", Character.ACCESSORIES)
	# Habits are optional for a character of your own: a bar to keep up, and something in your pocket.
	var hr := UI.hbox(6)
	hr.add_child(_row_label("Habits"))
	for h in Needs.HABITS:
		var b := UI.button(str(Needs.HABITS[h].name), Callable(), "ghost", 13)
		b.toggle_mode = true
		b.button_pressed = str(h) in custom.habits
		b.toggled.connect(func(on: bool):
			var list: Array = custom.habits
			list.erase(str(h))
			if on:
				list.append(str(h))
			custom["cig"] = "smoke" in list or "weed" in list
			custom["red_eyes"] = "weed" in list
			Bus.sfx.emit("click")
			_emit()
		)
		b.add_theme_stylebox_override("pressed", UI.sb(Color(UI.ACCENT, 0.35), 10, 1, UI.ACCENT, 12, 8))
		hr.add_child(b)
	_detail.add_child(hr)
	var gh := UI.hbox(10)
	gh.add_child(UI.wrap("No traits, good or bad. Habits are up to you.", 12, UI.DIM))
	gh.add_child(UI.button("Randomise", _randomise, "ghost", 13))
	_detail.add_child(gh)


func _row_label(text: String) -> Label:
	var l := UI.label(text, 13, UI.DIM, true)
	l.custom_minimum_size = Vector2(86, 0)
	return l


func _swatch_row(label_text: String, key: String, colors: Array) -> void:
	var h := UI.hbox(5)
	h.add_child(_row_label(label_text))
	_detail.add_child(h)
	var list: Array = []
	for i in colors.size():
		var b := UI.Clicky.new()
		b.custom_minimum_size = Vector2(34, 26)
		b.pressed.connect(func():
			custom[key] = i
			_refresh_swatches()
			_emit()
		)
		h.add_child(b)
		list.append(b)
	_swatches[key] = {"buttons": list, "colors": colors}
	_refresh_swatches()


func _refresh_swatches() -> void:
	for key in _swatches:
		var e: Dictionary = _swatches[key]
		for i in e.buttons.size():
			var b: UI.Clicky = e.buttons[i]
			var on: bool = int(custom[key]) == i
			var sbx := UI.sb(e.colors[i], 8, 3 if on else 0, Color.WHITE)
			b._normal = sbx
			b._hover = UI.sb((e.colors[i] as Color).lightened(0.15), 8, 3 if on else 1, Color.WHITE)
			b.add_theme_stylebox_override("panel", sbx)


func _cycle_row(label_text: String, key: String, names: Array, values: Array = []) -> void:
	## A "< name >" picker for options that are shapes rather than colours.
	## `values` holds what goes in the look for each name (its index if empty).
	var h := UI.hbox(8)
	h.add_child(_row_label(label_text))
	_detail.add_child(h)
	var at := [0]
	if values.is_empty():
		at[0] = int(custom.get(key, 0)) % names.size()
	else:
		at[0] = maxi(0, values.find(custom.get(key, 1.0)))
	var name_l := UI.title(str(names[at[0]]), 15)
	name_l.custom_minimum_size = Vector2(150, 0)
	name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var step := func(d: int):
		at[0] = posmod(at[0] + d, names.size())
		custom[key] = at[0] if values.is_empty() else values[at[0]]
		name_l.text = str(names[at[0]])
		Bus.sfx.emit("click")
		_emit()
	h.add_child(UI.button("<", step.bind(-1), "ghost", 14))
	h.add_child(name_l)
	h.add_child(UI.button(">", step.bind(1), "ghost", 14))


func _randomise() -> void:
	custom.skin = randi() % Character.SKINS.size()
	custom.hair = randi() % Character.HAIR_STYLES.size()
	custom.hair_color = randi() % Character.HAIR_COLORS.size()
	custom.shirt = randi() % Character.SHIRTS.size()
	custom.pants = randi() % Character.PANTS.size()
	custom.accessory = randi() % Character.ACCESSORIES.size()
	custom["beard"] = randi() % Character.BEARDS.size()
	custom["build"] = Character.BUILDS.values()[randi() % Character.BUILDS.size()]
	custom["height"] = Character.HEIGHTS.values()[randi() % Character.HEIGHTS.size()]
	_pick_who(CUSTOM)
