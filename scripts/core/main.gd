extends Node
## Main — builds the scene tree (world + UI layers) and owns the screen flow:
## menu -> new game -> play -> the end, and again.

var world: World
var ui_root: Control
var hud: Hud
var menu: MainMenu
var new_game: NewGameScreen
var pause: PauseMenu
var results: ResultsScreen
var story: StoryCards
var fade: ColorRect
var day_card: VBoxContainer

var state := "boot"                ## menu | setup | play
var shots_dir := ""
var _last_run := {"diff": "normal", "look": {}}
var _amb := ""
var _answered := 0                 ## calls picked up so far (to hear the next one)


func _ready() -> void:
	get_tree().auto_accept_quit = false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			shots_dir = a.trim_prefix("--shots=")
	world = $World
	ui_root = $UI/Root
	ui_root.theme = UI.setup()
	_build_ui()
	_connect()
	show_menu()
	if shots_dir != "" and ResourceLoader.exists("res://tests/harness/shots.gd"):
		var dev: Node = load("res://tests/harness/shots.gd").new()
		dev.set("main", self)
		dev.set("out_dir", shots_dir)
		add_child(dev)


func _exit_tree() -> void:
	# Drop shared caches so the engine shuts down without "still in use" noise.
	Sfx.stop_loops()
	UI.theme = null
	UI.font_title = null
	UI.font_body = null
	UI.font_bold = null
	Kit._mats.clear()
	Kit._meshes.clear()
	Interactable._overlay = null


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		quit_game()


func quit_game() -> void:
	## Save if there is a run in progress, let audio wind down, then exit.
	if state == "play":
		Game.saves.autosave()
	Sfx.silence()
	await get_tree().create_timer(0.15, true, false, true).timeout
	get_tree().quit()


func _screen(path: String) -> Control:
	## Instantiate a UI scene under the root (order = draw order).
	var node: Control = (load(path) as PackedScene).instantiate()
	ui_root.add_child(node)
	return node


func _build_ui() -> void:
	hud = _screen("res://scenes/ui/hud.tscn")
	hud.world = world
	hud.visible = false
	results = _screen("res://scenes/ui/results.tscn")
	story = _screen("res://scenes/ui/story_cards.tscn")
	menu = _screen("res://scenes/main_menu/main_menu.tscn")
	new_game = _screen("res://scenes/main_menu/new_game.tscn")
	pause = _screen("res://scenes/ui/pause_menu.tscn")
	fade = ColorRect.new()
	fade.color = Color(0.078, 0.094, 0.102, 1.0)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.full(fade)
	ui_root.add_child(fade)
	day_card = UI.vbox(2)
	day_card.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	day_card.grow_horizontal = Control.GROW_DIRECTION_BOTH
	day_card.grow_vertical = Control.GROW_DIRECTION_BOTH
	day_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	day_card.modulate.a = 0.0
	ui_root.add_child(day_card)
	create_tween().tween_property(fade, "color:a", 0.0, 0.7)


func _connect() -> void:
	menu.new_game.connect(show_setup)
	menu.continue_game.connect(load_run)
	menu.quit.connect(quit_game)
	new_game.back.connect(show_menu)
	new_game.start.connect(func(diff: String, look: Dictionary): start_run(diff, look, true))
	new_game.look_changed.connect(func(l: Dictionary): world.player.body.set_look(l, "casual"))
	pause.resume.connect(close_pause)
	pause.restart.connect(restart)
	pause.to_menu.connect(func():
		Game.saves.autosave()
		show_menu()
	)
	story.done.connect(_on_story_done)
	results.to_menu.connect(show_menu)
	results.again.connect(restart)
	hud.option_chosen.connect(func(t: Interactable, opt: String):
		world.choose(t, opt)
		_refresh()
	)
	hud.menu_closed.connect(_refresh)
	world.menu_requested.connect(func(t: Interactable):
		hud.open_menu(t)
		_refresh()
	)
	Game.run_ended.connect(_on_run_ended)
	Bus.call_changed.connect(_on_call_changed)
	Game.day_started.connect(func(d: int):
		_update_audio()
		if state == "play" and d > 0:
			show_day_card()
	)


# ---------------------------------------------------------------------------
# Screen flow
# ---------------------------------------------------------------------------

func _hide_all() -> void:
	day_card.modulate.a = 0.0
	for c in [results, menu, new_game, pause, story]:
		(c as Control).visible = false
	hud.close_menu()
	hud.visible = false


func show_menu() -> void:
	_hide_all()
	Game.clear_run()
	state = "menu"
	world.demo = true
	world.demo_minute = 650.0
	world.interactive = false
	world.place_player(Vector3(-3.4, 0, 2.75), 0.0)
	world.player.body.set_look(Db.characters.get(GameManager.DEFAULT_CHARACTER, {}).get("look", Character.DEFAULT_LOOK), "pajamas")
	world.sit_at("sofa", "lounge")
	world.set_view("menu")
	_mouse()
	menu.open()
	_update_audio()


func show_setup() -> void:
	_hide_all()
	state = "setup"
	world.demo = true
	world.demo_minute = 600.0
	world.place_player(Vector3(-1.25, 0, 1.0), PI)
	world.player.body.anim = "wave"
	world.set_view("setup")
	_mouse()
	new_game.open()


func start_run(diff: String, look: Dictionary, intro: bool = true) -> void:
	## A new week. `intro` shows who you are and the rules first.
	_last_run = {"diff": diff, "look": look.duplicate(true)}
	_hide_all()
	_enter_play()
	Game.new_run(diff, look)
	Game.saves.autosave()
	_begin_play()
	if intro:
		story.open(Game.coach.story())
		_refresh()
	else:
		Bus.toast.emit("Monday, 08:00. Keep every bar above zero until Friday, 17:00.", "info")


func restart() -> void:
	## The same person, the same difficulty, Monday morning again.
	if _last_run.look.is_empty():
		show_setup()
		return
	start_run(str(_last_run.diff), _last_run.look, false)


func _on_story_done() -> void:
	_refresh()
	if state == "play":
		Bus.toast.emit("Monday, 08:00. Work starts at nine. Read WHAT NOW on the right.", "tip")


func load_run(slot: String) -> void:
	_hide_all()
	_enter_play()
	if not Game.saves.load_game(slot):
		Bus.toast.emit("That save could not be loaded.", "bad")
		show_menu()
		return
	_last_run = {"diff": str(Game.difficulty_id), "look": Game.player.duplicate(true)}
	_begin_play()
	Bus.toast.emit("%s, %s. Where were we." % [Game.time.day_name(), Cfg.fmt_time(Game.time.minute)], "info")


func _enter_play() -> void:
	state = "play"
	_answered = 0
	world.demo = false
	world.player.body.anim = "idle"
	world.leave_seat()
	world.set_view("play")


func _begin_play() -> void:
	hud.visible = true
	show_day_card()
	_refresh()
	_update_audio()


func day_line() -> String:
	## What the card says under the day's name.
	var day := clampi(int(Game.time.day), 0, Cfg.LAST_DAY)
	if day == 0:
		return "Keep every bar above zero"
	var faster := int(round((Game.pressure() / maxf(0.01, float(Game.diff().get("drain", 1.0))) - 1.0) * 100.0))
	var calls := Game.boss.calls_today()
	return "Everything falls %d%% faster  -  %d call%s today" % [faster, calls, "" if calls == 1 else "s"]


func show_day_card() -> void:
	## Fade in from black with the day's name: "TUESDAY - Day 2 of 5".
	if not Game.active:
		return
	UI.clear(day_card)
	var day := clampi(int(Game.time.day), 0, Cfg.LAST_DAY)
	var t := UI.title(Cfg.DAYS[day].to_upper(), 96)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	day_card.add_child(t)
	var sub_l := UI.title("Day %d of %d  -  %s" % [day + 1, Cfg.LAST_DAY + 1, day_line()], 24, UI.ACCENT)
	sub_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	day_card.add_child(sub_l)
	fade.color.a = 1.0
	day_card.modulate.a = 1.0
	var tw := create_tween()
	tw.tween_interval(1.1)
	tw.tween_property(fade, "color:a", 0.0, 0.7)
	tw.parallel().tween_property(day_card, "modulate:a", 0.0, 0.6)
	Bus.sfx.emit("login")


func overlay_open() -> bool:
	return results.visible or pause.visible or story.visible or hud.menu_open()


func _refresh() -> void:
	## Recompute who owns input and whether the clock runs.
	if state != "play":
		return
	world.interactive = not overlay_open()
	_mouse()
	Game.paused = pause.visible or results.visible or story.visible
	hud.visible = not results.visible and not story.visible


func _mouse() -> void:
	## In the flat the mouse looks around; anywhere there is something to
	## click (a menu, a list of options) it is a pointer again.
	if DisplayServer.get_name() == "headless":
		return
	var look: bool = state == "play" and Game.active and not overlay_open() and Game.time.phase != "over" and not Input.is_key_pressed(KEY_ALT)
	var want := Input.MOUSE_MODE_CAPTURED if look else Input.MOUSE_MODE_VISIBLE
	if Input.mouse_mode != want:
		Input.mouse_mode = want


func open_pause() -> void:
	if state != "play" or not Game.active:
		return
	pause.open()
	_refresh()


func close_pause() -> void:
	pause.visible = false
	_refresh()


func _on_call_changed() -> void:
	## You picked up: you say your line, in your own voice.
	var n := int(Game.week.get("calls_answered", 0))
	if n > _answered and state == "play":
		var voice := str(Game.character().get("voice", ""))
		if Sfx.has_voice(voice):
			Sfx.voice(voice)
	_answered = n


func _on_run_ended(res: Dictionary) -> void:
	if state != "play":
		return
	pause.visible = false
	hud.close_menu()
	_show_results.call_deferred(res)


func _show_results(res: Dictionary) -> void:
	results.show_result(res)
	_refresh()
	_update_audio()


# ---------------------------------------------------------------------------
# Input and per-frame
# ---------------------------------------------------------------------------

func _unhandled_input(e: InputEvent) -> void:
	if state != "play":
		if e.is_action_pressed("pause") and state == "setup":
			show_menu()
		return
	if e.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		if pause.visible:
			if not pause.back():
				close_pause()
		elif results.visible or story.visible:
			pass
		elif hud.menu_open():
			hud.close_menu()
		else:
			open_pause()


func _process(_delta: float) -> void:
	if state != "play" or not Game.active:
		return
	_mouse()                    # (holding Alt frees the pointer to click the HUD)
	var act := Game.activities.id()
	var live := Game.time.running() and not Game.paused
	Sfx.loop("typing", live and act == "work", -16.0, "SFX")
	Sfx.loop("tv_loop", live and act in ["tv", "console", "pc"], -14.0, "SFX")
	Sfx.loop("ring_loop", live and Game.boss.ringing(), -9.0, "SFX")
	Sfx.loop("snore", live and act == "nap", -14.0, "SFX")


func _update_audio() -> void:
	var want := "amb_day"
	if state == "play" and Game.active and Game.time.dark():
		want = "amb_night"
	if want != _amb:
		if _amb != "":
			Sfx.loop(_amb, false)
		_amb = want
		Sfx.loop(_amb, true, -15.0, "Ambience")
	if state != "play":
		Sfx.stop_loops()
		_amb = ""
		Sfx.music("music_menu", -11.0)
	elif results.visible:
		Sfx.music("music_menu", -13.0)
	else:
		Sfx.music("music_day", -17.0)
