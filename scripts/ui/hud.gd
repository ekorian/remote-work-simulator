class_name Hud
extends Control
## HUD — the clock, the bars that must not run out, the one line that says
## what to do next, the boss's call, interaction prompts, the activity you are
## sat at, and toasts.

signal option_chosen(thing: Interactable, option_id: String)
signal menu_closed()

const COL_W := 348.0

var world: World

var _clock_card: Control
var _time: Label
var _day: Label
var _count: Label
var _hours: Label
var _speed: PanelContainer
var _bars_box: VBoxContainer
var _rows: Dictionary = {}           ## bar id -> {bar, val, left}
var _bar_sig := "?"
var _money: Label
var _rate: Label
var _buffs: HFlowContainer
var _coach: PanelContainer         ## "what now": one line, always there unless tips are off
var _coach_label: Label
var _coach_text := ""
var _coach_tick := 0.0
var _call: PanelContainer          ## the boss is ringing
var _call_label: Label
var _call_bar: StatBar
var _danger: Control               ## the edge of the screen goes red when a bar is nearly out
var _danger_level := 0.0
var _prompt: PanelContainer
var _prompt_title: Label
var _prompt_hint: Label
var _key: Label
var _cross: Control
var _held: PanelContainer
var _held_title: Label
var _held_hint: Label
var _held_keys: Label
var _pockets: HBoxContainer
var _icons: ItemIcons
var _pocket_sig := ""
var _act: PanelContainer
var _act_label: Label
var _act_bar: StatBar
var _toasts: VBoxContainer
var _menu: PanelContainer
var _menu_thing: Interactable
var _column: VBoxContainer
var _dirty := true
var _t := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.full(self)
	_build_danger()
	_build_clock()
	_build_column()
	_build_bottom()
	_build_toasts()
	Game.economy.money_changed.connect(_on_money)
	Game.needs.changed.connect(func(): _dirty = true)
	Bus.toast.connect(toast)
	Bus.state_loaded.connect(_on_loaded)
	Game.day_started.connect(func(_d): _dirty = true)
	Game.time.minute_passed.connect(func(): _dirty = true)


func _on_loaded() -> void:
	_dirty = true
	_bar_sig = "?"
	_coach_text = ""
	UI.clear(_toasts)


# ---------------------------------------------------------------------------
# Construction
# ---------------------------------------------------------------------------

func _card() -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UI.shadowed(UI.sb(Color(UI.PANEL, 0.94), 16, 0, Color.TRANSPARENT, 14, 12), 14, 0.28))
	return p


func _build_danger() -> void:
	_danger = Control.new()
	_danger.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.full(_danger)
	_danger.draw.connect(_draw_danger)
	add_child(_danger)


func _draw_danger() -> void:
	if _danger_level <= 0.01:
		return
	var a := _danger_level * (0.34 + 0.18 * sin(_t * 6.0))
	var w := 30.0
	var col := Color(UI.RED, a)
	_danger.draw_rect(Rect2(0, 0, size.x, w), col)
	_danger.draw_rect(Rect2(0, size.y - w, size.x, w), col)
	_danger.draw_rect(Rect2(0, w, w, size.y - w * 2.0), col)
	_danger.draw_rect(Rect2(size.x - w, w, w, size.y - w * 2.0), col)


func _build_clock() -> void:
	var p := _card()
	p.position = Vector2(16, 16)
	p.custom_minimum_size = Vector2(250, 0)
	add_child(p)
	_clock_card = p
	var v := UI.vbox(4)
	p.add_child(v)
	var top := UI.hbox(10)
	v.add_child(top)
	_time = UI.title("08:00", 44)
	top.add_child(_time)
	var side := UI.vbox(2)
	side.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(side)
	_day = UI.title("MONDAY", 17, UI.ACCENT)
	side.add_child(_day)
	_count = UI.label("Day 1 of 5", 12, UI.DIM, true)
	side.add_child(_count)
	_hours = UI.label("", 13, UI.TEXT, true)
	v.add_child(_hours)
	_speed = UI.pill(">> FAST", UI.TEAL, 11, true)
	_speed.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	v.add_child(_speed)


func _build_rows() -> void:
	## One row per bar: the four everybody has, then this character's habits.
	var ids: Array = Game.bars()
	var sig := ",".join(ids)
	if sig == _bar_sig:
		return
	_bar_sig = sig
	UI.clear(_bars_box)
	_rows.clear()
	for id in ids:
		var bar := str(id)
		var info := Game.bar_info(bar)
		var col: Color = UI.bar_color(bar)
		var row := UI.hbox(8)
		row.add_child(UI.icon(UI.bar_icon(bar), 22, col))
		var name_l := UI.label(str(info.name), 15, UI.TEXT, true)
		name_l.custom_minimum_size = Vector2(58, 0)
		row.add_child(name_l)
		var b := StatBar.new()
		b.color = col
		b.ticks = [int(Cfg.LOW)]
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.custom_minimum_size = Vector2(60, 16)
		row.add_child(b)
		var val := UI.title("100", 18)
		val.custom_minimum_size = Vector2(36, 0)
		val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(val)
		var left := UI.label("", 12, UI.RED, true)
		left.custom_minimum_size = Vector2(48, 0)
		row.add_child(left)
		row.tooltip_text = "%s: %s At zero you lose." % [str(info.name), str(info.tip)]
		_bars_box.add_child(row)
		_rows[bar] = {"bar": b, "val": val, "left": left}


func _build_column() -> void:
	_column = UI.vbox(10)
	_column.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_column.anchor_left = 1.0
	_column.anchor_right = 1.0
	_column.offset_left = -(COL_W + 16.0)
	_column.offset_right = -16.0
	_column.offset_top = 16.0
	_column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_column)
	# The bars
	var p := _card()
	_column.add_child(p)
	var v := UI.vbox(8)
	p.add_child(v)
	var head := UI.label("KEEP EVERY BAR ABOVE ZERO", 11, UI.DIM, true)
	v.add_child(head)
	_bars_box = UI.vbox(8)
	v.add_child(_bars_box)
	var foot := UI.hbox(8)
	v.add_child(foot)
	foot.add_child(UI.icon("coin", 18, UI.ACCENT))
	_money = UI.title("$0", 18, UI.ACCENT)
	foot.add_child(_money)
	_rate = UI.label("", 12, UI.DIM)
	_rate.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rate.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	foot.add_child(_rate)
	foot.tooltip_text = "Money. The computer pays by the minute, from 09:00 to 17:00. Food and everything else costs."
	_buffs = HFlowContainer.new()
	_buffs.add_theme_constant_override("h_separation", 5)
	_buffs.add_theme_constant_override("v_separation", 5)
	v.add_child(_buffs)
	# The boss is ringing.
	_call = PanelContainer.new()
	_call.add_theme_stylebox_override("panel", UI.shadowed(UI.sb(Color("5c2630"), 14, 2, UI.RED, 14, 10), 14, 0.3))
	_call.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_call.visible = false
	_column.add_child(_call)
	var cv := UI.vbox(5)
	_call.add_child(cv)
	var ch := UI.hbox(8)
	ch.add_child(UI.icon("call", 24, UI.TEXT))
	ch.add_child(UI.title("%s IS CALLING" % Cfg.BOSS.to_upper(), 19))
	cv.add_child(ch)
	_call_label = UI.wrap("", 13, Color("ffd3da"))
	cv.add_child(_call_label)
	_call_bar = StatBar.new()
	_call_bar.color = UI.RED
	_call_bar.custom_minimum_size = Vector2(0, 8)
	cv.add_child(_call_bar)
	# What now: the one thing most worth doing.
	_coach = PanelContainer.new()
	_coach.add_theme_stylebox_override("panel", UI.sb(Color(UI.INK, 0.86), 12, 0, UI.TEAL, 12, 9))
	_coach.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_column.add_child(_coach)
	var cc := UI.vbox(2)
	_coach.add_child(cc)
	cc.add_child(UI.label("WHAT NOW", 11, UI.TEAL, true))
	_coach_label = UI.wrap("", 14, UI.TEXT)
	cc.add_child(_coach_label)


func _build_bottom() -> void:
	# Crosshair: a dot that opens into a ring over something you can use.
	_cross = Control.new()
	_cross.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cross.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_cross.draw.connect(_draw_cross)
	add_child(_cross)
	# What is in your hand, and what you can do with it.
	_held = _card()
	_held.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_held.visible = false
	add_child(_held)
	var hv := UI.vbox(2)
	_held.add_child(hv)
	_held_title = UI.title("", 18)
	hv.add_child(_held_title)
	_held_hint = UI.label("", 13, UI.DIM)
	hv.add_child(_held_hint)
	_held_keys = UI.label("", 12, UI.ACCENT, true)
	hv.add_child(_held_keys)
	# Pockets: one square per thing you are carrying.
	_icons = ItemIcons.new()
	add_child(_icons)
	_pockets = UI.hbox(5)
	_pockets.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_pockets)
	# Interaction prompt
	_prompt = _card()
	_prompt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_prompt)
	var h := UI.hbox(12)
	_prompt.add_child(h)
	var key := UI.pill("E", UI.ACCENT, 18, true)
	_key = key.get_child(0)
	h.add_child(key)
	var v := UI.vbox(1)
	h.add_child(v)
	_prompt_title = UI.title("", 19)
	v.add_child(_prompt_title)
	_prompt_hint = UI.label("", 13, UI.DIM)
	v.add_child(_prompt_hint)
	_prompt.visible = false
	# What you are sat doing
	_act = _card()
	_act.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_act)
	var av := UI.vbox(7)
	_act.add_child(av)
	var ah := UI.hbox(10)
	av.add_child(ah)
	ah.add_child(UI.icon("fast", 18, UI.TEAL))
	_act_label = UI.title("", 18)
	_act_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ah.add_child(_act_label)
	ah.add_child(UI.pill("E  stop", UI.ACCENT, 12, true))
	_act_bar = StatBar.new()
	_act_bar.color = UI.TEAL
	_act_bar.custom_minimum_size = Vector2(380, 10)
	av.add_child(_act_bar)
	_act.visible = false
	# Object options menu
	_menu = _card()
	_menu.visible = false
	add_child(_menu)


func _build_toasts() -> void:
	_toasts = UI.vbox(6)
	_toasts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toasts.anchor_left = 0.5
	_toasts.anchor_right = 0.5
	_toasts.offset_left = -270.0
	_toasts.offset_right = 270.0
	_toasts.offset_top = 14.0
	_toasts.offset_bottom = 14.0
	_toasts.grow_vertical = Control.GROW_DIRECTION_END
	_toasts.alignment = BoxContainer.ALIGNMENT_BEGIN
	add_child(_toasts)


# ---------------------------------------------------------------------------
# Toasts
# ---------------------------------------------------------------------------

func toast(text: String, kind: String = "info") -> void:
	if not is_inside_tree():
		return
	while _toasts.get_child_count() >= 3:
		var old := _toasts.get_child(0)
		_toasts.remove_child(old)
		old.queue_free()
	var col := UI.DIM
	var icon_name := "dot"
	match kind:
		"good":
			col = UI.GREEN
			icon_name = "check"
		"bad":
			col = UI.RED
			icon_name = "warn"
		"warn":
			col = UI.ACCENT
			icon_name = "warn"
		"money":
			col = UI.ACCENT
			icon_name = "coin"
		"tip":
			col = UI.PURPLE
			icon_name = "spark"
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UI.shadowed(UI.sb(Color(UI.INK, 0.93), 12, 2, Color(col, 0.75), 12, 8), 10, 0.3))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var h := UI.hbox(9)
	h.add_child(UI.icon(icon_name, 18, col))
	var l := UI.wrap(text, 14)
	h.add_child(l)
	p.add_child(h)
	_toasts.add_child(p)
	p.modulate.a = 0.0
	var life := clampf(2.6 + float(text.length()) * 0.045, 3.2, 7.0)
	var tw := p.create_tween()
	tw.tween_property(p, "modulate:a", 1.0, 0.18)
	tw.tween_interval(life)
	tw.tween_property(p, "modulate:a", 0.0, 0.4)
	tw.tween_callback(p.queue_free)


func _on_money(_value: int, delta: int, reason: String) -> void:
	if delta == 0 or reason == "":
		return                  # pay lands a dollar at a time: the number says it
	toast("%s$%d  %s" % ["+" if delta > 0 else "-", absi(delta), reason], "money")
	Bus.sfx.emit("coin" if delta > 0 else "buy")


# ---------------------------------------------------------------------------
# Object menu
# ---------------------------------------------------------------------------

func open_menu(thing: Interactable) -> void:
	_menu_thing = thing
	for c in _menu.get_children():
		_menu.remove_child(c)
		c.queue_free()
	var v := UI.vbox(7)
	_menu.add_child(v)
	var head := UI.hbox(8)
	var t := UI.title(thing.title, 21)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(t)
	head.add_child(UI.pill("Esc", UI.DIM, 11))
	v.add_child(head)
	var opts := Game.home.options(thing.thing_id)
	for i in opts.size():
		var o: Dictionary = opts[i]
		var c := UI.Clicky.new()
		c.setup(UI.PANEL2, UI.LINE, 1, false)
		c.custom_minimum_size = Vector2(430, 0)
		c.disabled = not bool(o.ok)
		var row := UI.hbox(10)
		row.add_child(UI.pill(str(i + 1), UI.ACCENT, 13, true))
		var col := UI.vbox(2)
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_child(UI.title(str(o.label), 16))
		var hint: String = str(o.hint) if bool(o.ok) else str(o.why)
		if hint != "":
			col.add_child(UI.wrap(hint, 12, UI.DIM if bool(o.ok) else UI.RED))
		row.add_child(col)
		c.add_child(row)
		c.pressed.connect(_menu_pick.bind(str(o.id)))
		v.add_child(c)
	_menu.visible = true
	_menu.reset_size()
	_place_menu.call_deferred()


func _place_menu() -> void:
	_menu.reset_size()
	_menu.position = Vector2((size.x - _menu.size.x) / 2.0, maxf(20.0, (size.y - _menu.size.y) / 2.0 + 40.0))


func menu_open() -> bool:
	return _menu.visible


func close_menu() -> void:
	if _menu.visible:
		_menu.visible = false
		_menu_thing = null
		menu_closed.emit()


func _menu_pick(opt_id: String) -> void:
	var t := _menu_thing
	_menu.visible = false
	_menu_thing = null
	menu_closed.emit()
	if t != null:
		option_chosen.emit(t, opt_id)


func _unhandled_key_input(e: InputEvent) -> void:
	if not _menu.visible:
		return
	var k := e as InputEventKey
	if k == null or not k.pressed or k.echo:
		return
	var n := int(k.physical_keycode) - KEY_1
	var opts := Game.home.options(_menu_thing.thing_id) if _menu_thing != null else []
	if n >= 0 and n < opts.size() and bool(opts[n].ok):
		get_viewport().set_input_as_handled()
		_menu_pick(str(opts[n].id))


# ---------------------------------------------------------------------------
# Per-frame
# ---------------------------------------------------------------------------

func hours_text() -> String:
	## The line under the clock: what the clock means for the Job bar right now.
	var m := Game.time.minute
	if Game.time.in_work_hours():
		var lunch := m >= float(Boss.LUNCH[0]) and m < float(Boss.LUNCH[1])
		return "Work hours until 17:00%s" % ("  -  boss at lunch" if lunch else "")
	if m < Cfg.WORK_START:
		return "Work starts at 09:00"
	if Game.time.night():
		return "Free. The bed ends the day"
	return "Free until 09:00"


func _process(delta: float) -> void:
	if not Game.active:
		return
	_t += delta
	# Clock
	_time.text = Cfg.fmt_time(Game.time.clock())
	_day.text = Game.time.day_name().to_upper()
	_count.text = "Day %d of %d" % [mini(Game.time.day, Cfg.LAST_DAY) + 1, Cfg.LAST_DAY + 1]
	_hours.text = hours_text()
	_hours.add_theme_color_override("font_color", UI.ACCENT if Game.time.in_work_hours() else UI.TEAL)
	_speed.visible = Game.time.speed > 1.0
	# Bars
	_build_rows()
	var worst := 100.0
	for id in _rows:
		var bar := str(id)
		var v := Game.bar_value(bar)
		var row: Dictionary = _rows[bar]
		var frozen := bar == "job" and not Game.time.in_work_hours()
		(row.bar as StatBar).value = v
		(row.bar as StatBar).pulse = v < Cfg.LOW and not frozen
		(row.val as Label).text = str(int(ceil(v)))
		(row.val as Label).add_theme_color_override("font_color", UI.RED if v < Cfg.LOW and not frozen else UI.TEXT)
		# Under the line: how long until this one ends the run.
		var left := Game.minutes_left(bar)
		(row.left as Label).text = Cfg.fmt_dur(left) if v < Cfg.LOW and left < 600.0 and not frozen else ""
		if not frozen:
			worst = minf(worst, v)
	_danger_level = lerpf(_danger_level, clampf((Cfg.CRITICAL + 4.0 - worst) / 10.0, 0.0, 1.0) if Game.time.running() and not Game.paused else 0.0, minf(1.0, delta * 4.0))
	_danger.queue_redraw()
	_money.text = "$%d" % Game.economy.money
	_rate.text = "paid $%d an hour, working" % Game.economy.hourly()
	if _dirty:
		_dirty = false
		_rebuild_states()
	_update_call()
	_update_coach(delta)
	_update_world_widgets()


func _update_call() -> void:
	var ringing := Game.boss.ringing() and Game.time.running()
	_call.visible = ringing
	if not ringing:
		return
	var left := Game.boss.minutes_left() - fposmod(Game.time.clock(), 1.0)
	_call_label.text = "Sit down at your computer to pick up. %d min left." % int(ceil(maxf(0.0, left)))
	_call_bar.max_value = float(Game.boss.window())
	_call_bar.value = clampf(left, 0.0, _call_bar.max_value)
	_call.modulate.a = 0.82 + 0.18 * sin(_t * 9.0)


func _update_coach(delta: float) -> void:
	## Twice a second is plenty: it reads half the game.
	_coach_tick -= delta
	if _coach_tick > 0.0:
		return
	_coach_tick = 0.5
	var tip: Dictionary = Game.coach.advice() if bool(Prefs.get_v("hints")) and not Game.paused else {}
	_coach.visible = not tip.is_empty()
	if tip.is_empty():
		return
	var urgent := bool(tip.get("urgent", false))
	var key := str(tip.text) + ("!" if urgent else "")
	if key != _coach_text:
		_coach_text = key
		_coach_label.text = str(tip.text)
		var sbx := UI.sb(Color(UI.INK, 0.86), 12, 0, UI.RED if urgent else UI.TEAL, 12, 9)
		sbx.border_width_left = 4
		_coach.add_theme_stylebox_override("panel", sbx)
		(_coach.get_child(0).get_child(0) as Label).add_theme_color_override("font_color", UI.RED if urgent else UI.TEAL)


func _update_world_widgets() -> void:
	var show_world := world != null and world.interactive and not Game.paused
	var busy := Game.activities.busy()
	_act.visible = busy and show_world
	if _act.visible:
		var a: Dictionary = Game.activities.current
		if bool(a.get("open", false)):
			_act_label.text = "%s  -  $%d earned this week" % [str(a.label), Game.economy.earned]
		else:
			_act_label.text = "%s  -  %s left" % [str(a.label), Cfg.fmt_dur(float(a.left))]
		_act_bar.max_value = float(a.total)
		_act_bar.value = float(a.total) - float(a.left) if not bool(a.get("open", false)) else float(a.total) - float(maxi(0, Cfg.WORK_END - int(Game.time.minute)))
		_act.reset_size()
		_act.position = Vector2((size.x - _act.size.x) / 2.0, size.y - _act.size.y - 28.0)
	var aiming := show_world and not busy and not _menu.visible and world.view == "play"
	var f: Interactable = world.focused if aiming else null
	var fi: Holdable = world.focused_item if aiming else null
	var fp: TownPerson = world.focused_person if aiming else null
	var fw: Dictionary = world.focused_ware if aiming else {}
	_cross.visible = aiming
	_cross.set_meta("on", f != null or fi != null or fp != null or not fw.is_empty())
	_cross.queue_redraw()
	_prompt.visible = f != null or fi != null or fp != null or not fw.is_empty()
	if fp != null:
		_prompt_title.text = fp.title
		_prompt_hint.text = "Talk"
	elif not fw.is_empty():
		var what := str(fw.what)
		var cost := Game.home.price_of(what)
		_prompt_title.text = "%s  -  $%d" % [Game.home.name_of(what), cost]
		if not Game.home.shop_open(str(fw.shop)):
			_prompt_hint.text = "Closed"
		elif not Game.economy.can_afford(cost):
			_prompt_hint.text = "You can't afford it"
		else:
			_prompt_hint.text = "Buy" + (("  -  " + Game.home.gives(Db.foods[what])) if Db.foods.has(what) else "")
	elif fi != null:
		var it := Game.home.item(fi.item_id)
		_prompt_title.text = fi.title
		_prompt_hint.text = "Pick up" if world.held == null else "Swap for what you are holding"
		if not it.is_empty() and bool(it.get("hot", false)):
			_prompt_hint.text += "  -  hot"
	elif f != null:
		var opts := Game.home.options(f.thing_id)
		_prompt_title.text = f.title
		if opts.size() == 1:
			var o: Dictionary = opts[0]
			_prompt_title.text = "%s  -  %s" % [f.title, str(o.label)] if bool(o.ok) else f.title
			_prompt_hint.text = str(o.hint) if bool(o.ok) else str(o.why)
		else:
			_prompt_hint.text = "%d things to do here" % opts.size()
	if _prompt.visible:
		_prompt.reset_size()
		_prompt.position = Vector2((size.x - _prompt.size.x) / 2.0, size.y * 0.5 + 54.0)
	# The thing in your hand.
	var hb: Holdable = world.held if show_world and world.view == "play" and not _menu.visible else null
	_held.visible = hb != null and not busy
	if _held.visible:
		var it := Game.home.item(hb.item_id)
		_held_title.text = hb.title
		var keys := "RMB put down    Q throw    R pocket"
		if Game.home.is_prop(it):
			_held_hint.text = str(Game.home.prop(it).get("blurb", ""))
			var verb := Game.home.prop_verb(it)
			if verb != "":
				keys = "LMB %s    %s" % [verb, keys]
		elif bool(it.get("trash", false)):
			_held_hint.text = "Rubbish. It belongs in a bin."
			if bool(Game.home.bite_view(it).get("rubbish", false)):
				_held_hint.text = "Rubbish. It belongs in a bin. You could also just eat it."
				keys = "LMB eat    %s" % keys
		else:
			var view := Game.home.bite_view(it)
			var total := int(Game.home.food(it).get("bites", 1))
			var go: String = {"Smoke": "a drag", "Drink": "a gulp", "Snort": "a line"}.get(str(view.verb), "a bite")
			var parts: Array = []
			for bar in view.fills:
				if float(view.fills[bar]) >= 0.5:
					parts.append("+%d %s" % [int(round(float(view.fills[bar]))), Game.bar_name(str(bar))])
			var does := ("  ".join(parts) + " " + go) if not parts.is_empty() else "Does nothing for you"
			if bool(it.get("hot", false)):
				does += "  -  hot"
			_held_hint.text = "%s  -  %d of %d left" % [does, int(it.bites), total] if bool(view.ok) else str(view.why)
			keys = "LMB %s    %s" % [str(view.verb).to_lower(), keys]
		_held_keys.text = keys
		_held.reset_size()
		_held.position = Vector2((size.x - _held.size.x) / 2.0, size.y - _held.size.y - 92.0)
	_update_pockets(show_world and world.view == "play" and not _menu.visible and not busy)


func _update_pockets(show: bool) -> void:
	var ids: Array = Game.home.pockets
	_pockets.visible = show and not ids.is_empty()
	if not _pockets.visible:
		return
	var sig := ",".join(ids) + "|" + str(Game.home.items.size())
	var ready := true
	if sig != _pocket_sig:
		_pocket_sig = sig
		UI.clear(_pockets)
		for i in ids.size():
			var it := Game.home.item(str(ids[i]))
			var slot := PanelContainer.new()
			slot.add_theme_stylebox_override("panel", UI.sb(Color(UI.PANEL, 0.92), 12, 1, UI.LINE, 4, 4))
			slot.custom_minimum_size = Vector2(62, 62)
			slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
			slot.tooltip_text = Game.home.item_name(it)
			var tint: Color = Game.home.food(it).get("tint", Color("5ad1c8"))
			var tex := _icons.icon(Game.home.item_model(it), tint)
			if tex != null:
				var pic := TextureRect.new()
				pic.texture = tex
				pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				pic.custom_minimum_size = Vector2(54, 54)
				pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
				slot.add_child(pic)
			else:
				ready = false
				var name_l := UI.label(Game.home.item_name(it), 10, UI.TEXT, true)
				name_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				name_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
				name_l.custom_minimum_size = Vector2(54, 54)
				slot.add_child(name_l)
			var key := UI.label(str(i + 1), 11, UI.ACCENT, true)
			key.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			key.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
			slot.add_child(key)
			_pockets.add_child(slot)
		if not ready:
			_pocket_sig = ""            # pictures still rendering: build again next frame
	_pockets.reset_size()
	_pockets.position = Vector2((size.x - _pockets.size.x) / 2.0, size.y - _pockets.size.y - 18.0)


func _draw_cross() -> void:
	var c := size / 2.0
	if bool(_cross.get_meta("on", false)):
		_cross.draw_arc(c, 11.0, 0.0, TAU, 28, Color(UI.INK, 0.55), 5.0, true)
		_cross.draw_arc(c, 11.0, 0.0, TAU, 28, UI.ACCENT, 2.5, true)
	_cross.draw_circle(c, 3.6, Color(UI.INK, 0.55))
	_cross.draw_circle(c, 2.2, Color.WHITE)


func _rebuild_states() -> void:
	## What you are on, as pills under the bars.
	UI.clear(_buffs)
	for st in Game.needs.states():
		var sp := UI.pill(str(st.name), UI.GREEN if bool(st.good) else UI.ORANGE, 11)
		sp.mouse_filter = Control.MOUSE_FILTER_STOP
		sp.tooltip_text = str(st.desc)
		_buffs.add_child(sp)
	if Game.boss.covered():
		_buffs.add_child(UI.pill("Smoke break", UI.GREEN, 11))
	_buffs.visible = _buffs.get_child_count() > 0
