class_name ResultsScreen
extends Dim
## The end of a run: what got you (or that nothing did), how far you got,
## and one button to go again.

signal again()
signal to_menu()

var _body: VBoxContainer


func _ready() -> void:
	setup(0.86)
	visible = false
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UI.shadowed(UI.sb(UI.PANEL, 22, 0, Color.TRANSPARENT, 34, 28), 34, 0.55))
	p.custom_minimum_size = Vector2(820, 0)
	center(p)
	_body = UI.vbox(12)
	p.add_child(_body)


func _stat(label_text: String, value: String, color: Color = UI.TEXT) -> Control:
	var p := UI.panel(UI.PANEL2, 12, 12)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v := UI.vbox(0)
	var t := UI.title(value, 26, color)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var l := UI.label(label_text, 12, UI.DIM, true)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(l)
	p.add_child(v)
	return p


static func when(res: Dictionary) -> String:
	## "Wednesday, 14:20"
	return "%s, %s" % [Cfg.DAYS[clampi(int(res.day), 0, Cfg.LAST_DAY)], Cfg.fmt_time(float(res.time))]


func show_result(res: Dictionary) -> void:
	visible = true
	UI.clear(_body)
	var won := bool(res.won)
	var col := UI.GREEN if won else UI.RED
	var wk: Dictionary = res.week
	_body.add_child(UI.pill("%s  -  %s  -  %s" % [str(res.who).to_upper(), str(Cfg.diff(str(res.diff)).name).to_upper(), when(res).to_upper()], col, 12, true))
	_body.add_child(UI.title(str(res.title), 54, col))
	_body.add_child(UI.wrap(str(res.text), 18, UI.TEXT))
	if not won:
		_body.add_child(UI.wrap("%s ran out. %s" % [Game.bar_name(str(res.bar)), str(Game.bar_info(str(res.bar)).get("next", ""))], 14, UI.DIM))
	# The bars as they stood.
	var bars := UI.hbox(8)
	for id in res.bars:
		var v := float(res.bars[id])
		var bp := UI.panel(UI.PANEL2, 12, 10)
		bp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var bv := UI.vbox(3)
		var head := UI.hbox(5)
		head.add_child(UI.icon(UI.bar_icon(str(id)), 16, UI.bar_color(str(id))))
		head.add_child(UI.label(Game.bar_name(str(id)), 12, UI.TEXT, true))
		bv.add_child(head)
		var sb := StatBar.new()
		sb.color = UI.RED if v <= 0.5 else UI.bar_color(str(id))
		sb.value = v
		sb.shown = v
		sb.custom_minimum_size = Vector2(0, 10)
		bv.add_child(sb)
		bp.add_child(bv)
		bars.add_child(bp)
	_body.add_child(bars)
	var g := UI.hbox(8)
	g.add_child(_stat("SURVIVED", Cfg.fmt_survived(int(res.survived)), col))
	g.add_child(_stat("WORKED", Cfg.fmt_dur(float(wk.get("worked_min", 0))), UI.ACCENT))
	g.add_child(_stat("EARNED", "$%d" % int(res.earned), UI.ACCENT))
	var calls := int(wk.get("calls_answered", 0)) + int(wk.get("calls_missed", 0))
	g.add_child(_stat("CALLS PICKED UP", "%d of %d" % [int(wk.get("calls_answered", 0)), calls], UI.TEAL))
	_body.add_child(g)
	var record := Game.saves.best()
	var line := ""
	if not record.is_empty():
		if int(record.survived) <= int(res.survived):
			line = "That is the furthest you have got."
		else:
			line = "Your best: %s%s." % [Cfg.fmt_survived(int(record.survived)), " (the whole week)" if bool(record.won) else ""]
	var took: Array = []
	for pair in [["smoked", "drags"], ["drunk", "gulps"], ["toked", "tokes"], ["snorted", "lines"], ["rubbish_eaten", "wrappers eaten"]]:
		if int(wk.get(pair[0], 0)) > 0:
			took.append("%d %s" % [int(wk.get(pair[0], 0)), pair[1]])
	var extra := "%d bites  -  $%d spent" % [int(wk.get("bites", 0)), int(wk.get("spent", 0))]
	if not took.is_empty():
		extra += "  -  " + ", ".join(took)
	if line != "":
		extra = line + "   " + extra
	var el := UI.label(extra, 13, UI.DIM, true)
	el.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_body.add_child(el)
	_body.add_child(UI.gap(1, 4))
	var foot := UI.hbox(10)
	var b1 := UI.button("Main Menu", func(): to_menu.emit(), "ghost", 20)
	b1.custom_minimum_size = Vector2(220, 52)
	foot.add_child(b1)
	foot.add_child(UI.spacer())
	var b2 := UI.button("Another week" if won else "Start again from Monday", func(): again.emit(), "primary", 20)
	b2.custom_minimum_size = Vector2(320, 52)
	foot.add_child(b2)
	_body.add_child(foot)
	Bus.sfx.emit("win" if won else "fired")
