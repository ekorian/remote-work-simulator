class_name TestSuite
extends RefCounted
## Minimal test helper: named checks, a failure list, and run setup.

var checks := 0
var fails := 0
var verbose := false
var failures: Array = []
var _section := ""


func section(title: String) -> void:
	_section = title
	print("== ", title)


func check(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		failures.append("%s: %s" % [_section, what])
		print("  FAIL: ", what)
	elif verbose:
		print("  ok: ", what)


func near(a: float, b: float, what: String, eps: float = 0.01) -> void:
	check(absf(a - b) <= eps, "%s (got %.2f, expected %.2f)" % [what, a, b])


func run(difficulty: String = "normal", seed_v: int = 1, quiet: bool = true) -> void:
	## A fresh run as nobody in particular, clock under test control.
	## `quiet`: the boss does not ring unless the test makes him.
	Game.time.manual = true
	Game.new_run(difficulty, {"name": "Tester"}, seed_v)
	if quiet:
		Game.boss.plan.clear()


func run_as(character: String, difficulty: String = "normal", seed_v: int = 1, quiet: bool = true) -> void:
	## A fresh run as one of the authored characters.
	Game.time.manual = true
	var who: Dictionary = (Db.characters[character].look as Dictionary).duplicate(true)
	who["character"] = character
	Game.new_run(difficulty, who, seed_v)
	if quiet:
		Game.boss.plan.clear()


func run_with(habits: Array, kit: Array, seed_v: int = 1) -> void:
	## A fresh quiet run as nobody in particular, with these habits and this in their pockets.
	Game.time.manual = true
	Game.new_run("normal", {"name": "Tester", "habits": habits, "kit": kit}, seed_v)
	Game.boss.plan.clear()


func at(minute: int, day: int = -1) -> void:
	## Jump the clock to a minute of a day without simulating.
	Game.time.minute = float(minute)
	if day >= 0:
		Game.time.day = day


func fill() -> void:
	## Every bar to the top: only what the test does next is being measured.
	for id in Game.bars():
		if Game.needs.has(str(id)):
			Game.needs.set_level(str(id), 100.0)
		else:
			Game.stats.set_value(str(id), 100.0)
