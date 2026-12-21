class_name GameManager
extends Node
## GameManager (autoload "Game") — the composition root of the simulation.
##
## It owns the run lifecycle (new run, the night, winning and losing), the
## difficulty, run statistics, and one instance of every system. Systems
## keep their own state and talk to each other through this node and
## through signals; nothing in here references a scene or a Control.
##
## The game in one paragraph: every bar falls, a bar at zero ends the run,
## and the run is won by reaching Friday 17:00.

signal day_started(day: int)
signal run_ended(result: Dictionary)

const SAVE_VERSION := 7
const MUTTER_EVERY := 170          ## game minutes, on average, between things said to nobody
const DEFAULT_CHARACTER := "offermane"

# --- Systems -----------------------------------------------------------------
var time: TimeManager
var stats: PlayerStats
var economy: EconomyManager
var activities: Activities
var home: Home
var needs: Needs
var boss: Boss
var coach: Coach
var saves: SaveManager
var _systems: Dictionary = {}      ## name -> GameSystem, in setup order

# --- Run state ---------------------------------------------------------------
var active := false                ## a run is loaded
var paused := false                ## UI pause (menus, the opening cards)
var difficulty_id := "normal"
var player: Dictionary = {}        ## name and appearance
var player_pos: Array = []         ## [x, z, yaw] written by the world before saving
var flags: Dictionary = {}
var week: Dictionary = {}          ## statistics for the run
var result: Dictionary = {}        ## set when the run ends
var rng := RandomNumberGenerator.new()
var _next_id := 1
var _warned: Dictionary = {}       ## bar id -> "low" | "crit": the warning already given for this dip


func _init() -> void:
	Db.load_all()
	_define_input()
	time = _add("time", TimeManager.new())
	stats = _add("stats", PlayerStats.new())
	economy = _add("economy", EconomyManager.new())
	activities = _add("activities", Activities.new())
	needs = _add("needs", Needs.new())
	home = _add("home", Home.new())
	boss = _add("boss", Boss.new())
	coach = _add("coach", Coach.new())
	saves = SaveManager.new()
	saves.name = "saves"
	add_child(saves)


func _add(sys_name: String, sys: GameSystem) -> Variant:
	sys.name = sys_name
	_systems[sys_name] = sys
	add_child(sys)
	return sys


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	rng.randomize()
	week = _blank_stats()


static func _define_input() -> void:
	## Input actions are defined in code so the project file stays minimal.
	for action in Cfg.KEYS:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action, 0.2)
		for key in Cfg.KEYS[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = key
			InputMap.action_add_event(action, ev)


# ---------------------------------------------------------------------------
# Lifecycle
# ---------------------------------------------------------------------------

func new_run(difficulty: String, who: Dictionary, seed_value: int = -1) -> void:
	if seed_value >= 0:
		rng.seed = seed_value
	else:
		rng.randomize()
	difficulty_id = difficulty if Db.difficulties.has(difficulty) else "normal"
	player = who.duplicate(true)
	player_pos = []
	flags = {}
	week = _blank_stats()
	result = {}
	_next_id = 1
	_warned = {}
	active = true
	paused = false
	for sys_name in _systems:
		(_systems[sys_name] as GameSystem).setup_run()
	Bus.state_loaded.emit()
	day_started.emit(0)


func clear_run() -> void:
	active = false
	paused = false
	time.phase = "over"
	time.speed = 1.0
	activities.current = {}
	result = {}


func diff() -> Dictionary:
	return Cfg.diff(difficulty_id)


func pressure() -> float:
	## How fast everything falls right now: the difficulty, and it gets worse every day.
	var d := diff()
	return float(d.get("drain", 1.0)) * (1.0 + float(d.get("ramp", 0.0)) * float(time.day))


func player_name() -> String:
	return str(player.get("name", "Alex"))


func character() -> Dictionary:
	## Who you are playing: one of the authored characters, or your own
	## (no traits, and whatever habits you gave them).
	var id := str(player.get("character", ""))
	if Db.characters.has(id):
		return Db.characters[id]
	return {"id": "", "name": player_name(), "habits": player.get("habits", []), "traits": {}, "kit": player.get("kit", []), "story": [], "voice": "", "quirks": [], "answer": "", "mutters": []}


func quirk(id: String) -> bool:
	## Something only this character does (CharacterDef.quirks).
	return id in character().get("quirks", [])


func factor(key: String) -> float:
	## A character trait together with whatever state you are in right now
	## (drunk, high, buzzing). Both are multipliers; 1 is ordinary.
	var own := float(character().get("traits", {}).get(key, 1.0))
	return own * needs.mod(key) if active else own


# ---------------------------------------------------------------------------
# Bars: the four everybody has, then this character's habits
# ---------------------------------------------------------------------------

func bars() -> Array:
	return PlayerStats.STATS + needs.levels.keys()


func bar_value(id: String) -> float:
	return needs.level(id) if needs.has(id) else stats.get_value(id)


func bar_info(id: String) -> Dictionary:
	## {name, tip, low, crit, lost: [title, text]} for any bar.
	return Needs.HABITS[id] if Needs.HABITS.has(id) else PlayerStats.INFO.get(id, {})


func bar_name(id: String) -> String:
	return str(bar_info(id).get("name", id.capitalize()))


func bar_rate(id: String) -> float:
	## What a bar does by itself each minute right now (negative = falling).
	if needs.has(id):
		return -needs.decay(id)
	var rate := float(stats.rates().get(id, 0.0))
	return rate + float(activities.current.get("per", {}).get(id, 0.0)) if activities.busy() else rate


func minutes_left(id: String) -> float:
	## Game minutes until a bar is empty at the rate it is going (INF if it is not falling).
	var rate := bar_rate(id)
	return bar_value(id) / -rate if rate < -0.0001 else INF


func worst_bar() -> String:
	## The bar closest to ending the run ("" before a run).
	var worst := ""
	for id in bars():
		if id == "job" and not time.in_work_hours():
			continue
		if worst == "" or bar_value(str(id)) < bar_value(worst):
			worst = str(id)
	return worst


func _watch_bars() -> void:
	## Say so once when a bar gets low, and stop whatever you were sat doing
	## when one gets critical: nobody should lose in fast-forward.
	for id in bars():
		var bar := str(id)
		var v := bar_value(bar)
		var stage := "crit" if v < Cfg.CRITICAL else ("low" if v < Cfg.LOW else "")
		var before := str(_warned.get(bar, ""))
		if stage == before:
			continue
		_warned[bar] = stage
		if stage == "" or (stage == "low" and before == "crit"):
			continue
		if bar == "job" and not time.in_work_hours():
			continue
		var info := bar_info(bar)
		time.alert()
		if stage == "crit":
			if activities.busy() and float(activities.current.get("per", {}).get(bar, 0.0)) <= 0.0 and not (bar == "job" and activities.id() == "work"):
				activities.stop()
			Bus.sfx.emit("alarm")
			Bus.toast.emit(str(info.crit), "bad")
		else:
			Bus.sfx.emit("ping")
			Bus.toast.emit(str(info.low), "warn")


func lose(bar: String) -> void:
	## A bar hit zero.
	end_run("lose", {"bar": bar})


# ---------------------------------------------------------------------------
# Save / load
# ---------------------------------------------------------------------------

func save_state() -> Dictionary:
	var d := {
		"version": SAVE_VERSION,
		"run": {
			"difficulty": difficulty_id, "player": player, "player_pos": player_pos, "flags": flags,
			"week": week, "next_id": _next_id, "rng": rng.state, "warned": _warned,
		},
		"systems": {},
	}
	for sys_name in _systems:
		d.systems[sys_name] = (_systems[sys_name] as GameSystem).save_state()
	return d


func load_state(d: Dictionary) -> bool:
	if int(d.get("version", -1)) != SAVE_VERSION:
		return false
	var run: Dictionary = d.get("run", {})
	var sys_data: Dictionary = d.get("systems", {})
	for sys_name in _systems:
		if not sys_data.has(sys_name):
			push_warning("Save is missing system '%s'" % sys_name)
			return false
	difficulty_id = str(run.get("difficulty", "normal"))
	player = run.get("player", {})
	player_pos = run.get("player_pos", [])
	flags = run.get("flags", {})
	week = _blank_stats()
	for k in run.get("week", {}):
		week[k] = run.week[k]
	_next_id = int(run.get("next_id", 1))
	_warned = run.get("warned", {})
	if run.has("rng"):
		rng.state = int(run.rng)
	result = {}
	active = true
	paused = false
	for sys_name in _systems:
		(_systems[sys_name] as GameSystem).load_state(sys_data[sys_name])
	time.set_speed(float(activities.current.get("speed", 1.0)) if activities.busy() else 1.0)
	Bus.state_loaded.emit()
	return true


# ---------------------------------------------------------------------------
# Statistics
# ---------------------------------------------------------------------------

func _blank_stats() -> Dictionary:
	return {
		"worked_min": 0, "salary": 0, "spent": 0, "bought": 0, "bites": 0, "binned": 0, "outside_min": 0,
		"calls_answered": 0, "calls_missed": 0, "nights": 0,
		"smoked": 0, "drunk": 0, "toked": 0, "snorted": 0, "rubbish_eaten": 0,
	}


func bump(key: String, amount: float = 1.0) -> void:
	week[key] = week.get(key, 0) + amount


# ---------------------------------------------------------------------------
# Day flow
# ---------------------------------------------------------------------------

func after_minute() -> void:
	## Called by the TimeManager at the end of every tick: everything falls.
	stats.tick()
	if not time.running():
		return
	needs.tick()
	if not time.running():
		return
	home.tick()
	boss.tick()
	if not time.running():
		return
	_watch_bars()
	_mutter()
	var m := int(time.minute)
	if m == Cfg.WORK_START:
		Bus.toast.emit("09:00. %s is at his desk. Job falls until 17:00 whenever you are not at yours." % Cfg.BOSS, "warn")
	elif m == Boss.LUNCH[0]:
		Bus.toast.emit("12:00. %s is at lunch for an hour: he will not ring." % Cfg.BOSS, "info")
	elif m == Cfg.WORK_END:
		_end_workday()


func _end_workday() -> void:
	if activities.id() == "work":
		activities.stop()
	if time.day >= Cfg.LAST_DAY:
		end_run("win", {})
		return
	economy.portfolio()
	Bus.sfx.emit("logout")
	Bus.toast.emit("17:00. %s has gone home. Job is safe until 09:00. The bed ends the day from 20:00." % Cfg.BOSS, "good")


func mutter_line(at: int) -> String:
	## What this character says to nobody at this minute ("" most minutes).
	## Decided by the minute and the run, so it never moves the dice anything
	## else is rolled on.
	var lines: Array = character().get("mutters", [])
	if lines.is_empty():
		return ""
	var roll := absi(hash([rng.seed, at, "mutter"]))
	if roll % MUTTER_EVERY != 0:
		return ""
	return str(lines[int(roll / float(MUTTER_EVERY)) % lines.size()])


func _mutter() -> void:
	if not time.running() or boss.ringing():
		return
	var line := mutter_line(time.now())
	if line != "":
		Bus.toast.emit("You, to nobody: \"%s\"" % line, "info")


func sleep() -> void:
	## Get into bed for the night: wake up at 08:00, rested, hungry and wanting a cigarette.
	if not time.running() or not time.night():
		return
	activities.stop()
	var hours := home.sleep_hours()
	var next_day := time.day + (1 if time.minute >= float(Cfg.WAKE) else 0)
	# Nothing can run out in your sleep: the night takes a little of everything
	# and stops short of the floor.
	stats.set_value("food", maxf(minf(stats.get_value("food"), Cfg.NIGHT_FLOOR), stats.get_value("food") - hours * Cfg.NIGHT_FOOD))
	for h in needs.levels.keys():
		needs.set_level(str(h), maxf(minf(needs.level(str(h)), Cfg.NIGHT_FLOOR), needs.level(str(h)) - hours * Cfg.NIGHT_HABIT))
	time.jump(next_day, Cfg.WAKE)
	stats.add("sleep", hours * Cfg.SLEEP_PER_HOUR, "A night's sleep")
	bump("nights")
	_warned = {}
	for sys_name in _systems:
		(_systems[sys_name] as GameSystem).new_day()
	day_started.emit(time.day)
	saves.autosave()


func end_run(kind: String, info: Dictionary = {}) -> void:
	if not time.running():
		return
	activities.stop()
	var res := build_result(kind, info)
	result = res
	time.set_speed(1.0)
	time.set_phase("over")
	saves.delete("auto")             # a run that is over cannot be continued
	saves.record(res)
	run_ended.emit(res)


func build_result(kind: String, info: Dictionary) -> Dictionary:
	var won := kind == "win"
	var bar := str(info.get("bar", ""))
	var text: Array = ["YOU MADE IT TO FRIDAY", "17:00. You close the laptop. Nobody will ever know how close it was."]
	if not won:
		text = bar_info(bar).get("lost", ["IT IS OVER", "Something ran out."])
	var levels := {}
	for id in bars():
		levels[id] = bar_value(str(id))
	return {
		"kind": kind,
		"won": won,
		"bar": bar,
		"title": str(text[0]),
		"text": str(text[1]),
		"day": time.day,
		"time": time.minute,
		"survived": time.survived(),
		"money": economy.money,
		"earned": economy.earned,
		"bars": levels,
		"week": week.duplicate(true),
		"diff": difficulty_id,
		"who": str(character().get("name", player_name())),
	}


# ---------------------------------------------------------------------------
# Small helpers used across systems
# ---------------------------------------------------------------------------

func next_id(prefix: String) -> String:
	_next_id += 1
	return "%s%d" % [prefix, _next_id - 1]


func chance(pct: float) -> bool:
	return rng.randf() * 100.0 < pct


func pick(arr: Array) -> Variant:
	if arr.is_empty():
		return null
	return arr[rng.randi() % arr.size()]


func flag(id: String) -> bool:
	return bool(flags.get(id, false))


func set_flag(id: String, v: Variant = true) -> void:
	flags[id] = v
