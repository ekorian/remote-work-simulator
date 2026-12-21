class_name Panels
extends RefCounted
## Panels — shared settings, controls and how-to panels.


static func settings_panel() -> Control:
	## Audio + display options. Shared by the main menu and the pause menu.
	var v := UI.vbox(10)
	# [label, key, min, max, step]
	for row in [["Master volume", "master", 0.0, 1.0, 0.05], ["Music", "music", 0.0, 1.0, 0.05], ["Sound effects", "sfx", 0.0, 1.0, 0.05], ["Ambience", "ambience", 0.0, 1.0, 0.05],
			["Mouse sensitivity", "look", 0.05, 1.0, 0.05], ["Field of view", "fov", 60.0, 100.0, 2.0],
			["Pixel size", "pixel", 1.0, 4.0, 1.0]]:
		var h := UI.hbox(12)
		var l := UI.label(str(row[0]), 15)
		l.custom_minimum_size = Vector2(150, 0)
		h.add_child(l)
		var s := HSlider.new()
		s.min_value = float(row[2])
		s.max_value = float(row[3])
		s.step = float(row[4])
		s.value = float(Prefs.get_v(str(row[1])))
		s.custom_minimum_size = Vector2(240, 22)
		s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		s.focus_mode = Control.FOCUS_NONE
		var key: String = str(row[1])
		s.value_changed.connect(func(val: float):
			Prefs.set_v(key, val)
			if key == "sfx":
				Bus.sfx.emit("click")
		)
		h.add_child(s)
		v.add_child(h)
	for row in [["Fullscreen", "fullscreen"], ["V-Sync", "vsync"], ["Head bob", "shake"], ["What now", "hints"]]:
		var h := UI.hbox(12)
		var l := UI.label(str(row[0]), 15)
		l.custom_minimum_size = Vector2(150, 0)
		h.add_child(l)
		var key: String = str(row[1])
		var b := UI.button("", Callable(), "ghost", 14)
		b.custom_minimum_size = Vector2(90, 0)
		var refresh := func():
			var on := bool(Prefs.get_v(key))
			b.text = "ON" if on else "OFF"
			b.add_theme_color_override("font_color", UI.GREEN if on else UI.DIM)
		refresh.call()
		b.pressed.connect(func():
			Prefs.set_v(key, not bool(Prefs.get_v(key)))
			Bus.sfx.emit("click")
			refresh.call()
		)
		h.add_child(b)
		v.add_child(h)
	return v


static func controls_panel() -> Control:
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 18)
	g.add_theme_constant_override("v_separation", 7)
	for row in [
		["Mouse", "Look around"], ["W A S D / arrows", "Walk (Shift to hurry)"],
		["E  or  left click", "Use what the crosshair is on / pick it up / stop what you are sat doing"],
		["Left click", "Eat, drink or smoke what you are holding"], ["Right click", "Put it down where you are looking"], ["Q", "Throw it"],
		["R", "Pocket what you are holding / take the next thing out"], ["1 - 8  or  wheel", "Take something out of a pocket"],
		["Alt (hold)", "Free the mouse pointer"], ["Esc", "Close / pause"],
	]:
		g.add_child(UI.pill(str(row[0]), UI.ACCENT, 13))
		g.add_child(UI.label(str(row[1]), 14))
	return g


static func how_to_panel() -> Control:
	var v := UI.vbox(9)
	v.add_child(UI.wrap("Every bar falls all day. If one reaches zero you lose, and start again from Monday. Get to Friday, 17:00.", 15, UI.TEXT, 480.0))
	for row in [
		["food", UI.bar_color("food"), "Food  -  the kitchen", "Take something from the fridge, pick up what is lying about, buy more across the road, or order a pizza at the gaming PC. Left click eats what is in your hand."],
		["moon", UI.bar_color("sleep"), "Sleep  -  the bedroom", "From 20:00 the bed takes you to 08:00 the next day. Before that it is a nap. Coffee helps, less each time."],
		["fun", UI.bar_color("fun"), "Fun  -  the living room", "Work eats it. The TV, the console and the sofa give it back."],
		["job", UI.bar_color("job"), "Job  -  the office", "From 09:00 to 17:00 it falls whenever you are not at your computer. Working raises it and pays by the minute. When the boss rings, get to the computer before the time runs out. He never rings between 12:00 and 13:00."],
		["smoke", Color("c9c2b0"), "Habits", "Most characters smoke, drink, or worse: one more bar each, and the same rule. What fills it starts in your pocket. The Tabac next door sells cigarettes, drink and joints."],
		["task", UI.TEAL, "What now", "The line under the bars always says the most useful thing to do, and a yellow point hangs over where to do it."],
	]:
		var h := UI.hbox(10)
		h.add_child(UI.icon(str(row[0]), 26, row[1]))
		var c := UI.vbox(0)
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		c.add_child(UI.title(str(row[2]), 17, row[1]))
		c.add_child(UI.wrap(str(row[3]), 13, UI.DIM, 440.0))
		h.add_child(c)
		v.add_child(h)
	return v
