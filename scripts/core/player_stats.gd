class_name PlayerStats
extends GameSystem
## PlayerStats — the four bars everybody has: Food, Sleep, Fun and Job.
##
## Each one falls by itself (rates()), each has one room that fills it, and
## one that reaches zero ends the run. add() is the single write path.

signal changed(stat: String, value: float, delta: float, reason: String)

const STATS := ["food", "sleep", "fun", "job"]
const MIN := 0.0
const MAX := 100.0
## What each bar is called, the room that fills it, and how it ends.
const INFO := {
	"food": {
		"name": "Food", "room": "Kitchen", "tip": "Falls all the time. Eat: the fridge, a shop, a pizza.",
		"low": "You are hungry. Eat something.", "crit": "You are STARVING. Eat something now.",
		"lost": ["YOU STARVED", "Six metres from a fridge. They will mention that at the funeral."],
		"next": "Next time: the fridge, the shops across the road, or a pizza ordered at the gaming PC.",
	},
	"sleep": {
		"name": "Sleep", "room": "Bedroom", "tip": "Falls while you are awake. Sleep in the bed at night, nap in it by day, or have a coffee.",
		"low": "You are tired. Coffee, a nap, or bed.", "crit": "You can BARELY STAND. Get to the bed.",
		"lost": ["YOU COLLAPSED", "You fell asleep standing up, and then you were not standing up."],
		"next": "Next time: the bed from 20:00, a nap in it before that, or a coffee.",
	},
	"fun": {
		"name": "Fun", "room": "Living room", "tip": "Work eats it. The TV, the console and the sofa give it back.",
		"low": "You are miserable. Go and do something you like.", "crit": "You are about to SNAP. TV, console, sofa: now.",
		"lost": ["YOU SNAPPED", "You stood up, said 'no', and walked out of the front door. You are still walking."],
		"next": "Next time: the console, the TV or the sofa, before you go back to work.",
	},
	"job": {
		"name": "Job", "room": "Office", "tip": "Falls from 09:00 to 17:00 whenever you are not at the computer. Working raises it and pays.",
		"low": "The boss is wondering where you are. Go and work.", "crit": "You are about to be FIRED. Get to the computer.",
		"lost": ["YOU'RE FIRED", "\"We've decided to go in a different direction. The direction is: without you.\""],
		"next": "Next time: sit at the computer between 09:00 and 17:00, and run to it when the boss rings.",
	},
}
## The character trait that multiplies whatever fills each bar.
const GAIN_TRAIT := {"food": "food", "sleep": "rest", "fun": "fun", "job": "work"}

var values: Dictionary = Cfg.START.duplicate()


func setup_run() -> void:
	values = Cfg.START.duplicate()


func save_state() -> Dictionary:
	return {"values": values}


func load_state(d: Dictionary) -> void:
	values = Cfg.START.duplicate()
	for k in d.get("values", {}):
		if values.has(k):
			values[k] = float(d.values[k])


func get_value(stat: String) -> float:
	return float(values.get(stat, 0.0))


func add(stat: String, delta: float, reason: String = "") -> float:
	## Apply a change to one bar. Returns the change actually applied.
	if not Game.time.running() or is_zero_approx(delta) or not values.has(stat):
		return 0.0
	if delta > 0.0:
		delta *= Game.factor(str(GAIN_TRAIT[stat]))
	var before: float = values[stat]
	var after: float = clampf(before + delta, MIN, MAX)
	var applied := after - before
	values[stat] = after
	if not is_zero_approx(applied):
		changed.emit(stat, after, applied, reason)
	if after <= MIN:
		Game.lose(stat)
	return applied


func rates() -> Dictionary:
	## What each bar does by itself this minute (negative = falling), as it
	## is handed to add(): what you are doing about it comes on top.
	var k := Game.pressure()
	var working := Game.activities.id() == "work"
	var out := {
		"food": -Cfg.FOOD_DRAIN * k * Game.factor("hunger"),
		"sleep": 0.0 if Game.activities.asleep() else -Cfg.SLEEP_DRAIN * k * Game.factor("tired"),
		"fun": -(Cfg.FUN_DRAIN + (Cfg.FUN_WORK * Game.factor("grind") if working else 0.0)) * k,
		"job": 0.0,
	}
	if Game.time.in_work_hours():
		if working:
			out.job = Cfg.JOB_GAIN
		elif not Game.boss.covered():
			out.job = -Cfg.JOB_DRAIN * k * Game.factor("slack")
	return out


func tick() -> void:
	## One game minute of everything falling.
	var r := rates()
	for stat in STATS:
		add(stat, float(r[stat]), "")
		if not Game.time.running():
			return
	if Game.activities.id() == "work":
		Game.economy.earn(Cfg.PAY_PER_MIN * float(Game.diff().pay) * Game.factor("pay"))
		Game.bump("worked_min")


func set_value(stat: String, v: float) -> void:
	## Put a bar somewhere without the rules having a say (a night's sleep).
	if values.has(stat):
		values[stat] = clampf(v, MIN, MAX)
