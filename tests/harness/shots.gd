extends Node
## Dev-only: scripted screenshots for looking at the game, and a bot that
## plays a week through the real 3D world.
##   tools/shots.sh <scene>[,<scene>] [out_dir]
##   scenes: menu cast play ends rooms town autoplay
##   autoplay takes EXTRA="--as=<character id|custom> --diff=<easy|normal|hard> --max=<seconds>"

var main: Node
var out_dir := ""
var scene := "play"

const LOOK := {"name": "Alex", "skin": 1, "hair": 0, "hair_color": 1, "shirt": 0, "pants": 0, "accessory": 1}


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--scene="):
			scene = a.trim_prefix("--scene=")
		elif a.begins_with("--pref="):
			# --pref=pixel:1  (numbers only): render with a setting changed.
			var kv := a.trim_prefix("--pref=").split(":")
			Prefs.persist = false
			Prefs.set_v(kv[0], float(kv[1]))
	DirAccess.make_dir_recursive_absolute(out_dir)
	Game.saves.enabled = false
	Prefs.persist = false
	_run.call_deferred()


func snap(shot: String) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png("%s/%s.png" % [out_dir, shot])
	print("shot: ", shot)


func wait(sec: float) -> void:
	await get_tree().create_timer(sec, true, false, true).timeout


func _run() -> void:
	await wait(0.5)
	for s in scene.split(","):
		if has_method("_scene_" + s):
			await call("_scene_" + s)
		else:
			print("unknown scene: ", s)
	main.quit_game()


func _who(id: String) -> Dictionary:
	if not Db.characters.has(id):
		return LOOK.duplicate(true)
	var look: Dictionary = (Db.characters[id].look as Dictionary).duplicate(true)
	look["character"] = id
	return look


func _start(who: String = "offermane", diff: String = "normal", intro: bool = false, seed_v: int = 42) -> void:
	main.start_run(diff, _who(who), intro)
	Game.rng.seed = seed_v
	await wait(0.7)


func _stand(pos: Vector3, at: Vector3) -> void:
	## Put the player somewhere, looking at a point.
	var w: World = main.world
	w.place_player(pos, 0.0)
	w.player.face(at, true)


func _at(thing: String) -> void:
	## Stand where you would stand to use a thing, looking at it.
	var t: Interactable = main.world.apartment.things[thing]
	main.world.place_player(t.use_point(), 0.0)
	main.world.player.face(t.focus_point() + Vector3(0, -0.25, 0), true)


func _freeze() -> void:
	## The clock only moves when the scene moves it; the boss keeps quiet.
	Game.time.manual = true
	Game.boss.plan.clear()


## Where to stand and what to look at for a picture of each room, twice.
const VIEWS := {
	"office": [Vector3(-1.3, 0, -1.0), Vector3(-5.2, 0.9, -4.6)],
	"office_desk": [Vector3(-4.3, 0, -2.6), Vector3(-4.2, 0.95, -5.0)],
	"bedroom": [Vector3(1.0, 0, -1.0), Vector3(4.8, 0.7, -4.4)],
	"living": [Vector3(-0.2, 0, 1.2), Vector3(-5.4, 0.7, 3.2)],
	"kitchen": [Vector3(6.2, 0, 4.8), Vector3(2.8, 0.9, 0.9)],
}


func _scene_rooms() -> void:
	await _start()
	_freeze()
	main.hud.visible = false
	await wait(2.4)                   # let the day card fade
	for id in VIEWS:
		_stand(VIEWS[id][0], VIEWS[id][1])
		await wait(0.45)
		await snap("room_" + str(id))
	main.hud.visible = true


func _scene_menu() -> void:
	await wait(1.0)
	await snap("menu_main")
	main.menu._toggle("how")
	await wait(0.3)
	await snap("menu_how")
	main.show_setup()
	await wait(0.9)
	await snap("menu_setup")
	main.show_menu()
	await wait(0.3)


func _scene_cast() -> void:
	## Everybody you can play as, on the screen where you choose.
	main.show_setup()
	await wait(0.6)
	for id in Db.character_order() + [NewGameScreen.CUSTOM]:
		main.new_game._pick_who(str(id))
		await wait(0.5)
		await snap("cast_%s" % str(id))
	main.show_menu()
	await wait(0.3)


func _scene_play() -> void:
	## One morning as Offermane: the opening cards, each room doing its job,
	## the boss ringing, a bar nearly out.
	var w: World = main.world
	await _start("offermane", "normal", true)
	_freeze()
	await wait(1.6)
	await snap("play_01_story")
	main.story._advance()
	await wait(1.4)
	await snap("play_02_rules")
	main.story._advance()
	await wait(2.2)
	await snap("play_03_monday")
	# Nine o'clock: the yellow point is on the computer.
	Game.time.minute = 545.0
	_stand(Vector3(-1.6, 0, -1.4), Vector3(-4.2, 1.0, -5.0))
	w._marker_tick = 0.0
	await wait(1.0)
	await snap("play_04_go_to_work")
	_at("workstation")
	await wait(0.6)
	await snap("play_05_computer")
	w.use_thing(w.apartment.things["workstation"])
	Game.time.advance(50)
	await wait(0.9)
	await snap("play_06_working")
	# He rings while you are in front of the television.
	Game.activities.stop()
	Game.stats.set_value("fun", 34.0)
	_at("tv")
	await wait(0.5)
	await snap("play_07_tv")
	w.use_thing(w.apartment.things["tv"])
	Game.time.advance(20)
	await wait(0.8)
	await snap("play_08_watching")
	Game.boss.ring()
	_stand(Vector3(-1.6, 0, 1.2), Vector3(-3.3, 1.0, -2.0))
	w._marker_tick = 0.0
	await wait(1.0)
	await snap("play_09_call")
	Game.boss.answer()
	# The kitchen.
	Game.stats.set_value("food", 24.0)
	_at("fridge")
	await wait(0.9)
	await snap("play_10_hungry")
	w.use_thing(w.apartment.things["fridge"])
	main._refresh()
	await wait(0.5)
	await snap("play_11_fridge")
	main.hud._menu_pick("take")
	await wait(0.6)
	_stand(Vector3(3.0, 0, 3.0), Vector3(5.0, 1.0, 4.5))
	await wait(0.5)
	await snap("play_12_in_hand")
	w.use_held()
	await wait(0.4)
	# Something nearly out.
	Game.needs.set_level("drink", 8.0)
	Game.time.advance(1)
	_stand(Vector3(-0.2, 0, 1.2), Vector3(-5.4, 0.7, 3.2))
	await wait(1.2)
	await snap("play_13_nearly_out")
	Game.needs.set_level("drink", 70.0)
	# Evening, and bed.
	Game.time.minute = 1265.0
	Game.stats.set_value("food", 70.0)
	Game.time.advance(1)
	_at("bed")
	w._marker_tick = 0.0
	await wait(1.4)
	await snap("play_14_bed")
	w.use_thing(w.apartment.things["bed"])
	await wait(0.5)
	await snap("play_15_tuesday_card")
	await wait(2.2)
	await snap("play_16_tuesday")
	main.open_pause()
	await wait(0.4)
	await snap("play_17_pause")
	main.close_pause()
	Game.time.manual = false


func _scene_town() -> void:
	## The street, the Tabac, a shop shelf and what is in your pockets.
	var w: World = main.world
	await _start("fintech")
	_freeze()
	Game.time.minute = 660.0
	await wait(2.4)
	_stand(Vector3(-4.5, 0, 9.2), Vector3(3.0, 1.6, 17.0))
	await wait(0.6)
	await snap("town_street")
	_at("tabac")
	await wait(0.6)
	await snap("town_tabac")
	w.use_thing(w.apartment.things["tabac"])
	main._refresh()
	await wait(0.5)
	await snap("town_tabac_menu")
	main.hud.close_menu()
	var slot: Dictionary = w.apartment.parts["slots_mart"][2]
	_stand(slot.stand, (slot.pos as Vector3) + Vector3(0, 0.15, 0))
	await wait(0.8)
	await snap("town_shelf")
	_at("dealer")
	await wait(0.6)
	await snap("town_dealer")
	Game.time.manual = false


func _scene_ends() -> void:
	## Every way it ends.
	for bar in ["food", "sleep", "fun", "job"]:
		await _start("nass")
		_freeze()
		Game.time.minute = 700.0
		Game.time.day = 2
		await wait(1.8)
		Game.stats.set_value(bar, 0.2)
		Game.stats.add(bar, -1.0)
		await wait(0.8)
		await snap("end_%s" % bar)
	await _start("fintech")
	_freeze()
	Game.time.minute = 900.0
	Game.time.day = 1
	await wait(1.8)
	Game.needs.set_level("coke", 0.01)
	Game.time.advance(1)
	await wait(0.8)
	await snap("end_coke")
	await _start("moritz")
	_freeze()
	for id in Game.bars():
		Game.stats.set_value(str(id), 60.0)
	Game.time.day = Cfg.LAST_DAY
	Game.time.minute = float(Cfg.WORK_END - 1)
	await wait(1.8)
	Game.time.advance(1)
	await wait(0.8)
	await snap("end_win")
	Game.time.manual = false
	main.show_menu()
	await wait(0.3)


# ---------------------------------------------------------------------------
# Autoplay: a bot that does what the WHAT NOW line says, on foot, in the real
# world, through the real screens. It is for finding script errors and
# places where the game gets stuck, and for pictures along the way; the
# balance is measured by tests/run_test, which is deterministic.
# ---------------------------------------------------------------------------

const SPEED_UP := 6.0

var _auto_who := "offermane"
var _auto_diff := "normal"
var _auto_next := 0.0
var _auto_shots := {}
var _auto_goal := ""               ## what it is walking to
var _auto_since := 0.0             ## when it set off (real seconds)
var _auto_stuck := 0
var _auto_tries := 0               ## how many times it has set off for the same place
var _auto_did := {}                ## what it did, counted, for the summary
var _auto_same := ""               ## the advice it is acting on
var _auto_same_since := 0
var _auto_said := {}


func _count(what: String) -> void:
	_auto_did[what] = int(_auto_did.get(what, 0)) + 1


func _scene_autoplay() -> void:
	var max_ms := 420000
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--diff="):
			_auto_diff = a.trim_prefix("--diff=")
		elif a.begins_with("--max="):
			max_ms = int(a.trim_prefix("--max=")) * 1000
		elif a.begins_with("--as="):
			_auto_who = a.trim_prefix("--as=")
	var w: World = main.world
	main.start_run(_auto_diff, _who(_auto_who), true)
	await wait(0.5)
	# Fast, but with enough physics steps a frame that walking keeps up with
	# the clock: otherwise the bot is slower on its feet than a person is.
	Engine.max_physics_steps_per_frame = 48
	Engine.time_scale = SPEED_UP
	var frames := 0
	var t0 := Time.get_ticks_msec()
	while frames < 400000 and Time.get_ticks_msec() - t0 < max_ms:
		frames += 1
		await get_tree().process_frame
		if main.results.visible or not Game.active:
			break
		_auto_step(w)
		# A few pictures along the way.
		var key := "d%d_%d" % [int(Game.time.day), int(float(Game.time.minute) / 240.0)]
		if not _auto_shots.has(key) and Game.time.running() and frames % 7 == 0:
			_auto_shots[key] = true
			if _auto_shots.size() % 3 == 0:
				Engine.time_scale = 1.0
				await snap("auto_%02d_%s" % [_auto_shots.size(), key])
				Engine.time_scale = SPEED_UP
	Engine.time_scale = 1.0
	await wait(1.0)
	await snap("auto_final")
	var res: Dictionary = Game.result
	var bars: Array = []
	for id in Game.bars():
		bars.append("%s=%d" % [str(id), int(Game.bar_value(str(id)))])
	if res.is_empty() and Game.active:
		print("AUTOPLAY STALLED: %s %s paused=%s act=%s pos=%s seated=%s walking=%s menu=%s story=%s goal=%s advice=%s" % [
			Game.time.day_name(), Cfg.fmt_time(Game.time.minute), str(Game.paused), Game.activities.id(),
			str(w.player.global_position.snapped(Vector3(0.1, 0.1, 0.1))), str(w.player.seated), str(w.player.walking_to_target()),
			str(main.hud.menu_open()), str(main.story.visible), _auto_goal, str(Game.coach.advice().get("text", ""))])
	print("AUTOPLAY as %s on %s: %s  (%s, %s)  %s  money=$%d  worked=%d min  calls %d/%d  stuck=%d  frames=%d" % [
		_auto_who, _auto_diff, str(res.get("title", "unfinished")), Game.time.day_name(), Cfg.fmt_time(Game.time.minute), " ".join(bars),
		Game.economy.money, int(Game.week.worked_min), int(Game.week.calls_answered), int(Game.week.calls_answered) + int(Game.week.calls_missed), _auto_stuck, frames])
	print("  did: ", _auto_did)


func _auto_walk(w: World, id: String, point: Vector3, near: float = 0.7) -> bool:
	## Walk towards somewhere. True once it is there. Time is counted on the
	## game's own clock (w._t), which runs fast during autoplay. If the walk
	## keeps ending short (something in the way, or nowhere to stand within
	## reach), it is put there, and that is counted and reported.
	var here := w.player.global_position
	if Vector2(here.x - point.x, here.z - point.z).length() < near:
		_auto_goal = ""
		w.player.stop()
		return true
	if _auto_goal != id:
		_auto_goal = id
		_auto_since = w._t
		_auto_tries = 0
	elif w.player.walking_to_target():
		if w._t - _auto_since < 40.0:
			return false
	var apt := w.apartment
	var goal := apt.point_of(apt.nearest_free(apt.cell_of(point)))
	_auto_tries += 1
	if _auto_tries > 1:
		# The last walk ended short: it is wedged on a corner. Step back onto
		# the middle of the nearest free square, as a person would, and go again.
		var yaw := w.player.rotation.y
		w.place_player(apt.point_of(apt.nearest_free(apt.cell_of(here))), yaw)
	if _auto_tries > 5 or w._t - _auto_since >= 40.0 or not w.player.go_to(goal):
		_auto_stuck += 1
		print("AUTOPLAY could not walk to %s (%s) from %s after %d tries" % [id, str(point.snapped(Vector3(0.1, 0.1, 0.1))), str(here.snapped(Vector3(0.1, 0.1, 0.1))), _auto_tries])
		w.player.stop()
		w.place_player(goal, 0.0)
		_auto_goal = ""
		return Vector2(goal.x - point.x, goal.z - point.z).length() < near + 1.0
	return false


func _auto_free_hand(w: World) -> void:
	if w.held == null:
		return
	var it := Game.home.item(w.held.item_id)
	if bool(it.get("trash", false)):
		w.throw_held()
		_count("threw away")
	elif Game.home.fits_pocket(it) != "":
		w.put_down()                 # too big for a pocket, or the pockets are full: on the floor, for later
		_count("put down")
	else:
		w.stow_held()


func _auto_step(w: World) -> void:
	if main.story.visible:
		main.story._advance()
		return
	if main.pause.visible:
		main.close_pause()
		return
	if main.hud.menu_open():
		main.hud.close_menu()
		return
	if not Game.time.running() or w._t < _auto_next:
		return
	_auto_next = w._t + 0.3                      # a decision every third of a second, as a person might
	var tip := Game.coach.advice()
	var act: Dictionary = tip.get("do", {"k": "wait"})
	# The same advice for three game hours and it still stands: say so, once.
	var sig := str(act)
	if sig != _auto_same:
		_auto_same = sig
		_auto_same_since = Game.time.now()
	elif Game.time.now() - _auto_same_since > 180 and str(act.k) not in ["wait"] and not Game.activities.busy() and not _auto_said.has(sig):
		_auto_said[sig] = true
		print("AUTOPLAY cannot get this done: %s %s  '%s'  %s  held=%s pockets=%d pos=%s walking=%s seated=%s" % [Game.time.day_name(), Cfg.fmt_time(Game.time.minute), str(tip.get("text", "")), sig, Game.home.item_name(Game.home.item(Game.home.held)) if Game.home.held != "" else "-", Game.home.pockets.size(), str(w.player.global_position.snapped(Vector3(0.1, 0.1, 0.1))), str(w.player.walking_to_target()), str(w.player.seated)])
	match str(act.k):
		"stop":
			w.press_use()
			_count("stood up")
		"use":
			if Game.activities.busy():
				return
			var t: Interactable = w.apartment.things[str(act.thing)]
			if not _auto_walk(w, str(act.thing), t.use_point()):
				return
			if w.held != null and str(act.opt) in ["take", "beer"]:
				_auto_free_hand(w)
				return
			w.player.face(t.focus_point(), true)
			w.choose(t, str(act.opt))
			_count(str(act.opt))
		"eat":
			var id := str(act.item)
			if Game.home.held != id:
				if w.held != null:
					_auto_free_hand(w)
				elif not Game.home.draw(id):
					Game.home.hold(id)
				return
			w.use_held()
			_count("bite")
			if w.held != null and bool(Game.home.item(w.held.item_id).get("trash", false)) and not bool(Game.home.bite_view(Game.home.item(w.held.item_id)).get("rubbish", false)):
				_auto_free_hand(w)
		"pick":
			var b: Holdable = w.bodies.get(str(act.item))
			if b == null:
				return
			if not _auto_walk(w, "item:" + str(act.item), Vector3(b.global_position.x, 0, b.global_position.z), 1.9):
				return
			if w.held != null:
				_auto_free_hand(w)
				return
			w.pick_up(b)
			_count("picked up")
		"buy":
			var till: Interactable = w.apartment.things[str(act.shop)]
			if not _auto_walk(w, str(act.shop), till.use_point()):
				return
			if w.held != null:
				_auto_free_hand(w)
				return
			if not Game.home.buy(str(act.shop), str(act.what)).is_empty():
				_count("bought")
